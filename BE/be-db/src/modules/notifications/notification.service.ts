import { Injectable } from '@nestjs/common';
import { createHmac, timingSafeEqual } from 'node:crypto';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { NotificationError } from './notification.error';

export interface NotificationPreferences {
  learningEnabled: boolean;
  communityEnabled: boolean;
  version: number;
}
type SecurityEventKind = 'PASSWORD_CHANGED' | 'PASSWORD_RECOVERED' | 'EMAIL_CHANGED' | 'METHOD_CHANGED';
type Category = 'ALL' | 'UNREAD' | 'LEARNING' | 'COMMUNITY' | 'SECURITY_ACCOUNT' | 'MODERATION';
type SafeNotification = { id: string; kind: 'SECURITY_ACCOUNT'; messageCode: 'ACCOUNT_SECURITY_ACTIVITY'; createdAt: Date; readAt: Date | null };
type NotificationPage = { items: SafeNotification[]; nextCursor: string | null; readAllWatermark: string };
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;

@Injectable()
export class NotificationService {
  private readonly cursorKey = (() => {
    const key = process.env.AUTH_HMAC_KEY;
    if (!key || !/^[0-9a-f]{64}$/iu.test(key)) throw new Error('NOTIFICATION_CURSOR_CONFIGURATION_INVALID');
    return createHmac('sha256', Buffer.from(key, 'hex')).update('LINGOLENS_NOTIFICATION_CURSOR_V1').digest();
  })();
  constructor(private readonly prisma: PrismaService, private readonly accounts: AccountAccessService) {}

  async invalidateAccountInTransaction(tx: Prisma.TransactionClient, accountId: string, now: Date): Promise<void> {
    const inbox = await tx.notificationInbox.findMany({ where: { recipientAccountId: accountId }, select: { id: true } });
    const ids = inbox.map((row) => row.id);
    await tx.notificationInbox.updateMany({ where: { recipientAccountId: accountId, invalidatedAt: null },
      data: { invalidatedAt: now } });
    if (ids.length) {
      await tx.notificationDelivery.updateMany({ where: { inboxId: { in: ids }, status: { in: ['PENDING', 'RUNNING'] } },
        data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
      await tx.notificationDelivery.updateMany({ where: { inboxId: { in: ids } },
        data: { destinationCiphertext: null, destinationDigest: null } });
      await tx.durableJob.updateMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: ids },
        status: { in: ['PENDING', 'RUNNING'] } }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
    }
    await tx.durableJob.updateMany({ where: { jobKind: 'LEARNING_DIGEST',
      dedupeKey: { startsWith: `LEARNING_DIGEST:${accountId}:` }, status: { in: ['PENDING', 'RUNNING'] } },
    data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
  }

  async removeAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    const inboxIds = (await tx.notificationInbox.findMany({ where: { recipientAccountId: accountId },
      select: { id: true } })).map((row) => row.id);
    if (inboxIds.length) {
      const deliveryJobs = (await tx.notificationDelivery.findMany({ where: { inboxId: { in: inboxIds } },
        select: { jobId: true } })).map((row) => row.jobId);
      await tx.notificationDelivery.deleteMany({ where: { inboxId: { in: inboxIds } } });
      await tx.durableJob.deleteMany({ where: { id: { in: deliveryJobs } } });
      await tx.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: inboxIds } } });
      await tx.notificationInbox.deleteMany({ where: { id: { in: inboxIds } } });
    }
    await tx.durableJob.deleteMany({ where: { jobKind: 'LEARNING_DIGEST',
      dedupeKey: { startsWith: `LEARNING_DIGEST:${accountId}:` } } });
    await tx.notificationPreference.deleteMany({ where: { accountId } });
  }

  async removeEnvironmentInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string,
    deletedCommunityTargetIds: readonly string[]): Promise<string[]> {
    const rows = await tx.notificationInbox.findMany({ where: { OR: [
      { recipientAccountId: accountId, environmentId },
      { targetId: { in: [...deletedCommunityTargetIds] } },
    ] }, select: { id: true } });
    const inboxIds = rows.map((row) => row.id);
    if (inboxIds.length) {
      await tx.notificationDelivery.deleteMany({ where: { OR: [
        { inboxId: { in: inboxIds } }, { job: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: inboxIds } } },
      ] } });
      await tx.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: inboxIds } } });
      await tx.notificationInbox.deleteMany({ where: { id: { in: inboxIds } } });
    }
    const digestJobs = await tx.$queryRaw<{ id: string }[]>`
      SELECT id FROM durable_job WHERE job_kind = 'LEARNING_DIGEST'
      AND payload_minimal->>'environmentId' = ${environmentId}
    `;
    if (digestJobs.length) await tx.durableJob.deleteMany({ where: { id: { in: digestJobs.map((job) => job.id) } } });
    return inboxIds;
  }

  async removeCommunityTargetsInTransaction(tx: Prisma.TransactionClient, targetIds: readonly string[]): Promise<void> {
    if (!targetIds.length) return;
    const rows = await tx.notificationInbox.findMany({ where: { targetKind: { in: ['POST', 'COMMENT'] },
      targetId: { in: [...targetIds] } }, select: { id: true } });
    const ids = rows.map((row) => row.id);
    if (!ids.length) return;
    await tx.notificationDelivery.deleteMany({ where: { inboxId: { in: ids } } });
    await tx.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: ids } } });
    await tx.notificationInbox.deleteMany({ where: { id: { in: ids } } });
  }

  async preferences(actor: AuthorizedAccountActor): Promise<NotificationPreferences> {
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const row = await tx.notificationPreference.findUnique({ where: { accountId: actor.accountId } });
      return { learningEnabled: row?.learningEnabled ?? false, communityEnabled: row?.communityEnabled ?? false, version: row?.version ?? 0 };
    });
  }

  async updatePreferences(actor: AuthorizedAccountActor, expectedVersion: number,
    patch: { learningEnabled?: boolean; communityEnabled?: boolean }): Promise<NotificationPreferences> {
    if (!Number.isSafeInteger(expectedVersion) || expectedVersion < 0 || expectedVersion > 2_147_483_647 ||
      !patch || typeof patch !== 'object' || Array.isArray(patch) || !Object.values(patch).some((value) => value !== undefined) ||
      Object.keys(patch).some((key) => !['learningEnabled', 'communityEnabled'].includes(key)) ||
      Object.values(patch).some((value) => value !== undefined && typeof value !== 'boolean')) throw new NotificationError('PREFERENCE_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const current = await tx.notificationPreference.findUnique({ where: { accountId: actor.accountId } });
      if ((current?.version ?? 0) !== expectedVersion) throw new NotificationError('VERSION_CONFLICT');
      const learningEnabled = patch.learningEnabled ?? current?.learningEnabled ?? false;
      const communityEnabled = patch.communityEnabled ?? current?.communityEnabled ?? false;
      if (current?.learningEnabled === learningEnabled && current.communityEnabled === communityEnabled)
        return { learningEnabled, communityEnabled, version: current.version };
      if (!current && !learningEnabled && !communityEnabled) return { learningEnabled, communityEnabled, version: 0 };
      const row = current
        ? await tx.notificationPreference.update({ where: { accountId: actor.accountId }, data: { learningEnabled, communityEnabled,
          version: { increment: 1 } } })
        : await tx.notificationPreference.create({ data: { accountId: actor.accountId, learningEnabled, communityEnabled } });
      if (current?.learningEnabled && !learningEnabled) {
        await tx.durableJob.updateMany({ where: { jobKind: 'LEARNING_DIGEST', dedupeKey: { startsWith: `LEARNING_DIGEST:${actor.accountId}:` },
          status: { in: ['PENDING', 'RUNNING'] } }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null,
            lastErrorCode: 'PREFERENCE_DISABLED' } });
        const inbox = await tx.notificationInbox.findMany({ where: { recipientAccountId: actor.accountId, kind: 'LEARNING' }, select: { id: true } });
        await tx.durableJob.updateMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: inbox.map((item) => item.id) },
          status: 'PENDING' }, data: { status: 'CANCELLED' } });
      }
      return { learningEnabled: row.learningEnabled, communityEnabled: row.communityEnabled, version: row.version };
    });
  }

  // Called only by a business owner inside its accepted action transaction. No transport delivery is implied.
  async recordSecurityIntentInTransaction(tx: Prisma.TransactionClient, recipientAccountId: string,
    eventKind: SecurityEventKind, eventId: string): Promise<{ id: string }> {
    if (!['PASSWORD_CHANGED', 'PASSWORD_RECOVERED', 'EMAIL_CHANGED', 'METHOD_CHANGED'].includes(eventKind) || !uuid.test(eventId))
      throw new NotificationError('INTENT_INVALID');
    await this.accounts.requireActiveAccountInTransaction(tx, recipientAccountId);
    const sourceEventKey = `${eventKind}:${eventId.toLowerCase()}`;
    const existing = await tx.notificationInbox.findUnique({ where: { recipientAccountId_sourceEventKey: { recipientAccountId, sourceEventKey } } });
    if (existing) {
      if (existing.kind !== 'SECURITY_ACCOUNT') throw new NotificationError('INTENT_CONFLICT');
      return { id: existing.id };
    }
    const row = await tx.notificationInbox.create({ data: { recipientAccountId, kind: 'SECURITY_ACCOUNT', sourceEventKey } });
    return { id: row.id };
  }

  // Called by the digest worker only after Progress and ownership are rechecked in the same transaction.
  async recordLearningDigestInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string,
    learningDayId: string, contextVersion: string, now: Date, expiresAt: Date, pushDueAt: Date | null): Promise<{ id: string }> {
    const sourceEventKey = `LEARNING_DIGEST:${learningDayId}`;
    const existing = await tx.notificationInbox.findUnique({ where: { recipientAccountId_sourceEventKey: { recipientAccountId: accountId, sourceEventKey } } });
    const row = existing ?? await tx.notificationInbox.create({ data: { recipientAccountId: accountId, kind: 'LEARNING',
      environmentId, learningDayId, sourceEventKey, summaryKey: 'LEARNING_DIGEST' } });
    if (row.kind !== 'LEARNING' || row.environmentId !== environmentId || row.learningDayId !== learningDayId || row.invalidatedAt)
      throw new NotificationError('INTENT_CONFLICT');
    const dedupeKey = `NOTIFICATION_DELIVERY:${row.id}`;
    if (pushDueAt && !await tx.durableJob.findUnique({ where: { dedupeKey }, select: { id: true } }))
      await tx.durableJob.create({ data: { jobKind: 'NOTIFICATION_DELIVERY', sourceKind: 'NOTIFICATION_INBOX', sourceRef: row.id,
        dedupeKey, dueAt: pushDueAt, expiresAt, status: 'PENDING',
        payloadMinimal: { accountId, environmentId, learningDayId, contextVersion, channel: 'PUSH' } } });
    return { id: row.id };
  }

  async list(actor: AuthorizedAccountActor, options: { category?: Category; cursor?: string; limit?: number }): Promise<NotificationPage> {
    const category = options.category ?? 'ALL';
    if (!['ALL', 'UNREAD', 'LEARNING', 'COMMUNITY', 'SECURITY_ACCOUNT', 'MODERATION'].includes(category))
      throw new NotificationError('CATEGORY_INVALID');
    const limit = options.limit ?? 20;
    if (!Number.isSafeInteger(limit) || limit < 1 || limit > 50) throw new NotificationError('PAGE_INVALID');
    const scope = JSON.stringify({ accountId: actor.accountId, category });
    const after = options.cursor ? this.readSigned(options.cursor, scope) : null;
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const highest = await tx.notificationInbox.findFirst({ where: this.visibleWhere(actor.accountId), orderBy: { sequence: 'desc' }, select: { sequence: true } });
      const readAllWatermark = this.sign(JSON.stringify({ accountId: actor.accountId, sequence: (highest?.sequence ?? 0n).toString() }));
      if (['LEARNING', 'COMMUNITY', 'MODERATION'].includes(category)) return { items: [], nextCursor: null, readAllWatermark };
      const rows = await tx.notificationInbox.findMany({ where: { ...this.visibleWhere(actor.accountId),
        ...(category === 'UNREAD' ? { readAt: null } : {}), ...(after ? { sequence: { lt: BigInt(after.sequence) } } : {}) },
        orderBy: { sequence: 'desc' }, take: limit + 1 });
      const page = rows.slice(0, limit);
      return { items: page.map((row) => ({ id: row.id, kind: 'SECURITY_ACCOUNT' as const,
        messageCode: 'ACCOUNT_SECURITY_ACTIVITY' as const, createdAt: row.createdAt, readAt: row.readAt })),
        nextCursor: rows.length > limit && page.length ? this.sign(JSON.stringify({ scope, sequence: page.at(-1)!.sequence.toString() })) : null,
        readAllWatermark };
    });
  }

  async unreadCount(actor: AuthorizedAccountActor): Promise<{ count: number }> {
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      return { count: await tx.notificationInbox.count({ where: { ...this.visibleWhere(actor.accountId), readAt: null } }) };
    });
  }

  async markRead(actor: AuthorizedAccountActor, notificationId: string): Promise<{ id: string; readAt: Date }> {
    if (!uuid.test(notificationId)) throw new NotificationError('NOTIFICATION_UNAVAILABLE');
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const row = await tx.notificationInbox.findFirst({ where: { ...this.visibleWhere(actor.accountId), id: notificationId } });
      if (!row) throw new NotificationError('NOTIFICATION_UNAVAILABLE');
      if (!row.readAt) await tx.notificationInbox.update({ where: { id: row.id }, data: { readAt: new Date() } });
      const current = await tx.notificationInbox.findUniqueOrThrow({ where: { id: row.id } });
      return { id: row.id, readAt: current.readAt! };
    });
  }

  async markAllRead(actor: AuthorizedAccountActor, watermark: string): Promise<{ count: number }> {
    const signed = this.readSigned(watermark, null);
    if (signed.accountId !== actor.accountId) throw new NotificationError('WATERMARK_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      await tx.notificationInbox.updateMany({ where: { ...this.visibleWhere(actor.accountId), readAt: null,
        sequence: { lte: BigInt(signed.sequence) } }, data: { readAt: new Date() } });
      return { count: await tx.notificationInbox.count({ where: { ...this.visibleWhere(actor.accountId), readAt: null } }) };
    });
  }

  private visibleWhere(recipientAccountId: string) {
    // Optional sources remain denied until their owner supplies a live eligibility recheck.
    return { recipientAccountId, kind: 'SECURITY_ACCOUNT', invalidatedAt: null, environmentId: null, learningDayId: null,
      createdAt: { gt: new Date(Date.now() - 30 * 86_400_000) } };
  }
  private sign(payload: string): string {
    const body = Buffer.from(payload).toString('base64url');
    return `${body}.${createHmac('sha256', this.cursorKey).update(body).digest('base64url')}`;
  }
  private readSigned(value: string, scope: string | null): { scope?: string; accountId?: string; sequence: string } {
    if (typeof value !== 'string' || value.length > 2048) throw new NotificationError('CURSOR_INVALID');
    const [body, signature, extra] = value.split('.');
    if (!body || !signature || extra) throw new NotificationError('CURSOR_INVALID');
    const actual = Buffer.from(signature, 'base64url');
    const expected = createHmac('sha256', this.cursorKey).update(body).digest();
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) throw new NotificationError('CURSOR_INVALID');
    try {
      const parsed = JSON.parse(Buffer.from(body, 'base64url').toString('utf8')) as { scope?: string; accountId?: string; sequence: string };
      if (!/^(0|[1-9][0-9]{0,18})$/u.test(parsed.sequence) || (scope !== null && parsed.scope !== scope) ||
        (scope === null && (!parsed.accountId || parsed.scope !== undefined))) throw new Error();
      return parsed;
    } catch { throw new NotificationError(scope === null ? 'WATERMARK_INVALID' : 'CURSOR_INVALID'); }
  }
}
