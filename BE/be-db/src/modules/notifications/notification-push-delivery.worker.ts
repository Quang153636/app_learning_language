import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import type { DurableJob, Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import { LearningCalendarService } from '../progress/learning-calendar.service';
import { ProgressOverviewService } from '../progress/progress-overview.service';
import { DeviceBindingService } from './device-binding.service';
import { eligiblePushAt } from './notification-digest.time';
import { PushDeliveryError, type PushDeliveryPort } from './push-delivery.port';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;
type DeliveryPayload = { accountId: string; environmentId: string; learningDayId: string; contextVersion: string; channel: 'PUSH' };
function parsePayload(value: unknown): DeliveryPayload | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  const item = value as Record<string, unknown>;
  if (typeof item.accountId !== 'string' || !uuid.test(item.accountId) ||
    typeof item.environmentId !== 'string' || !uuid.test(item.environmentId) ||
    typeof item.learningDayId !== 'string' || !uuid.test(item.learningDayId) ||
    typeof item.contextVersion !== 'string' || !/^[1-9][0-9]{0,18}$/u.test(item.contextVersion) || item.channel !== 'PUSH') return null;
  return item as DeliveryPayload;
}

@Injectable()
export class NotificationPushDeliveryWorker {
  constructor(private readonly db: PrismaService, private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService, private readonly calendar: LearningCalendarService,
    private readonly progress: ProgressOverviewService, private readonly bindings: DeviceBindingService,
    private readonly port: PushDeliveryPort) {}

  /** Invoked only by the local fixture harness until B8 transport/key operations are approved. */
  async tick(now = new Date()): Promise<{ fanout: number; sent: number; cancelled: number; retried: number; unknown: number }> {
    const result = { fanout: 0, sent: 0, cancelled: 0, retried: 0, unknown: 0 };
    await this.db.durableJob.updateMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', status: { in: ['PENDING', 'RUNNING'] },
      expiresAt: { lte: now } }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
    await this.db.durableJob.updateMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', status: 'RUNNING', leaseUntil: { lte: now },
      attemptCount: { lt: 3 } }, data: { status: 'PENDING', leaseOwner: null, leaseUntil: null } });
    await this.db.notificationDelivery.updateMany({ where: { channel: 'PUSH', status: 'RUNNING', leaseUntil: { lte: now } },
      data: { status: 'UNKNOWN', leaseOwner: null, leaseUntil: null, lastErrorCode: 'OUTCOME_UNKNOWN' } });
    await this.db.notificationDelivery.updateMany({ where: { channel: 'PUSH', status: 'PENDING', job: { expiresAt: { lte: now } } },
      data: { status: 'CANCELLED', lastErrorCode: 'DAY_EXPIRED' } });
    const jobs = await this.db.durableJob.findMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', status: 'PENDING',
      dueAt: { lte: now }, expiresAt: { gt: now }, attemptCount: { lt: 3 } }, orderBy: { dueAt: 'asc' }, take: 25 });
    for (const job of jobs) {
      const leaseOwner = randomUUID();
      const claimed = await this.db.durableJob.updateMany({ where: { id: job.id, status: 'PENDING', dueAt: { lte: now }, attemptCount: { lt: 3 } },
        data: { status: 'RUNNING', leaseOwner, leaseUntil: new Date(now.getTime() + 120_000), attemptCount: { increment: 1 } } });
      if (!claimed.count) continue;
      try {
        const outcome = await this.db.$transaction(async (tx) => {
          const current = await tx.durableJob.findUniqueOrThrow({ where: { id: job.id } });
          if (current.status !== 'RUNNING' || current.leaseOwner !== leaseOwner) return 'LOST';
          const eligibility = await this.learningEligibility(tx, current, now);
          if (!eligibility) {
            await tx.durableJob.update({ where: { id: job.id }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
            return 'CANCELLED';
          }
          if (eligibility.pushAt > now) {
            await tx.durableJob.update({ where: { id: job.id }, data: { status: 'PENDING', dueAt: eligibility.pushAt,
              leaseOwner: null, leaseUntil: null } });
            return 'DEFERRED';
          }
          const rows = await tx.devicePushBinding.findMany({ where: { accountId: eligibility.accountId, invalidatedAt: null,
            osPermissionReported: true }, select: { id: true, tokenVersion: true } });
          await tx.notificationDelivery.createMany({ data: rows.map((row) => ({ jobId: job.id, inboxId: eligibility.inboxId,
            channel: 'PUSH', deviceBindingId: row.id, bindingTokenVersion: row.tokenVersion, status: 'PENDING', nextAttemptAt: now })),
            skipDuplicates: true });
          await tx.durableJob.update({ where: { id: job.id }, data: { status: 'DONE', leaseOwner: null, leaseUntil: null } });
          return 'DONE';
        });
        if (outcome === 'DONE') result.fanout++;
        if (outcome === 'CANCELLED') result.cancelled++;
      } catch {
        const attempts = job.attemptCount + 1;
        const retryAt = new Date(now.getTime() + 60_000 * attempts);
        const retry = attempts < 3 && job.expiresAt !== null && retryAt < job.expiresAt;
        await this.db.durableJob.updateMany({ where: { id: job.id, status: 'RUNNING', leaseOwner }, data: {
          status: retry ? 'PENDING' : 'FAILED', leaseOwner: null, leaseUntil: null,
          ...(retry ? { dueAt: retryAt } : {}), lastErrorCode: 'FANOUT_FAILED' } });
      }
    }
    const deliveries = await this.db.notificationDelivery.findMany({ where: { channel: 'PUSH', status: 'PENDING',
      OR: [{ nextAttemptAt: null }, { nextAttemptAt: { lte: now } }], job: { expiresAt: { gt: now } } },
      orderBy: { id: 'asc' }, take: 50 });
    for (const delivery of deliveries) {
      if (!delivery.deviceBindingId || !delivery.bindingTokenVersion) continue;
      const leaseOwner = randomUUID();
      const claimed = await this.db.notificationDelivery.updateMany({ where: { id: delivery.id, status: 'PENDING',
        attemptCount: { lt: 3 }, OR: [{ nextAttemptAt: null }, { nextAttemptAt: { lte: now } }] },
        data: { status: 'RUNNING', leaseOwner, leaseUntil: new Date(now.getTime() + 120_000), attemptCount: { increment: 1 } } });
      if (!claimed.count) continue;
      try {
        const eligibility = await this.db.$transaction(async (tx) => {
          const current = await tx.notificationDelivery.findUniqueOrThrow({ where: { id: delivery.id }, include: { job: true } });
          return current.status === 'RUNNING' && current.leaseOwner === leaseOwner
            ? this.learningEligibility(tx, current.job, now) : null;
        });
        if (!eligibility) {
          await this.finish(delivery.id, leaseOwner, 'CANCELLED', 'SOURCE_INVALID'); result.cancelled++; continue;
        }
        if (eligibility.pushAt > now) {
          await this.db.notificationDelivery.updateMany({ where: { id: delivery.id, status: 'RUNNING', leaseOwner },
            data: { status: 'PENDING', nextAttemptAt: eligibility.pushAt, leaseOwner: null, leaseUntil: null } });
          continue;
        }
        const bound = (await this.bindings.eligibleBindings(eligibility.accountId, now)).find((item) =>
          item.id === delivery.deviceBindingId && item.tokenVersion === delivery.bindingTokenVersion);
        if (!bound) { await this.finish(delivery.id, leaseOwner, 'CANCELLED', 'BINDING_INVALID'); result.cancelled++; continue; }
        await this.port.send({ bindingId: bound.id, token: bound.token, messageCode: 'LEARNING_DIGEST' });
        const changed = await this.db.notificationDelivery.updateMany({ where: { id: delivery.id, status: 'RUNNING', leaseOwner },
          data: { status: 'SENT', sentAt: now, leaseOwner: null, leaseUntil: null } });
        if (changed.count) result.sent++;
        else result.unknown++;
      } catch (error) {
        const code = error instanceof PushDeliveryError ? error.code : 'OUTCOME_UNKNOWN';
        if (code === 'TOKEN_INVALID' && delivery.deviceBindingId && delivery.bindingTokenVersion)
          await this.bindings.invalidateByProvider(delivery.deviceBindingId, delivery.bindingTokenVersion, now);
        const attempts = delivery.attemptCount + 1;
        const retryAt = new Date(now.getTime() + 60_000 * attempts);
        const retry = code === 'TRANSIENT' && attempts < 3 && retryAt < (await this.db.durableJob.findUniqueOrThrow({ where: { id: delivery.jobId } })).expiresAt!;
        const status = retry ? 'PENDING' : code === 'OUTCOME_UNKNOWN' ? 'UNKNOWN' : 'FAILED';
        await this.db.notificationDelivery.updateMany({ where: { id: delivery.id, status: 'RUNNING', leaseOwner },
          data: { status, nextAttemptAt: retry ? retryAt : null, leaseOwner: null, leaseUntil: null, lastErrorCode: code } });
        if (retry) result.retried++;
        if (status === 'UNKNOWN') result.unknown++;
      }
    }
    return result;
  }

  private async learningEligibility(tx: Prisma.TransactionClient, job: DurableJob, now: Date): Promise<{ accountId: string; inboxId: string; pushAt: Date } | null> {
    const payload = parsePayload(job.payloadMinimal);
    if (!payload || job.sourceKind !== 'NOTIFICATION_INBOX' || job.expiresAt === null || now >= job.expiresAt || now < job.dueAt) return null;
    const inbox = await tx.notificationInbox.findUnique({ where: { id: job.sourceRef } });
    if (!inbox || inbox.invalidatedAt || inbox.kind !== 'LEARNING' || inbox.recipientAccountId !== payload.accountId ||
      inbox.environmentId !== payload.environmentId || inbox.learningDayId !== payload.learningDayId) return null;
    if (!await this.access.isActiveAccountInTransaction(tx, payload.accountId)) return null;
    await this.access.requireActiveAccountInTransaction(tx, payload.accountId);
    if (!await this.access.hasValidSessionInTransaction(tx, payload.accountId, now) ||
      !(await tx.notificationPreference.findUnique({ where: { accountId: payload.accountId } }))?.learningEnabled) return null;
    const active = await this.environments.activeOwnedEnvironmentInTransaction(tx, payload.accountId);
    if (!active || active.environmentId !== payload.environmentId || active.contextVersion.toString() !== payload.contextVersion) return null;
    const day = await this.calendar.currentDayAtInTransaction(tx, payload.accountId, now);
    if (day.id !== payload.learningDayId) return null;
    const reasons = await this.progress.reminderReasonsInTransaction(tx, payload.accountId, payload.environmentId, day);
    if (!Object.values(reasons).some(Boolean)) return null;
    const pushAt = eligiblePushAt(now, day);
    return pushAt ? { accountId: payload.accountId, inboxId: inbox.id, pushAt } : null;
  }

  private async finish(id: string, leaseOwner: string, status: 'CANCELLED' | 'FAILED', code: string): Promise<void> {
    await this.db.notificationDelivery.updateMany({ where: { id, status: 'RUNNING', leaseOwner },
      data: { status, leaseOwner: null, leaseUntil: null, lastErrorCode: code } });
  }
}
