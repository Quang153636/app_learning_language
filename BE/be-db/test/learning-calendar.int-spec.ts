import { randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { GoalService } from '../src/modules/progress/goal.service';
import { CreateEnvironmentFlow } from '../src/flows/environment-lifecycle/create-environment.flow';
import { LearningCalendarService } from '../src/modules/progress/learning-calendar.service';

describe('C3 account learning calendar and next-day Goal with real PostgreSQL', () => {
  let prisma: PrismaService;
  let flow: CreateEnvironmentFlow;
  let calendar: LearningCalendarService;
  let now = new Date('2026-12-14T16:00:00Z');
  const accounts: string[] = [];

  async function owner() {
    const accountId = randomUUID();
    accounts.push(accountId);
    await prisma.account.create({
      data: {
        id: accountId,
        contactEmail: `${accountId}@example.test`,
        contactEmailVerifiedAt: new Date('2026-12-14T00:00:00Z'),
        status: 'ACTIVE',
      },
    });
    const actor = { accountId } as AuthorizedAccountActor;
    const environment = await flow.create(actor, {
      language: 'EN',
      goal: 10,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      requestKey: randomUUID(),
    });
    return { actor, environment };
  }

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
    const access = new AccountAccessService();
    flow = new CreateEnvironmentFlow(
      prisma,
      access,
      new EnvironmentService(prisma, access),
      new GoalService(),
    );
    calendar = new LearningCalendarService(prisma, access, () => now);
  });

  afterAll(async () => {
    for (const accountId of accounts) {
      await prisma.learningDay.deleteMany({ where: { accountId } });
      await prisma.operationReceipt.deleteMany({
        where: { scopeId: accountId },
      });
      await prisma.environmentGoal.deleteMany({
        where: { environment: { accountId } },
      });
      await prisma.activeEnvironment.deleteMany({ where: { accountId } });
      await prisma.learningCalendar.deleteMany({ where: { accountId } });
      await prisma.learningEnvironment.deleteMany({ where: { accountId } });
      await prisma.account.deleteMany({ where: { id: accountId } });
    }
    await prisma.$disconnect();
  });

  it('opens the exact account day once and applies a pending Goal only on the next logical day', async () => {
    const { actor, environment } = await owner();
    const today = await calendar.currentDay(actor);
    expect(today).toMatchObject({
      ordinal: 1n,
      zone: 'Asia/Ho_Chi_Minh',
      transition: false,
    });
    expect(today.startsAt.toISOString()).toBe('2026-12-13T17:00:00.000Z');
    expect((await calendar.currentDay(actor)).id).toBe(today.id);
    const changed = await calendar.changeGoal(actor, environment.id, 5, 1);
    expect(changed).toMatchObject({
      currentGoal: 10,
      pendingGoal: 5,
      pendingFromOrdinal: 2n,
    });
    await expect(
      calendar.changeGoal(actor, environment.id, 20, 1),
    ).rejects.toThrow('GOAL_CONFLICT');
    now = new Date('2026-12-14T17:00:00Z');
    const tomorrow = await calendar.currentDay(actor);
    expect(tomorrow.ordinal).toBe(2n);
    expect(
      await prisma.environmentGoal.findUnique({
        where: { environmentId: environment.id },
      }),
    ).toMatchObject({ currentGoal: 5, pendingGoal: null });
  });

  it('keeps an eastward timezone transition as one day and rejects another pending change', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor } = await owner();
    await calendar.currentDay(actor);
    await calendar.changeTimezone(actor, 'Asia/Tokyo', 1);
    await expect(
      calendar.changeTimezone(actor, 'Asia/Dubai', 2),
    ).rejects.toThrow('TIMEZONE_TRANSITION_PENDING');
    now = new Date('2026-12-15T00:00:00Z');
    const transition = await calendar.currentDay(actor);
    expect(transition).toMatchObject({
      ordinal: 2n,
      transition: true,
      zone: 'Asia/Tokyo',
    });
    expect(transition.endsAt.toISOString()).toBe('2026-12-16T15:00:00.000Z');
    now = new Date('2026-12-16T15:00:00Z');
    const next = await calendar.currentDay(actor);
    expect(next).toMatchObject({
      ordinal: 3n,
      transition: false,
      zone: 'Asia/Tokyo',
    });
  });

  it('rejects a stale Goal version at the boundary after pending Goal activation', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor, environment } = await owner();
    await calendar.changeGoal(actor, environment.id, 5, 1);
    now = new Date('2026-12-14T17:00:00Z');
    await expect(
      calendar.changeGoal(actor, environment.id, 10, 2),
    ).rejects.toThrow('GOAL_CONFLICT');
    await calendar.currentDay(actor);
    expect(
      await prisma.environmentGoal.findUnique({
        where: { environmentId: environment.id },
      }),
    ).toMatchObject({ currentGoal: 5, pendingGoal: null, version: 3 });
  });

  it('serializes concurrent Goal edits and supports canceling a pending change', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor, environment } = await owner();
    const changes = await Promise.allSettled([
      calendar.changeGoal(actor, environment.id, 5, 1),
      calendar.changeGoal(actor, environment.id, 20, 1),
    ]);
    expect(
      changes.filter((change) => change.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      changes.filter((change) => change.status === 'rejected'),
    ).toHaveLength(1);
    const accepted = changes.find((change) => change.status === 'fulfilled');
    if (!accepted || accepted.status !== 'fulfilled')
      throw new Error('NO_GOAL_ACCEPTED');
    const canceled = await calendar.changeGoal(
      actor,
      environment.id,
      10,
      accepted.value.version,
    );
    expect(canceled).toMatchObject({
      currentGoal: 10,
      pendingGoal: null,
      pendingFromOrdinal: null,
    });
  });

  it('rejects changing a foreign Environment Goal even with a valid active Account', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const first = await owner();
    const second = await owner();
    await expect(
      calendar.changeGoal(first.actor, second.environment.id, 5, 1),
    ).rejects.toThrow('ENVIRONMENT_UNAVAILABLE');
  });

  it('uses one westward transition day and activates a pending Goal at its start', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor, environment } = await owner();
    await calendar.changeTimezone(actor, 'Asia/Dubai', 1);
    await calendar.changeGoal(actor, environment.id, 5, 1);
    now = new Date('2026-12-15T00:00:00Z');
    const transition = await calendar.currentDay(actor);
    expect(transition).toMatchObject({
      ordinal: 2n,
      zone: 'Asia/Dubai',
      transition: true,
    });
    expect(transition.endsAt.toISOString()).toBe('2026-12-15T20:00:00.000Z');
    expect(
      await prisma.environmentGoal.findUnique({
        where: { environmentId: environment.id },
      }),
    ).toMatchObject({ currentGoal: 5, pendingGoal: null });
    now = new Date('2026-12-15T20:00:00Z');
    expect(await calendar.currentDay(actor)).toMatchObject({
      ordinal: 3n,
      zone: 'Asia/Dubai',
      transition: false,
    });
  });

  it('reads calendar twice without opening a learning day or changing its version', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor } = await owner();
    const first = await calendar.readCalendar(actor);
    const second = await calendar.readCalendar(actor);
    expect(first).toMatchObject({
      currentZone: 'Asia/Ho_Chi_Minh',
      pendingZone: null,
      transitionStartedAt: null,
      transitionEndsAt: null,
      version: 1,
      currentDay: null,
    });
    expect(second).toEqual(first);
    expect(
      await prisma.learningDay.count({ where: { accountId: actor.accountId } }),
    ).toBe(0);
    expect(
      (
        await prisma.learningCalendar.findUniqueOrThrow({
          where: { accountId: actor.accountId },
        })
      ).version,
    ).toBe(1);
  });

  it('returns the versioned calendar and transition projection from a timezone change', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor } = await owner();
    const changed = await calendar.changeTimezone(actor, 'Asia/Tokyo', 1);
    expect(changed).toMatchObject({
      currentZone: 'Asia/Ho_Chi_Minh',
      pendingZone: 'Asia/Tokyo',
      transitionStartedAt: new Date('2026-12-14T17:00:00Z'),
      transitionEndsAt: new Date('2026-12-16T15:00:00Z'),
      version: 2,
      currentDay: { ordinal: 1n, zone: 'Asia/Ho_Chi_Minh', transition: false },
    });
    expect(await calendar.readCalendar(actor)).toEqual(changed);
    await expect(
      calendar.changeTimezone(actor, 'Asia/Dubai', 1),
    ).rejects.toThrow('CALENDAR_CONFLICT');
    await expect(
      calendar.changeTimezone(actor, 'Asia/Dubai', 2),
    ).rejects.toThrow('TIMEZONE_TRANSITION_PENDING');
  });

  it('accepts only one of two concurrent timezone changes for the same calendar version', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const { actor } = await owner();
    const outcomes = await Promise.allSettled([
      calendar.changeTimezone(actor, 'Asia/Tokyo', 1),
      calendar.changeTimezone(actor, 'Asia/Dubai', 1),
    ]);
    expect(
      outcomes.filter((outcome) => outcome.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      outcomes.filter((outcome) => outcome.status === 'rejected'),
    ).toHaveLength(1);
    const state = await calendar.readCalendar(actor);
    expect(state.version).toBe(2);
    expect(['Asia/Tokyo', 'Asia/Dubai']).toContain(state.pendingZone);
    expect(
      await prisma.learningDay.count({ where: { accountId: actor.accountId } }),
    ).toBe(1);
  });

  it('keeps a newly registered Account without an Environment free of calendar side effects', async () => {
    now = new Date('2026-12-14T16:00:00Z');
    const accountId = randomUUID();
    accounts.push(accountId);
    await prisma.account.create({
      data: {
        id: accountId,
        contactEmail: `${accountId}@example.test`,
        contactEmailVerifiedAt: now,
        status: 'ACTIVE',
      },
    });
    const actor = { accountId } as AuthorizedAccountActor;
    await expect(calendar.readCalendar(actor)).rejects.toThrow(
      'CALENDAR_NOT_INITIALIZED',
    );
    await expect(
      calendar.changeTimezone(actor, 'Asia/Tokyo', 1),
    ).rejects.toThrow('CALENDAR_NOT_INITIALIZED');
    expect(await prisma.learningCalendar.count({ where: { accountId } })).toBe(
      0,
    );
    expect(await prisma.learningDay.count({ where: { accountId } })).toBe(0);
  });
});
