import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import {
  CommunityPolicyService,
  type PolicyBundle,
} from '../src/modules/profile/community-policy.service';

describe('D11 explicit current Rules acceptance', () => {
  let db: PrismaService;
  let service: CommunityPolicyService;
  let current: PolicyBundle | null;
  const ids: string[] = [];
  async function actor() {
    const id = randomUUID();
    ids.push(id);
    const now = new Date();
    await db.account.create({
      data: {
        id,
        contactEmail: `${id}@example.test`,
        contactEmailVerifiedAt: now,
        status: 'ACTIVE',
      },
    });
    const session = await db.authSession.create({
      data: {
        accountId: id,
        secretDigest: createHash('sha256').update(randomUUID()).digest('hex'),
        issuedAt: now,
        lastUserActivityAt: now,
        absoluteExpiresAt: new Date(now.getTime() + 7 * 86400000),
        idleSeconds: 86400,
        rememberMe: false,
      },
    });
    return { accountId: id, sessionId: session.id } as AuthorizedAccountActor;
  }
  beforeAll(async () => {
    db = new PrismaService(loadAppConfig(process.env));
    await db.$connect();
    service = new CommunityPolicyService(db, new AccountAccessService(), {
      current: () => current,
      hasRegistrationEvidence: (id, terms, privacy) =>
        ids.includes(id) &&
        terms === 'test-terms' &&
        privacy === 'test-privacy',
    });
  });
  beforeEach(() => {
    current = {
      terms: { version: 'test-terms', text: 'Synthetic terms' },
      privacy: { version: 'test-privacy', text: 'Synthetic privacy' },
      communityRules: { version: 'test-rules-v1', text: 'Synthetic Rules' },
    };
  });
  afterAll(async () => {
    await db.profilePolicyAction.deleteMany({
      where: { accountId: { in: ids } },
    });
    await db.authSession.deleteMany({ where: { accountId: { in: ids } } });
    await db.account.deleteMany({ where: { id: { in: ids } } });
    await db.$disconnect();
  });
  it('returns complete current text and rejects unpublished or stale acceptance', async () => {
    const user = await actor();
    expect(service.read().communityRules.text).toBe('Synthetic Rules');
    await expect(service.accept(user, 'old')).rejects.toMatchObject({
      code: 'POLICY_CHANGED',
    });
    current = null;
    expect(() => service.read()).toThrow('POLICY_UNAVAILABLE');
    await expect(service.accept(user, 'test-rules-v1')).rejects.toMatchObject({
      code: 'POLICY_UNAVAILABLE',
    });
  });
  it('serializes concurrent explicit actions and isolates Account receipts', async () => {
    const a = await actor();
    const b = await actor();
    const [first, replay] = await Promise.all([
      service.accept(a, 'test-rules-v1'),
      service.accept(a, 'test-rules-v1'),
    ]);
    expect(first).toEqual(replay);
    expect((await service.accept(b, 'test-rules-v1')).id).not.toBe(first.id);
    current!.communityRules = {
      version: 'test-rules-v2',
      text: 'Changed Rules',
    };
    await expect(service.accept(a, 'test-rules-v1')).rejects.toMatchObject({
      code: 'POLICY_CHANGED',
    });
    expect((await service.accept(a, 'test-rules-v2')).id).not.toBe(first.id);
  });
  it('rejects missing and revoked original session even for a replay', async () => {
    const user = await actor();
    await service.accept(user, 'test-rules-v1');
    await expect(
      service.accept(
        { accountId: user.accountId } as AuthorizedAccountActor,
        'test-rules-v1',
      ),
    ).rejects.toMatchObject({ code: 'SESSION_INVALID' });
    await db.authSession.update({
      where: { id: user.sessionId! },
      data: { revokedAt: new Date() },
    });
    await expect(service.accept(user, 'test-rules-v1')).rejects.toMatchObject({
      code: 'SESSION_INVALID',
    });
  });
});
