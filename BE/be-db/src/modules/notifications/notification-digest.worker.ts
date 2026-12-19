import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import { LearningCalendarService } from '../progress/learning-calendar.service';
import { ProgressOverviewService } from '../progress/progress-overview.service';
import { NotificationService } from './notification.service';
import { eligiblePushAt } from './notification-digest.time';
import { SafeLogger } from '../../platform/observability/safe-logger';

type DigestPayload = { accountId: string; environmentId: string; contextVersion: string };
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;
function payloadOf(value: unknown): DigestPayload | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  const item = value as Record<string, unknown>;
  return typeof item.accountId === 'string' && uuid.test(item.accountId) && typeof item.environmentId === 'string' && uuid.test(item.environmentId) &&
    typeof item.contextVersion === 'string' && /^[1-9][0-9]{0,18}$/u.test(item.contextVersion)
    ? { accountId: item.accountId, environmentId: item.environmentId, contextVersion: item.contextVersion } : null;
}

@Injectable()
export class NotificationDigestWorker implements OnModuleInit, OnModuleDestroy {
  private readonly maxAttempts = 3;
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(private readonly db: PrismaService, private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService, private readonly calendar: LearningCalendarService,
    private readonly progress: ProgressOverviewService, private readonly notifications: NotificationService) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.runCycle(); }, 10_000);
    this.timer.unref();
    void this.runCycle();
  }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }
  private async runCycle(): Promise<void> {
    if (this.running) return;
    this.running = true;
    try { await this.tick(); } catch { this.logger.error({ event: 'notification-digest-worker-cycle-failed' }); }
    finally { this.running = false; }
  }

  /** Atomic PostgreSQL claim; an expired lease can be reclaimed after process restart. */
  async tick(now = new Date()): Promise<{ claimed: number; completed: number; cancelled: number; retried: number }> {
    await this.db.durableJob.updateMany({ where: { jobKind: 'LEARNING_DIGEST', status: { in: ['PENDING', 'RUNNING'] },
      expiresAt: { lte: now } }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
    await this.db.durableJob.updateMany({ where: { jobKind: 'LEARNING_DIGEST', status: 'RUNNING',
      attemptCount: { gte: this.maxAttempts }, leaseUntil: { lte: now } },
      data: { status: 'FAILED', leaseOwner: null, leaseUntil: null, lastErrorCode: 'LEASE_ATTEMPTS_EXHAUSTED' } });
    const candidates = await this.db.durableJob.findMany({ where: { jobKind: 'LEARNING_DIGEST', dueAt: { lte: now },
      expiresAt: { gt: now }, attemptCount: { lt: this.maxAttempts },
      OR: [{ status: 'PENDING' }, { status: 'RUNNING', leaseUntil: { lte: now } }] },
      orderBy: [{ dueAt: 'asc' }, { id: 'asc' }], take: 25 });
    const result = { claimed: 0, completed: 0, cancelled: 0, retried: 0 };
    for (const candidate of candidates) {
      const leaseOwner = randomUUID();
      const claimed = await this.db.durableJob.updateMany({ where: { id: candidate.id, attemptCount: { lt: this.maxAttempts },
        OR: [{ status: 'PENDING', dueAt: { lte: now } }, { status: 'RUNNING', leaseUntil: { lte: now } }] },
        data: { status: 'RUNNING', leaseOwner, leaseUntil: new Date(now.getTime() + 120_000), attemptCount: { increment: 1 } } });
      if (claimed.count !== 1) continue;
      result.claimed++;
      try {
        const outcome = await this.db.$transaction(async (tx) => {
          const job = await tx.durableJob.findUniqueOrThrow({ where: { id: candidate.id } });
          if (job.status !== 'RUNNING' || job.leaseOwner !== leaseOwner) return 'LOST';
          const payload = payloadOf(job.payloadMinimal);
          let eligible = !!payload && job.expiresAt !== null && now >= job.dueAt && now < job.expiresAt;
          if (eligible && payload) {
            eligible = await this.access.isActiveAccountInTransaction(tx, payload.accountId) &&
              await this.access.hasValidSessionInTransaction(tx, payload.accountId, now);
            if (eligible) await this.access.requireActiveAccountInTransaction(tx, payload.accountId);
          }
          if (eligible && payload) {
            const preference = await tx.notificationPreference.findUnique({ where: { accountId: payload.accountId } });
            const active = await this.environments.activeOwnedEnvironmentInTransaction(tx, payload.accountId);
            eligible = !!preference?.learningEnabled && active?.environmentId === payload.environmentId &&
              active.contextVersion.toString() === payload.contextVersion;
          }
          if (eligible && payload) {
            const day = await this.calendar.currentDayAtInTransaction(tx, payload.accountId, now);
            eligible = day.id === job.sourceRef && now < day.endsAt;
            if (eligible) {
              const reasons = await this.progress.reminderReasonsInTransaction(tx, payload.accountId, payload.environmentId, day);
              eligible = Object.values(reasons).some(Boolean);
              if (eligible) await this.notifications.recordLearningDigestInTransaction(tx, payload.accountId,
                payload.environmentId, day.id, payload.contextVersion, now, day.endsAt, eligiblePushAt(now, day));
            }
          }
          const finalized = await tx.durableJob.updateMany({ where: { id: job.id, status: 'RUNNING', leaseOwner },
            data: { status: eligible ? 'DONE' : 'CANCELLED', leaseOwner: null, leaseUntil: null } });
          if (finalized.count !== 1) throw new Error('DIGEST_LEASE_LOST');
          return eligible ? 'DONE' : 'CANCELLED';
        });
        if (outcome === 'DONE') result.completed++;
        if (outcome === 'CANCELLED') result.cancelled++;
      } catch {
        const attempts = candidate.attemptCount + 1;
        const retryAt = new Date(now.getTime() + Math.min(60_000 * 2 ** attempts, 300_000));
        const retry = attempts < this.maxAttempts && candidate.expiresAt !== null && retryAt < candidate.expiresAt;
        const changed = await this.db.durableJob.updateMany({ where: { id: candidate.id, status: 'RUNNING', leaseOwner },
          data: { status: retry ? 'PENDING' : 'FAILED', leaseOwner: null, leaseUntil: null,
            ...(retry ? { dueAt: retryAt } : {}), lastErrorCode: 'DIGEST_PROCESSING_FAILED' } });
        if (retry && changed.count === 1) result.retried++;
        if (!retry && changed.count === 1) this.logger.warn({ event: 'notification-digest-attempts-exhausted' });
      }
    }
    return result;
  }
}
