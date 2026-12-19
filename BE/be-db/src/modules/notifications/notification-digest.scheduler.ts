import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import { LearningCalendarService } from '../progress/learning-calendar.service';
import { digestDueAt } from './notification-digest.time';
import { SafeLogger } from '../../platform/observability/safe-logger';

@Injectable()
export class NotificationDigestScheduler implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(private readonly db: PrismaService, private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService, private readonly calendar: LearningCalendarService) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.runCycle(); }, 60_000);
    this.timer.unref();
    void this.runCycle();
  }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }
  private async runCycle(): Promise<void> {
    if (this.running) return;
    this.running = true;
    try { await this.scheduleDue(); } catch { this.logger.error({ event: 'notification-digest-schedule-cycle-failed' }); }
    finally { this.running = false; }
  }

  /** Bounded per-page PostgreSQL scan; no external delivery is started by this method. */
  async scheduleDue(now = new Date()): Promise<{ scheduled: number }> {
    let scheduled = 0;
    let failed = 0;
    let after: string | undefined;
    while (true) {
      const subscribers = await this.db.notificationPreference.findMany({ where: { learningEnabled: true, ...(after ? { accountId: { gt: after } } : {}) },
        select: { accountId: true }, orderBy: { accountId: 'asc' }, take: 1000 });
      if (!subscribers.length) break;
      after = subscribers.at(-1)!.accountId;
      for (const { accountId } of subscribers) {
      try {
        scheduled += await this.db.$transaction(async (tx) => {
          await this.access.requireActiveAccountInTransaction(tx, accountId);
          if (!await this.access.hasValidSessionInTransaction(tx, accountId, now)) return 0;
          if (!(await tx.notificationPreference.findUnique({ where: { accountId } }))?.learningEnabled) return 0;
          const active = await this.environments.activeOwnedEnvironmentInTransaction(tx, accountId);
          if (!active) return 0;
          const day = await this.calendar.currentDayAtInTransaction(tx, accountId, now);
          const dueAt = digestDueAt(day);
          if (!dueAt || dueAt <= now || dueAt >= day.endsAt) return 0;
          // Reasons can become valid before 19:00; Progress owns the authoritative send-time check.
          const dedupeKey = `LEARNING_DIGEST:${accountId}:${day.id}`;
          const existing = await tx.durableJob.findUnique({ where: { dedupeKey } });
          if (existing) {
            if (existing.status !== 'CANCELLED' || existing.lastErrorCode !== 'PREFERENCE_DISABLED' ||
              existing.attemptCount !== 0 || existing.dueAt <= now) return 0;
            const changed = await tx.durableJob.updateMany({ where: { id: existing.id, status: 'CANCELLED', lastErrorCode: 'PREFERENCE_DISABLED', attemptCount: 0 },
              data: { status: 'PENDING', dueAt, expiresAt: day.endsAt, lastErrorCode: null,
                payloadMinimal: { accountId, environmentId: active.environmentId, contextVersion: active.contextVersion.toString() } } });
            return changed.count;
          }
          await tx.durableJob.create({ data: { jobKind: 'LEARNING_DIGEST', sourceKind: 'LEARNING_DAY', sourceRef: day.id,
            dedupeKey, dueAt, expiresAt: day.endsAt, status: 'PENDING',
            payloadMinimal: { accountId, environmentId: active.environmentId, contextVersion: active.contextVersion.toString() } } });
          return 1;
        });
      } catch { // An invalid subscriber must not stop scheduling other accounts.
        failed++;
        continue;
      }
      }
      if (subscribers.length < 1000) break;
    }
    if (failed) this.logger.warn({ event: 'notification-digest-schedule-accounts-failed', count: failed });
    return { scheduled };
  }
}
