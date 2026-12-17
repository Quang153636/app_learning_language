import { randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { GoalService } from '../src/modules/progress/goal.service';
import { CreateEnvironmentFlow } from '../src/flows/environment-lifecycle/create-environment.flow';

describe('C1 Environment application interfaces with real PostgreSQL', () => {
  let prisma: PrismaService;
  let environments: EnvironmentService;
  let flow: CreateEnvironmentFlow;
  const accounts: string[] = [];

  async function actor(status = 'ACTIVE'): Promise<AuthorizedAccountActor> {
    const accountId = randomUUID();
    accounts.push(accountId);
    await prisma.account.create({
      data: {
        id: accountId,
        contactEmail: `${accountId}@example.test`,
        contactEmailVerifiedAt: new Date('2026-12-15T00:00:00Z'),
        status,
      },
    });
    return { accountId } as AuthorizedAccountActor;
  }

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
    const access = new AccountAccessService();
    environments = new EnvironmentService(prisma, access);
    const goals = new GoalService();
    flow = new CreateEnvironmentFlow(prisma, access, environments, goals);
  });

  afterAll(async () => {
    for (const accountId of accounts) {
      await prisma.authSession.deleteMany({ where: { accountId } });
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

  it('creates the first owned environment with its goal and active choice in one acceptance', async () => {
    const owner = await actor();
    const created = await flow.create(owner, {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      requestKey: randomUUID(),
    });
    expect(created).toMatchObject({
      language: 'EN',
      currentGoal: 5,
      active: true,
    });
    const [environment, goal, active, calendar] = await Promise.all([
      prisma.learningEnvironment.findUnique({ where: { id: created.id } }),
      prisma.environmentGoal.findUnique({
        where: { environmentId: created.id },
      }),
      prisma.activeEnvironment.findUnique({
        where: { accountId: owner.accountId },
      }),
      prisma.learningCalendar.findUnique({
        where: { accountId: owner.accountId },
      }),
    ]);
    expect(environment?.accountId).toBe(owner.accountId);
    expect(goal?.currentGoal).toBe(5);
    expect(active).toMatchObject({
      environmentId: created.id,
      contextVersion: 1n,
    });
    expect(calendar?.currentZone).toBe('Asia/Ho_Chi_Minh');
  });

  it('rechecks the original session in the write transaction after revocation', async () => {
    const owner = await actor();
    const issuedAt = new Date();
    const session = await prisma.authSession.create({
      data: {
        accountId: owner.accountId,
        secretDigest: randomUUID().replaceAll('-', '').padEnd(64, '0'),
        issuedAt,
        lastUserActivityAt: issuedAt,
        absoluteExpiresAt: new Date(issuedAt.getTime() + 7 * 86_400_000),
        idleSeconds: 86_400,
        rememberMe: false,
      },
    });
    const runtimeActor = {
      accountId: owner.accountId,
      sessionId: session.id,
    } as AuthorizedAccountActor;
    await prisma.authSession.update({
      where: { id: session.id },
      data: { revokedAt: new Date() },
    });
    await expect(
      flow.create(runtimeActor, {
        language: 'EN',
        goal: 5,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
        requestKey: randomUUID(),
      }),
    ).rejects.toMatchObject({ code: 'SESSION_INVALID' });
    expect(
      await prisma.learningEnvironment.count({
        where: { accountId: owner.accountId },
      }),
    ).toBe(0);
  });

  it("adds another language without switching and lists only the account owner's environments", async () => {
    const owner = await actor();
    const other = await actor();
    const first = await flow.create(owner, {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      requestKey: randomUUID(),
    });
    const added = await flow.create(owner, {
      language: 'ZH',
      goal: 20,
      requestKey: randomUUID(),
    });
    expect(added).toMatchObject({
      language: 'ZH',
      currentGoal: 20,
      active: false,
    });
    expect(await environments.listOwned(owner)).toEqual([
      expect.objectContaining({ id: first.id, active: true }),
      expect.objectContaining({ id: added.id, active: false }),
    ]);
    expect(await environments.listOwned(other)).toEqual([]);
  });

  it('switches by exact owner and generation, rejecting stale or foreign context', async () => {
    const owner = await actor();
    const other = await actor();
    const first = await flow.create(owner, {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      requestKey: randomUUID(),
    });
    const second = await flow.create(owner, {
      language: 'ZH',
      goal: 10,
      requestKey: randomUUID(),
    });
    const foreign = await flow.create(other, {
      language: 'JA',
      goal: 20,
      confirmedLearningZone: 'Asia/Tokyo',
      requestKey: randomUUID(),
    });
    await expect(
      environments.switchActive(owner, foreign.id, 1n),
    ).rejects.toMatchObject({ code: 'ENVIRONMENT_UNAVAILABLE' });
    expect(await environments.switchActive(owner, second.id, 1n)).toEqual({
      environmentId: second.id,
      contextVersion: 2n,
    });
    expect(await environments.switchActive(owner, second.id, 2n)).toEqual({
      environmentId: second.id,
      contextVersion: 2n,
    });
    await expect(
      environments.switchActive(owner, first.id, 1n),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(
      environments.assertActiveContext(owner, first.id, 1n),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(
      environments.assertActiveContext(owner, second.id, 2n),
    ).resolves.toBeUndefined();
  });

  it('rejects invalid input and a suspended account without creating learning data', async () => {
    const owner = await actor();
    const suspended = await actor('SUSPENDED');
    const attempt = (input: object) =>
      flow.create(owner, {
        language: 'EN',
        goal: 5,
        requestKey: randomUUID(),
        ...input,
      });
    await expect(attempt({})).rejects.toMatchObject({
      code: 'ZONE_CONFIRMATION_REQUIRED',
    });
    await expect(
      attempt({ goal: 0, confirmedLearningZone: 'UTC' }),
    ).rejects.toMatchObject({ code: 'GOAL_INVALID' });
    await expect(
      attempt({ language: 'FR', confirmedLearningZone: 'UTC' }),
    ).rejects.toMatchObject({ code: 'LANGUAGE_UNSUPPORTED' });
    await expect(
      attempt({ confirmedLearningZone: 'Bad/Zone' }),
    ).rejects.toMatchObject({ code: 'ZONE_INVALID' });
    await expect(
      flow.create(suspended, {
        language: 'EN',
        goal: 5,
        confirmedLearningZone: 'UTC',
        requestKey: randomUUID(),
      }),
    ).rejects.toMatchObject({ code: 'ACCOUNT_UNAVAILABLE' });
    expect(
      await prisma.learningEnvironment.count({
        where: { accountId: { in: [owner.accountId, suspended.accountId] } },
      }),
    ).toBe(0);
  });

  it('replays a lost response, rejects changed input, and prevents parallel duplicate languages', async () => {
    const owner = await actor();
    const requestKey = randomUUID();
    const input = {
      language: 'EN' as const,
      goal: 5 as const,
      confirmedLearningZone: 'UTC',
      requestKey,
    };
    const first = await flow.create(owner, input);
    expect(await flow.create(owner, input)).toEqual(first);
    await expect(
      flow.create(owner, { ...input, goal: 10 }),
    ).rejects.toMatchObject({ code: 'IDEMPOTENCY_KEY_REUSE' });
    const simultaneous = await Promise.allSettled([
      flow.create(owner, {
        language: 'ZH',
        goal: 10,
        requestKey: randomUUID(),
      }),
      flow.create(owner, {
        language: 'ZH',
        goal: 20,
        requestKey: randomUUID(),
      }),
    ]);
    expect(
      simultaneous.filter((result) => result.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      simultaneous.filter((result) => result.status === 'rejected'),
    ).toHaveLength(1);
    expect(
      await prisma.learningEnvironment.count({
        where: { accountId: owner.accountId, inaccessibleAt: null },
      }),
    ).toBe(2);
    expect(
      await prisma.activeEnvironment.findUnique({
        where: { accountId: owner.accountId },
      }),
    ).toMatchObject({ environmentId: first.id, contextVersion: 1n });
  });

  it('rolls back environment, calendar, active selection, and receipt when goal creation fails', async () => {
    const owner = await actor();
    const access = new AccountAccessService();
    const failingGoals = new GoalService();
    failingGoals.setInitialGoal = async () => {
      throw new Error('injected goal failure');
    };
    const failingFlow = new CreateEnvironmentFlow(
      prisma,
      access,
      environments,
      failingGoals,
    );
    const requestKey = randomUUID();
    await expect(
      failingFlow.create(owner, {
        language: 'EN',
        goal: 5,
        confirmedLearningZone: 'UTC',
        requestKey,
      }),
    ).rejects.toThrow('injected goal failure');
    expect(
      await prisma.learningEnvironment.count({
        where: { accountId: owner.accountId },
      }),
    ).toBe(0);
    expect(
      await prisma.learningCalendar.count({
        where: { accountId: owner.accountId },
      }),
    ).toBe(0);
    expect(
      await prisma.activeEnvironment.count({
        where: { accountId: owner.accountId },
      }),
    ).toBe(0);
    expect(
      await prisma.operationReceipt.count({
        where: { scopeId: owner.accountId },
      }),
    ).toBe(0);
  });

  it('enforces partial uniqueness, goal checks, and composite ownership in PostgreSQL', async () => {
    const owner = await actor();
    const other = await actor();
    const first = await flow.create(owner, {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'UTC',
      requestKey: randomUUID(),
    });
    const foreign = await flow.create(other, {
      language: 'ZH',
      goal: 10,
      confirmedLearningZone: 'UTC',
      requestKey: randomUUID(),
    });
    await expect(
      prisma.learningEnvironment.create({
        data: { accountId: owner.accountId, languageCode: 'EN' },
      }),
    ).rejects.toThrow();
    await expect(
      prisma.environmentGoal.update({
        where: { environmentId: first.id },
        data: { currentGoal: 7 },
      }),
    ).rejects.toThrow();
    await expect(
      prisma.activeEnvironment.update({
        where: { accountId: owner.accountId },
        data: { environmentId: foreign.id },
      }),
    ).rejects.toThrow();
    expect(
      await prisma.activeEnvironment.findUnique({
        where: { accountId: owner.accountId },
      }),
    ).toMatchObject({ environmentId: first.id });
  });

  it('does not revive an old learning context after switching away and back', async () => {
    const owner = await actor();
    const first = await flow.create(owner, {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'UTC',
      requestKey: randomUUID(),
    });
    const second = await flow.create(owner, {
      language: 'KO',
      goal: 10,
      requestKey: randomUUID(),
    });
    const results = await Promise.allSettled([
      environments.switchActive(owner, second.id, 1n),
      environments.switchActive(owner, second.id, 1n),
    ]);
    expect(
      results.filter((result) => result.status === 'fulfilled'),
    ).toHaveLength(1);
    const back = await environments.switchActive(owner, first.id, 2n);
    expect(back.contextVersion).toBe(3n);
    await expect(
      environments.assertActiveContext(owner, first.id, 1n),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(
      environments.assertActiveContext(owner, first.id, 3n),
    ).resolves.toBeUndefined();
  });
});
