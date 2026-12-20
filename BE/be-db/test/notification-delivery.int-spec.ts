import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { DeviceBindingService } from '../src/modules/notifications/device-binding.service';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { LearningCalendarService } from '../src/modules/progress/learning-calendar.service';
import { ProgressOverviewService } from '../src/modules/progress/progress-overview.service';
import { NotificationService } from '../src/modules/notifications/notification.service';
import { NotificationDigestScheduler } from '../src/modules/notifications/notification-digest.scheduler';
import { NotificationDigestWorker } from '../src/modules/notifications/notification-digest.worker';
import { FixturePushDeliveryAdapter, PushDeliveryError } from '../src/modules/notifications/push-delivery.port';
import { NotificationPushDeliveryWorker } from '../src/modules/notifications/notification-push-delivery.worker';

describe('C6.3 protected device binding', () => {
  let db: PrismaService; let bindings: DeviceBindingService;
  const accountIds: string[] = [];
  async function owner(): Promise<AuthorizedAccountActor> {
    const accountId = randomUUID(); accountIds.push(accountId); const now = new Date();
    await db.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await db.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'),
      issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    return { accountId, sessionId: session.id } as AuthorizedAccountActor;
  }
  async function readyDigest(deviceCount = 1) {
    const actor = await owner();
    // Keep the simulated 19:00 digest within the session's allowed 24-hour idle lifetime.
    // The previous fixed date eventually made the session invalid at schedule time.
    const now = new Date();
    const due = new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate(), 19));
    if (due <= now) due.setUTCDate(due.getUTCDate() + 1);
    const scheduleAt = new Date(due.getTime() - 60 * 60 * 1000);
    const issuedAt = new Date(scheduleAt.getTime() - 60_000);
    await db.authSession.update({ where: { id: actor.sessionId }, data: {
      issuedAt, absoluteExpiresAt: new Date(issuedAt.getTime() + 7 * 86_400_000),
    } });
    const environment = await db.learningEnvironment.create({ data: { accountId: actor.accountId, languageCode: 'EN' } });
    await db.activeEnvironment.create({ data: { accountId: actor.accountId, environmentId: environment.id,
      contextVersion: 1n, selectedAt: scheduleAt } });
    await db.learningCalendar.create({ data: { accountId: actor.accountId, currentZone: 'UTC' } });
    await db.environmentGoal.create({ data: { environmentId: environment.id, currentGoal: 5 } });
    await db.notificationPreference.create({ data: { accountId: actor.accountId, learningEnabled: true } });
    for (let index = 0; index < deviceCount; index++)
      await bindings.bind(actor, randomUUID(), `fixture-${randomUUID()}-${randomUUID()}`, true, 0);
    const access = new AccountAccessService(); const environments = new EnvironmentService(db, access);
    const calendar = new LearningCalendarService(db, access, () => scheduleAt);
    const progress = new ProgressOverviewService(db, environments, calendar, access);
    const notifications = new NotificationService(db, access);
    const scheduler = new NotificationDigestScheduler(db, access, environments, calendar);
    const digest = new NotificationDigestWorker(db, access, environments, calendar, progress, notifications);
    expect(await scheduler.scheduleDue(scheduleAt)).toMatchObject({ scheduled: 1 });
    expect(await digest.tick(due)).toMatchObject({ completed: 1 });
    const port = new FixturePushDeliveryAdapter();
    const delivery = new NotificationPushDeliveryWorker(db, access, environments, calendar, progress, bindings, port);
    return { actor, environmentId: environment.id, due, port, delivery, notifications, access, environments, calendar, progress };
  }
  beforeAll(async () => {
    db = new PrismaService(loadAppConfig(process.env)); await db.$connect();
    bindings = new DeviceBindingService(db, new AccountAccessService(), Buffer.alloc(32, 7));
  });
  afterEach(async () => {
    const ids = accountIds.splice(0);
    if (!ids.length) return;
    await db.notificationDelivery.deleteMany({ where: { deviceBinding: { accountId: { in: ids } } } });
    await db.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: (await db.notificationInbox.findMany({ where: { recipientAccountId: { in: ids } }, select: { id: true } })).map((row) => row.id) } } });
    await db.durableJob.deleteMany({ where: { jobKind: 'LEARNING_DIGEST',
      OR: ids.map((accountId) => ({ dedupeKey: { startsWith: `LEARNING_DIGEST:${accountId}:` } })) } });
    await db.notificationInbox.deleteMany({ where: { recipientAccountId: { in: ids } } });
    await db.notificationPreference.deleteMany({ where: { accountId: { in: ids } } });
    await db.environmentDay.deleteMany({ where: { accountId: { in: ids } } });
    await db.environmentGoal.deleteMany({ where: { environment: { accountId: { in: ids } } } });
    await db.activeEnvironment.deleteMany({ where: { accountId: { in: ids } } });
    await db.learningDay.deleteMany({ where: { accountId: { in: ids } } });
    await db.learningCalendar.deleteMany({ where: { accountId: { in: ids } } });
    await db.learningEnvironment.deleteMany({ where: { accountId: { in: ids } } });
    await db.devicePushBinding.deleteMany({ where: { accountId: { in: ids } } });
    await db.authSession.deleteMany({ where: { accountId: { in: ids } } });
    await db.account.deleteMany({ where: { id: { in: ids } } });
  });
  afterAll(async () => {
    await db.$disconnect();
  });

  it('binds, rotates and revokes one device under the original session and version', async () => {
    const actor = await owner(); const deviceId = randomUUID();
    const firstToken = `fixture-${randomUUID()}-${randomUUID()}`;
    const secondToken = `fixture-${randomUUID()}-${randomUUID()}`;
    expect(await bindings.bind(actor, deviceId, firstToken, true, 0)).toMatchObject({ deviceId, tokenVersion: 1, active: true });
    const raw = await db.devicePushBinding.findFirstOrThrow({ where: { accountId: actor.accountId, deviceKey: deviceId } });
    expect(raw.pushAddressCiphertext.includes(Buffer.from(firstToken))).toBe(false);
    expect(JSON.stringify(await bindings.state(actor, deviceId))).not.toContain(firstToken);
    expect(await bindings.bind(actor, deviceId, secondToken, true, 1)).toMatchObject({ tokenVersion: 2, active: true });
    await expect(bindings.revoke(actor, deviceId, 1)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await bindings.revoke(actor, deviceId, 2)).toMatchObject({ tokenVersion: 3, active: false });
    expect(await bindings.eligibleBindings(actor.accountId, new Date())).toHaveLength(0);
  });

  it('keeps binding disabled when no approved local key is injected', async () => {
    const actor = await owner();
    const disabled = new DeviceBindingService(db, new AccountAccessService());
    await expect(disabled.bind(actor, randomUUID(), `fixture-${randomUUID()}-${randomUUID()}`, true, 0))
      .rejects.toMatchObject({ code: 'BINDING_DISABLED' });
  });

  it('invalidates a revoked session before reuse by a new Account on the same device', async () => {
    const first = await owner(); const second = await owner(); const deviceId = randomUUID();
    const token = `fixture-${randomUUID()}-${randomUUID()}`;
    await bindings.bind(first, deviceId, token, true, 0);
    await expect(bindings.bind(second, deviceId, token, true, 0)).rejects.toMatchObject({ code: 'BINDING_CONFLICT' });
    await db.authSession.update({ where: { id: first.sessionId }, data: { revokedAt: new Date() } });
    expect(await bindings.eligibleBindings(first.accountId, new Date())).toHaveLength(0);
    expect(await bindings.state(second, deviceId)).toMatchObject({ active: false, tokenVersion: 0 });
    expect(await bindings.bind(second, deviceId, token, true, 0)).toMatchObject({ active: true, tokenVersion: 1 });
    expect(await bindings.eligibleBindings(first.accountId, new Date())).toHaveLength(0);
    expect(await bindings.eligibleBindings(second.accountId, new Date())).toHaveLength(1);
  });

  it('fans one learning Inbox item to two fixture Push bindings without a provider call', async () => {
    const { actor, due, port, delivery } = await readyDigest(2);
    expect(await delivery.tick(due)).toMatchObject({ sent: 2 });
    expect(port.sent).toHaveLength(2);
    await delivery.tick(new Date(due.getTime() + 60_000));
    expect(port.sent).toHaveLength(2);
    expect(await db.notificationInbox.count({ where: { recipientAccountId: actor.accountId, kind: 'LEARNING' } })).toBe(1);
    expect(await db.notificationDelivery.count({ where: { channel: 'PUSH', status: 'SENT' } })).toBeGreaterThanOrEqual(2);
  });

  it('cancels delivery after logout and sends nothing to the old Account', async () => {
    const { actor, due, port, delivery } = await readyDigest();
    await db.authSession.update({ where: { id: actor.sessionId }, data: { revokedAt: due } });
    expect(await delivery.tick(due)).toMatchObject({ sent: 0, cancelled: 1 });
    expect(port.sent).toHaveLength(0);
    expect(await bindings.eligibleBindings(actor.accountId, due)).toHaveLength(0);
  });

  it('cancels a pending delivery after Environment context invalidation', async () => {
    const { actor, due, port, delivery } = await readyDigest();
    await db.activeEnvironment.update({ where: { accountId: actor.accountId }, data: { contextVersion: 2n } });
    expect(await delivery.tick(due)).toMatchObject({ sent: 0, cancelled: 1 });
    expect(port.sent).toHaveLength(0);
  });

  it('fails closed if a Community row is erroneously queued for Push', async () => {
    const { actor, due, port, delivery } = await readyDigest();
    await db.notificationInbox.updateMany({ where: { recipientAccountId: actor.accountId, kind: 'LEARNING' }, data: { kind: 'COMMUNITY' } });
    expect(await delivery.tick(due)).toMatchObject({ sent: 0, cancelled: 1 });
    expect(port.sent).toHaveLength(0);
  });

  it('suppresses optional Push after preference opt-out', async () => {
    const first = await readyDigest();
    await first.notifications.updatePreferences(first.actor, 1, { learningEnabled: false });
    expect(await first.delivery.tick(first.due)).toMatchObject({ sent: 0 });
    expect(first.port.sent).toHaveLength(0);
  });

  it('cancels optional Push in quiet hours when no eligible time remains in the day', async () => {
    const { due, port, delivery } = await readyDigest();
    expect(await delivery.tick(new Date(due.getTime() + 3 * 60 * 60 * 1000))).toMatchObject({ sent: 0, cancelled: 1 });
    expect(port.sent).toHaveLength(0);
  });

  it('retries a known transient failure once and sends at most once after recovery', async () => {
    const { due, port, delivery } = await readyDigest();
    const send = jest.spyOn(port, 'send').mockRejectedValueOnce(new PushDeliveryError('TRANSIENT'));
    expect(await delivery.tick(due)).toMatchObject({ retried: 1, sent: 0 });
    send.mockRestore();
    expect(await delivery.tick(new Date(due.getTime() + 60_000))).toMatchObject({ sent: 1 });
    expect(port.sent).toHaveLength(1);
    expect(await db.notificationDelivery.findFirstOrThrow({ where: { channel: 'PUSH' } })).toMatchObject({ status: 'SENT', attemptCount: 2 });
  });

  it('two fixture workers do not send the same device delivery twice', async () => {
    const { due, port, delivery, access, environments, calendar, progress } = await readyDigest();
    const second = new NotificationPushDeliveryWorker(db, access, environments, calendar, progress, bindings, port);
    await Promise.all([delivery.tick(due), second.tick(due)]);
    expect(port.sent).toHaveLength(1);
    expect(await db.notificationDelivery.count({ where: { channel: 'PUSH', status: 'SENT' } })).toBe(1);
  });

  it('classifies an unknown fixture outcome and never retries it automatically', async () => {
    const { due, port, delivery } = await readyDigest();
    const send = jest.spyOn(port, 'send').mockRejectedValueOnce(new PushDeliveryError('OUTCOME_UNKNOWN'));
    expect(await delivery.tick(due)).toMatchObject({ unknown: 1, sent: 0 });
    send.mockRestore();
    expect(await db.notificationDelivery.findFirstOrThrow({ where: { channel: 'PUSH' } })).toMatchObject({ status: 'UNKNOWN', attemptCount: 1 });
    expect(await delivery.tick(new Date(due.getTime() + 60_000))).toMatchObject({ sent: 0 });
    expect(port.sent).toHaveLength(0);
  });

  it('rechecks a rotated token before retrying a known transient failure', async () => {
    const { actor, due, port, delivery } = await readyDigest();
    const send = jest.spyOn(port, 'send').mockRejectedValueOnce(new PushDeliveryError('TRANSIENT'));
    expect(await delivery.tick(due)).toMatchObject({ retried: 1, sent: 0 });
    send.mockRestore();
    const binding = await db.devicePushBinding.findFirstOrThrow({ where: { accountId: actor.accountId } });
    await bindings.bind(actor, binding.deviceKey, `fixture-${randomUUID()}-${randomUUID()}`, true, binding.tokenVersion);
    expect(await delivery.tick(new Date(due.getTime() + 60_000))).toMatchObject({ sent: 0, cancelled: 1 });
    expect(port.sent).toHaveLength(0);
  });

  it('invalidates a binding after a known token-invalid response', async () => {
    const { actor, due, port, delivery } = await readyDigest();
    const send = jest.spyOn(port, 'send').mockRejectedValueOnce(new PushDeliveryError('TOKEN_INVALID'));
    expect(await delivery.tick(due)).toMatchObject({ sent: 0 });
    send.mockRestore();
    expect(await bindings.eligibleBindings(actor.accountId, due)).toHaveLength(0);
    expect(await db.notificationDelivery.findFirstOrThrow({ where: { channel: 'PUSH' } })).toMatchObject({ status: 'FAILED', lastErrorCode: 'TOKEN_INVALID' });
  });
});
