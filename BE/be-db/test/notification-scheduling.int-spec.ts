import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { LearningCalendarService } from '../src/modules/progress/learning-calendar.service';
import { ProgressOverviewService } from '../src/modules/progress/progress-overview.service';
import { NotificationService } from '../src/modules/notifications/notification.service';
import { NotificationDigestScheduler } from '../src/modules/notifications/notification-digest.scheduler';
import { NotificationDigestWorker } from '../src/modules/notifications/notification-digest.worker';

describe('C6.2 Learning digest scheduling with PostgreSQL', () => {
  let db: PrismaService; let scheduler: NotificationDigestScheduler; let worker: NotificationDigestWorker;
  let access: AccountAccessService; let environments: EnvironmentService; let calendar: LearningCalendarService;
  let progress: ProgressOverviewService; let notifications: NotificationService;
  const accounts: string[] = [];
  async function learner(zone = 'Asia/Ho_Chi_Minh') {
    const accountId = randomUUID(); accounts.push(accountId);
    const issued = new Date('2026-12-19T10:00:00.000Z');
    await db.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: issued, status: 'ACTIVE' } });
    const session = await db.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'),
      issuedAt: issued, lastUserActivityAt: issued, absoluteExpiresAt: new Date('2026-12-26T10:00:00.000Z'), idleSeconds: 86400, rememberMe: false } });
    const env = await db.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await db.activeEnvironment.create({ data: { accountId, environmentId: env.id, contextVersion: 1n, selectedAt: issued } });
    await db.learningCalendar.create({ data: { accountId, currentZone: zone } });
    await db.environmentGoal.create({ data: { environmentId: env.id, currentGoal: 5 } });
    await db.notificationPreference.create({ data: { accountId, learningEnabled: true } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: env.id, sessionId: session.id };
  }
  beforeAll(async () => {
    db = new PrismaService(loadAppConfig(process.env)); await db.$connect();
    access = new AccountAccessService(); environments = new EnvironmentService(db, access);
    calendar = new LearningCalendarService(db, access, () => new Date('2026-12-19T11:00:00.000Z'));
    progress = new ProgressOverviewService(db, environments, calendar, access);
    notifications = new NotificationService(db, access);
    scheduler = new NotificationDigestScheduler(db, access, environments, calendar);
    worker = new NotificationDigestWorker(db, access, environments, calendar, progress, notifications);
  });
  afterAll(async () => {
    const inbox = await db.notificationInbox.findMany({ where: { recipientAccountId: { in: accounts } }, select: { id: true } });
    await db.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: inbox.map((row) => row.id) } } });
    for (const accountId of accounts) await db.durableJob.deleteMany({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${accountId}:` } } });
    await db.notificationInbox.deleteMany({ where: { recipientAccountId: { in: accounts } } });
    await db.notificationPreference.deleteMany({ where: { accountId: { in: accounts } } });
    await db.vocabularyProgress.deleteMany({ where: { vocabularyItem: { accountId: { in: accounts } } } });
    await db.vocabularyItem.deleteMany({ where: { accountId: { in: accounts } } });
    await db.environmentDay.deleteMany({ where: { accountId: { in: accounts } } });
    await db.environmentGoal.deleteMany({ where: { environment: { accountId: { in: accounts } } } });
    await db.activeEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await db.learningDay.deleteMany({ where: { accountId: { in: accounts } } });
    await db.learningCalendar.deleteMany({ where: { accountId: { in: accounts } } });
    await db.learningEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await db.authSession.deleteMany({ where: { accountId: { in: accounts } } });
    await db.account.deleteMany({ where: { id: { in: accounts } } });
    await db.$disconnect();
  }, 60000);

  it('schedules one 19:00 local digest and two workers materialize one inbox item', async () => {
    const owner = await learner(); const before = new Date('2026-12-19T11:00:00.000Z'); const due = new Date('2026-12-19T12:00:00.000Z');
    expect(await scheduler.scheduleDue(before)).toMatchObject({ scheduled: 1 });
    expect(await scheduler.scheduleDue(before)).toMatchObject({ scheduled: 0 });
    const job = await db.durableJob.findFirstOrThrow({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } });
    expect(job).toMatchObject({ jobKind: 'LEARNING_DIGEST', status: 'PENDING', dueAt: due });
    const secondWorker = new NotificationDigestWorker(db, access, environments, calendar, progress, notifications);
    await Promise.all([worker.tick(due), secondWorker.tick(due)]);
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId, kind: 'LEARNING' } })).toBe(1);
    expect(await db.durableJob.findUniqueOrThrow({ where: { id: job.id } })).toMatchObject({ status: 'DONE', attemptCount: 1 });
    expect(await db.durableJob.count({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: (await db.notificationInbox.findFirstOrThrow({ where: { recipientAccountId: owner.actor.accountId } })).id } })).toBe(1);
  });

  it('uses the account zone and rejects late scheduling without catch-up', async () => {
    const owner = await learner('UTC');
    expect((await scheduler.scheduleDue(new Date('2026-12-19T18:00:00.000Z'))).scheduled).toBeGreaterThanOrEqual(1);
    const job = await db.durableJob.findFirstOrThrow({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } });
    expect(job.dueAt.toISOString()).toBe('2026-12-19T19:00:00.000Z');
    const late = await learner('UTC');
    await scheduler.scheduleDue(new Date('2026-12-19T19:01:00.000Z'));
    expect(await db.durableJob.count({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${late.actor.accountId}:` } } })).toBe(0);
  });

  it('cancels after the goal is completed and no independent reason remains', async () => {
    const owner = await learner(); const before = new Date('2026-12-19T11:00:00.000Z'); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(before);
    const day = await db.learningDay.findFirstOrThrow({ where: { accountId: owner.actor.accountId } });
    await db.environmentDay.create({ data: { accountId: owner.actor.accountId, environmentId: owner.environmentId,
      learningDayId: day.id, goalTarget: 5, distinctPracticedCount: 5, goalCompletedAt: new Date('2026-12-19T11:30:00.000Z') } });
    expect(await worker.tick(due)).toMatchObject({ cancelled: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
  });

  it('retains the independent due-review reason after Goal completion', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    const day = await db.learningDay.findFirstOrThrow({ where: { accountId: owner.actor.accountId } });
    await db.environmentDay.create({ data: { accountId: owner.actor.accountId, environmentId: owner.environmentId,
      learningDayId: day.id, goalTarget: 5, distinctPracticedCount: 5, goalCompletedAt: new Date('2026-12-19T11:30:00.000Z') } });
    const item = await db.vocabularyItem.create({ data: { accountId: owner.actor.accountId, environmentId: owner.environmentId,
      term: 'sample', termKey: `sample-${owner.actor.accountId}`, meaningVi: 'mẫu',
      exampleTarget: 'A sample.', exampleVi: 'Một mẫu.' } });
    await db.vocabularyProgress.create({ data: { vocabularyItemId: item.id, environmentId: owner.environmentId,
      materialVersion: 1, status: 'NEEDS_REVIEW', nextDueOrdinal: day.ordinal } });
    expect(await worker.tick(due)).toMatchObject({ completed: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId, kind: 'LEARNING' } })).toBe(1);
  });

  it('cancels a pending digest on opt-out; security preference remains independent', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    await notifications.updatePreferences({ accountId: owner.actor.accountId }, 1, { learningEnabled: false });
    expect(await worker.tick(due)).toMatchObject({ claimed: 0 });
    expect(await db.durableJob.findFirstOrThrow({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } })).toMatchObject({ status: 'CANCELLED' });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
    await db.$transaction((tx) => notifications.recordSecurityIntentInTransaction(tx, owner.actor.accountId, 'PASSWORD_CHANGED', randomUUID()));
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId, kind: 'SECURITY_ACCOUNT' } })).toBe(1);
  });

  it('re-arms the same unsent day after opt-out and opt-in before 19:00', async () => {
    const owner = await learner(); const before = new Date('2026-12-19T11:00:00.000Z');
    await scheduler.scheduleDue(before);
    await notifications.updatePreferences({ accountId: owner.actor.accountId }, 1, { learningEnabled: false });
    await notifications.updatePreferences({ accountId: owner.actor.accountId }, 2, { learningEnabled: true });
    expect((await scheduler.scheduleDue(new Date('2026-12-19T11:30:00.000Z'))).scheduled).toBeGreaterThanOrEqual(1);
    const jobs = await db.durableJob.findMany({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } });
    expect(jobs).toHaveLength(1);
    expect(jobs[0]).toMatchObject({ status: 'PENDING', attemptCount: 0 });
    await worker.tick(new Date('2026-12-19T12:00:00.000Z'));
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId, kind: 'LEARNING' } })).toBe(1);
  });

  it('reclaims a stale lease after restart without duplicating the inbox', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    const job = await db.durableJob.findFirstOrThrow({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } });
    await db.durableJob.update({ where: { id: job.id }, data: { status: 'RUNNING', leaseOwner: randomUUID(), leaseUntil: new Date(due.getTime() - 1), attemptCount: 1 } });
    const restarted = new NotificationDigestWorker(db, access, environments, calendar, progress, notifications);
    expect(await restarted.tick(due)).toMatchObject({ completed: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(1);
    expect((await db.durableJob.findUniqueOrThrow({ where: { id: job.id } })).attemptCount).toBe(2);
  });

  it('retries a transient failure at most once for this test and materializes one item', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    const spy = jest.spyOn(notifications, 'recordLearningDigestInTransaction').mockRejectedValueOnce(new Error('local transient'));
    expect(await worker.tick(due)).toMatchObject({ retried: 1 });
    spy.mockRestore();
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
    expect(await worker.tick(new Date(due.getTime() + 120_000))).toMatchObject({ completed: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(1);
  });

  it('cancels an invalid session before processing', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    await db.authSession.update({ where: { id: owner.sessionId }, data: { revokedAt: new Date('2026-12-19T11:30:00.000Z') } });
    expect(await worker.tick(due)).toMatchObject({ cancelled: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
  });

  it('does not accept the old active Environment context', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    await db.activeEnvironment.update({ where: { accountId: owner.actor.accountId }, data: { contextVersion: 2n } });
    expect(await worker.tick(due)).toMatchObject({ cancelled: 1 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
  });

  it('serializes concurrent scheduling by recipient account', async () => {
    const owner = await learner(); const before = new Date('2026-12-19T11:00:00.000Z');
    await Promise.all([scheduler.scheduleDue(before), scheduler.scheduleDue(before)]);
    expect(await db.durableJob.count({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } })).toBe(1);
    await worker.tick(new Date('2026-12-19T12:00:00.000Z'));
  });

  it('stops after three failed attempts, leaving no inbox or delivery intent', async () => {
    const owner = await learner(); const due = new Date('2026-12-19T12:00:00.000Z');
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    const spy = jest.spyOn(notifications, 'recordLearningDigestInTransaction').mockRejectedValue(new Error('local persistent failure'));
    expect(await worker.tick(due)).toMatchObject({ retried: 1 });
    expect(await worker.tick(new Date(due.getTime() + 120_000))).toMatchObject({ retried: 1 });
    expect(await worker.tick(new Date(due.getTime() + 360_000))).toMatchObject({ retried: 0, claimed: 1 });
    spy.mockRestore();
    const job = await db.durableJob.findFirstOrThrow({ where: { dedupeKey: { startsWith: `LEARNING_DIGEST:${owner.actor.accountId}:` } } });
    expect(job).toMatchObject({ status: 'FAILED', attemptCount: 3 });
    expect(await db.notificationInbox.count({ where: { recipientAccountId: owner.actor.accountId } })).toBe(0);
    expect(await worker.tick(new Date(due.getTime() + 600_000))).toMatchObject({ claimed: 0 });
  });

  it('keeps a valid late in-app digest but prepares no Push inside quiet hours', async () => {
    const owner = await learner();
    await scheduler.scheduleDue(new Date('2026-12-19T11:00:00.000Z'));
    expect(await worker.tick(new Date('2026-12-19T15:00:00.000Z'))).toMatchObject({ completed: 1 });
    const inbox = await db.notificationInbox.findFirstOrThrow({ where: { recipientAccountId: owner.actor.accountId } });
    expect(inbox.kind).toBe('LEARNING');
    expect(await db.durableJob.count({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: inbox.id } })).toBe(0);
  });
});
