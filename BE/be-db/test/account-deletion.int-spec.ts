import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import { AuthService } from '../src/modules/identity-access/auth.service';
import { DeviceBindingService } from '../src/modules/notifications/device-binding.service';
import { NotificationService } from '../src/modules/notifications/notification.service';

describe('C6.5D Account deletion owner cutoff with PostgreSQL', () => {
  let db: PrismaService, auth: AuthService, access: AccountAccessService, devices: DeviceBindingService, notices: NotificationService;
  const accounts: string[] = [];
  async function fixture() {
    const accountId = randomUUID(); accounts.push(accountId);
    const now = new Date();
    await db.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`,
      contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await db.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'),
      issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000),
      idleSeconds: 86_400, rememberMe: false } });
    const grant = randomBytes(32).toString('hex');
    await db.reauthGrant.create({ data: { accountId, sessionId: session.id, secretDigest: createHash('sha256').update(grant).digest('hex'),
      operationScope: 'ACCOUNT_DELETE', issuedAt: now, expiresAt: new Date(now.getTime() + 300_000) } });
    return { accountId, sessionId: session.id, grant, now };
  }
  beforeAll(async () => {
    db = new PrismaService(loadAppConfig(process.env)); await db.$connect();
    access = new AccountAccessService();
    auth = new AuthService(db, { sendInitialCode: async () => {} }, { isCompromised: async () => false },
      { hmacKey: Buffer.alloc(32, 1), termsVersion: 'test', privacyVersion: 'test' });
    devices = new DeviceBindingService(db, access, Buffer.alloc(32, 2));
    notices = new NotificationService(db, access);
  });
  afterAll(async () => {
    await db.notificationDelivery.deleteMany({ where: { inbox: { recipientAccountId: { in: accounts } } } });
    const inbox = await db.notificationInbox.findMany({ where: { recipientAccountId: { in: accounts } }, select: { id: true } });
    await db.durableJob.deleteMany({ where: { sourceRef: { in: inbox.map((row) => row.id) } } });
    await db.notificationInbox.deleteMany({ where: { recipientAccountId: { in: accounts } } });
    await db.devicePushBinding.deleteMany({ where: { accountId: { in: accounts } } });
    await db.reauthGrant.deleteMany({ where: { accountId: { in: accounts } } });
    await db.authSession.deleteMany({ where: { accountId: { in: accounts } } });
    await db.account.deleteMany({ where: { id: { in: accounts } } });
    await db.$disconnect();
  });

  it('atomically cuts off an exact Account, sessions, reauth and Push ciphertext after fresh proof', async () => {
    const target = await fixture(), survivor = await fixture();
    const secondSession = await db.authSession.create({ data: { accountId: target.accountId,
      secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: target.now,
      lastUserActivityAt: target.now, absoluteExpiresAt: new Date(target.now.getTime() + 7 * 86_400_000), idleSeconds: 86_400,
      rememberMe: false } });
    await devices.bind(target, randomUUID(), 'synthetic-push-token-for-internal-test-1234', true, 0);
    await devices.bind(survivor, randomUUID(), 'synthetic-push-token-for-survivor-1234567', true, 0);
    const notice = await db.notificationInbox.create({ data: { recipientAccountId: target.accountId, kind: 'SECURITY_ACCOUNT',
      sourceEventKey: `SECURITY:${randomUUID()}` } });
    const queued = await db.durableJob.create({ data: { jobKind: 'NOTIFICATION_DELIVERY', sourceKind: 'NOTIFICATION_INBOX',
      sourceRef: notice.id, dedupeKey: `NOTIFICATION_DELIVERY:${notice.id}`, dueAt: target.now, status: 'PENDING' } });
    await db.$transaction(async (tx) => {
      await auth.acceptAccountDeletionInTransaction(tx, target, 1, target.grant, target.now);
      await devices.invalidateAccountInTransaction(tx, target.accountId, target.now);
      await notices.invalidateAccountInTransaction(tx, target.accountId, target.now);
    });
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'DELETING', version: 2,
      inaccessibleAt: target.now });
    expect(await db.authSession.count({ where: { accountId: target.accountId, revokedAt: null } })).toBe(0);
    expect(await db.reauthGrant.count({ where: { accountId: target.accountId, revokedAt: null } })).toBe(0);
    const binding = await db.devicePushBinding.findFirstOrThrow({ where: { accountId: target.accountId } });
    expect(Buffer.from(binding.pushAddressCiphertext)).toHaveLength(0);
    expect(binding.invalidatedAt).not.toBeNull();
    expect((await db.notificationInbox.findUniqueOrThrow({ where: { id: notice.id } })).invalidatedAt).not.toBeNull();
    expect((await db.durableJob.findUniqueOrThrow({ where: { id: queued.id } })).status).toBe('CANCELLED');
    expect((await db.devicePushBinding.findFirstOrThrow({ where: { accountId: survivor.accountId } })).invalidatedAt).toBeNull();
    await expect(db.$transaction((tx) => access.requireActive(tx, { accountId: target.accountId, sessionId: secondSession.id })))
      .rejects.toBeDefined();
    await expect(db.$transaction((tx) => access.requireActive(tx, { accountId: survivor.accountId, sessionId: survivor.sessionId })))
      .resolves.toBeUndefined();
  });

  it('rolls back an invalid or stale proof and accepts only one concurrent cutoff', async () => {
    const target = await fixture();
    await expect(db.$transaction((tx) => auth.acceptAccountDeletionInTransaction(tx, target, 1, '0'.repeat(64), target.now)))
      .rejects.toBeDefined();
    await expect(db.$transaction((tx) => auth.acceptAccountDeletionInTransaction(tx, target, 2, target.grant, target.now)))
      .rejects.toThrow('ACCOUNT_VERSION_CONFLICT');
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'ACTIVE', version: 1 });
    expect(await db.reauthGrant.findFirstOrThrow({ where: { accountId: target.accountId } })).toMatchObject({ consumedAt: null });
    const outcomes = await Promise.allSettled([
      db.$transaction((tx) => auth.acceptAccountDeletionInTransaction(tx, target, 1, target.grant, target.now)),
      db.$transaction((tx) => auth.acceptAccountDeletionInTransaction(tx, target, 1, target.grant, target.now)),
    ]);
    expect(outcomes.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(await db.authSession.count({ where: { accountId: target.accountId, revokedAt: null } })).toBe(0);
  });
});
