import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { ProfileService } from '../src/modules/profile/profile.service';

describe('C5.1 Profile with PostgreSQL', () => {
  let prisma: PrismaService;
  let profile: ProfileService;
  const accountIds: string[] = [];
  async function owner() {
    const accountId = randomUUID(); accountIds.push(accountId);
    const now = new Date();
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, displayName: 'Original Name', status: 'ACTIVE' } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor };
  }
  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env)); await prisma.$connect();
    profile = new ProfileService(prisma, new AccountAccessService(), { listOwned: async () => [] } as never,
      { accountXpByEnvironment: async () => new Map() } as never,
      { countSavedItemsByEnvironment: async () => new Map() } as never);
  });
  afterAll(async () => {
    for (const accountId of accountIds) {
      await prisma.profileNameRevision.deleteMany({ where: { accountId } });
      await prisma.profile.deleteMany({ where: { accountId } });
      await prisma.authSession.deleteMany({ where: { accountId } });
      await prisma.account.deleteMany({ where: { id: accountId } });
    }
    await prisma.$disconnect();
  }, 60_000);

  it('reads private profile without creating data or exposing age in accepted attribution', async () => {
    const user = await owner();
    expect(await profile.readPrivate(user.actor)).toMatchObject({ accountId: user.actor.accountId, displayName: 'Original Name', ageEligibility: 'UNKNOWN', totalXp: 0, totalSavedWords: 0 });
    expect(await prisma.profile.count({ where: { accountId: user.actor.accountId } })).toBe(0);
    expect(await profile.acceptedAttribution(user.actor.accountId)).toEqual({ accountId: user.actor.accountId, displayName: 'Original Name', avatar: null });
  });

  it('submits one private name revision without changing accepted public identity; stale requests fail', async () => {
    const user = await owner();
    const submitted = await profile.submitName(user.actor, 1, '  Nguyễn An  ');
    expect(submitted).toMatchObject({ proposedName: 'Nguyễn An', status: 'PENDING', profileVersion: 2 });
    expect(await profile.acceptedAttribution(user.actor.accountId)).toMatchObject({ displayName: 'Original Name' });
    await expect(profile.submitName(user.actor, 1, 'Another Name')).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    await expect(profile.submitName(user.actor, 2, 'Another Name')).rejects.toMatchObject({ code: 'REVISION_PENDING' });
    expect(await prisma.profileNameRevision.count({ where: { accountId: user.actor.accountId } })).toBe(1);
  });

  it('records an initial age declaration privately without granting Community access or self-elevation', async () => {
    const user = await owner();
    expect(await profile.declareAge(user.actor, 1, 'UNDER_18')).toMatchObject({ ageEligibility: 'UNDER_18', communityEligible: false, version: 2 });
    await expect(profile.declareAge(user.actor, 2, 'DECLARED_ADULT')).rejects.toMatchObject({ code: 'AGE_REVIEW_REQUIRED' });
    expect(await profile.readPrivate(user.actor)).toMatchObject({ ageEligibility: 'UNDER_18', communityEligible: false });
    const other = await owner();
    expect(await profile.declareAge(other.actor, 1, 'DECLARED_ADULT')).toMatchObject({ ageEligibility: 'DECLARED_ADULT', communityEligible: false });
    await expect(profile.readPrivate({ ...other.actor, sessionId: user.actor.sessionId })).rejects.toMatchObject({ code: 'SESSION_INVALID' });
  });

  it('serializes concurrent name submissions against one Profile version', async () => {
    const user = await owner();
    const outcomes = await Promise.allSettled([
      profile.submitName(user.actor, 1, 'First Name'), profile.submitName(user.actor, 1, 'Second Name'),
    ]);
    expect(outcomes.filter((outcome) => outcome.status === 'fulfilled')).toHaveLength(1);
    expect(outcomes.filter((outcome) => outcome.status === 'rejected')).toHaveLength(1);
    expect((outcomes.find((outcome) => outcome.status === 'rejected') as PromiseRejectedResult).reason).toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await prisma.profileNameRevision.count({ where: { accountId: user.actor.accountId, status: 'PENDING' } })).toBe(1);
  });
});
