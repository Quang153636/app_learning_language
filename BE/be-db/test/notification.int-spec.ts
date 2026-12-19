import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { NotificationService } from '../src/modules/notifications/notification.service';
import { NotificationRetentionWorker } from '../src/modules/notifications/notification-retention.worker';

describe('C6.1 Notification foundation with PostgreSQL', () => {
  let db: PrismaService;
  let notifications: NotificationService;
  const accounts: string[] = [];
  async function learner() {
    const id = randomUUID(); accounts.push(id); const now = new Date();
    await db.account.create({ data: { id, contactEmail: `${id}@example.test`, contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await db.authSession.create({ data: { accountId: id, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'),
      issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86400000), idleSeconds: 86400, rememberMe: false } });
    return { actor: { accountId: id, sessionId: session.id } as AuthorizedAccountActor, sessionId: session.id };
  }
  beforeAll(async () => { db = new PrismaService(loadAppConfig(process.env)); await db.$connect(); notifications = new NotificationService(db, new AccountAccessService()); });
  afterAll(async () => {
    await db.notificationInbox.deleteMany({ where: { recipientAccountId: { in: accounts } } });
    await db.notificationPreference.deleteMany({ where: { accountId: { in: accounts } } });
    await db.accountBlock.deleteMany({ where: { OR: [{ blockerAccountId: { in: accounts } }, { blockedAccountId: { in: accounts } }] } });
    await db.learningEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await db.authSession.deleteMany({ where: { accountId: { in: accounts } } });
    await db.account.deleteMany({ where: { id: { in: accounts } } });
    await db.$disconnect();
  }, 60000);

  it('keeps optional preferences off by default and versioned for one Account', async () => {
    const one = await learner(); const two = await learner();
    expect(await notifications.preferences(one.actor)).toEqual({ learningEnabled: false, communityEnabled: false, version: 0 });
    expect(await notifications.updatePreferences(one.actor, 0, { learningEnabled: true })).toEqual({ learningEnabled: true, communityEnabled: false, version: 1 });
    expect(await notifications.preferences(two.actor)).toEqual({ learningEnabled: false, communityEnabled: false, version: 0 });
    await expect(notifications.updatePreferences(one.actor, 0, { communityEnabled: true })).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await notifications.updatePreferences(one.actor, 1, { communityEnabled: true })).toEqual({ learningEnabled: true, communityEnabled: true, version: 2 });
    await expect(notifications.updatePreferences(one.actor, 2, { securityEnabled: false } as never)).rejects.toMatchObject({ code: 'PREFERENCE_INVALID' });
  });

  it('serializes concurrent preference updates and rejects a revoked session', async () => {
    const owner = await learner();
    const outcomes = await Promise.allSettled([
      notifications.updatePreferences(owner.actor, 0, { learningEnabled: true }),
      notifications.updatePreferences(owner.actor, 0, { communityEnabled: true }),
    ]);
    expect(outcomes.filter((item) => item.status === 'fulfilled')).toHaveLength(1);
    expect(outcomes.filter((item) => item.status === 'rejected')).toHaveLength(1);
    expect((await notifications.preferences(owner.actor)).version).toBe(1);
    await db.authSession.update({ where: { id: owner.sessionId }, data: { revokedAt: new Date() } });
    await expect(notifications.preferences(owner.actor)).rejects.toBeDefined();
    await expect(notifications.updatePreferences(owner.actor, 1, { learningEnabled: false })).rejects.toBeDefined();
  });

  it('materializes one mandatory account-security inbox item per accepted event despite optional preferences being off', async () => {
    const owner = await learner(); const other = await learner(); const eventId = randomUUID();
    const [first, replay] = await Promise.all([
      db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'PASSWORD_CHANGED', eventId)),
      db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'PASSWORD_CHANGED', eventId)),
    ]);
    expect(replay.id).toBe(first.id);
    const page = await notifications.list(owner.actor, { category: 'ALL' });
    expect(page.items).toEqual([expect.objectContaining({ id: first.id, kind: 'SECURITY_ACCOUNT', messageCode: 'ACCOUNT_SECURITY_ACTIVITY', readAt: null })]);
    expect(JSON.stringify(page)).not.toContain(eventId);
    expect((await notifications.list(other.actor, { category: 'ALL' })).items).toEqual([]);
    expect(await notifications.unreadCount(owner.actor)).toEqual({ count: 1 });
    await expect(notifications.markRead(other.actor, first.id)).rejects.toMatchObject({ code: 'NOTIFICATION_UNAVAILABLE' });
    expect((await notifications.markRead(owner.actor, first.id)).readAt).not.toBeNull();
    expect((await notifications.markRead(owner.actor, first.id)).readAt).not.toBeNull();
    expect(await notifications.unreadCount(owner.actor)).toEqual({ count: 0 });
  });

  it('binds cursor and read-all watermark to one Account without consuming later arrivals', async () => {
    const owner = await learner(); const other = await learner();
    for (let index = 0; index < 3; index++)
      await db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'PASSWORD_CHANGED', randomUUID()));
    const first = await notifications.list(owner.actor, { category: 'ALL', limit: 1 });
    expect(first.items).toHaveLength(1); expect(first.nextCursor).toBeTruthy();
    const second = await notifications.list(owner.actor, { category: 'ALL', limit: 1, cursor: first.nextCursor! });
    expect(second.items[0].id).not.toBe(first.items[0].id);
    await expect(notifications.list(other.actor, { category: 'ALL', cursor: first.nextCursor! })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(notifications.list(owner.actor, { category: 'UNREAD', cursor: first.nextCursor! })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(notifications.markAllRead(other.actor, first.readAllWatermark)).rejects.toMatchObject({ code: 'WATERMARK_INVALID' });
    await db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'PASSWORD_CHANGED', randomUUID()));
    expect(await notifications.markAllRead(owner.actor, first.readAllWatermark)).toEqual({ count: 1 });
    expect(await notifications.markAllRead(owner.actor, first.readAllWatermark)).toEqual({ count: 1 });
    expect((await notifications.list(owner.actor, { category: 'UNREAD' })).items).toHaveLength(1);
  });

  it('fails closed for Community rows without source authorization and for inactive Accounts', async () => {
    const owner = await learner(); const blocker = await learner(); const id = randomUUID();
    const foreignEnvironment = await db.learningEnvironment.create({ data: { accountId: blocker.actor.accountId, languageCode: 'EN' } });
    await expect(db.notificationInbox.create({ data: { recipientAccountId: owner.actor.accountId, kind: 'COMMUNITY',
      sourceEventKey: `FOREIGN:${id}`, environmentId: foreignEnvironment.id, targetKind: 'POST', targetId: id } })).rejects.toBeDefined();
    await db.accountBlock.create({ data: { blockerAccountId: blocker.actor.accountId, blockedAccountId: owner.actor.accountId } });
    await db.notificationInbox.create({ data: { recipientAccountId: owner.actor.accountId, kind: 'COMMUNITY',
      sourceEventKey: `COMMUNITY:${id}`, targetKind: 'POST', targetId: id } });
    expect((await notifications.list(owner.actor, { category: 'ALL' })).items).toEqual([]);
    expect(await notifications.unreadCount(owner.actor)).toEqual({ count: 0 });
    await db.account.update({ where: { id: owner.actor.accountId }, data: { status: 'SUSPENDED' } });
    await expect(notifications.list(owner.actor, { category: 'ALL' })).rejects.toBeDefined();
    await expect(db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'METHOD_CHANGED', randomUUID()))).rejects.toBeDefined();
  });

  it('purges Inbox at 30 days from event creation without touching a younger Account notice', async () => {
    const owner = await learner(), other = await learner();
    const now = new Date();
    const expired = await db.notificationInbox.create({ data: { recipientAccountId: owner.actor.accountId,
      kind: 'SECURITY_ACCOUNT', sourceEventKey: `SECURITY:${randomUUID()}`,
      createdAt: new Date(now.getTime() - 30 * 86_400_000) } });
    const live = await db.notificationInbox.create({ data: { recipientAccountId: other.actor.accountId,
      kind: 'SECURITY_ACCOUNT', sourceEventKey: `SECURITY:${randomUUID()}`,
      createdAt: new Date(now.getTime() - 30 * 86_400_000 + 1) } });
    const staleJob = await db.durableJob.create({ data: { jobKind: 'NOTIFICATION_DELIVERY', sourceKind: 'NOTIFICATION_INBOX',
      sourceRef: expired.id, dedupeKey: `NOTIFICATION_DELIVERY:${expired.id}`, dueAt: now, status: 'PENDING' } });
    expect((await notifications.list(owner.actor, { category: 'ALL' })).items).toEqual([]);
    const worker = new NotificationRetentionWorker(db);
    expect(await worker.tick(now)).toBe(1);
    expect(await db.notificationInbox.findUnique({ where: { id: expired.id } })).toBeNull();
    expect(await db.durableJob.findUnique({ where: { id: staleJob.id } })).toBeNull();
    expect(await db.notificationInbox.findUnique({ where: { id: live.id } })).not.toBeNull();
    expect(await worker.tick(now)).toBe(0);
  });
});
