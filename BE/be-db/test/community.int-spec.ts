import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { ProfileService } from '../src/modules/profile/profile.service';
import { CommunityAccessService, unpublishedCommunityRules } from '../src/modules/community/community-access.service';
import { CommunityBlockService } from '../src/modules/community/community-block.service';
import { CommunityContentService } from '../src/modules/community/community-content.service';

describe('C5.2 Community foundation with PostgreSQL', () => {
  let prisma: PrismaService;
  let access: CommunityAccessService;
  let runtimeAccess: CommunityAccessService;
  let blocks: CommunityBlockService;
  let content: CommunityContentService;
  const accounts: string[] = [];
  async function learner(age: 'UNKNOWN' | 'UNDER_18' | 'DECLARED_ADULT' = 'DECLARED_ADULT') {
    const accountId = randomUUID(); accounts.push(accountId);
    const now = new Date();
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, displayName: 'Learner', status: 'ACTIVE' } });
    await prisma.profile.create({ data: { accountId, displayName: 'Learner', ageEligibility: age, ageDeclaredAt: age === 'UNKNOWN' ? null : now } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    const environment = await prisma.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await prisma.activeEnvironment.create({ data: { accountId, environmentId: environment.id, contextVersion: 1n, selectedAt: now } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: environment.id };
  }
  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env)); await prisma.$connect();
    const accountAccess = new AccountAccessService();
    const environments = new EnvironmentService(prisma, accountAccess);
    const profile = new ProfileService(prisma, accountAccess, { listOwned: async () => [] } as never,
      { accountXpByEnvironment: async () => new Map() } as never, { countSavedItemsByEnvironment: async () => new Map() } as never);
    access = new CommunityAccessService(prisma, environments, profile, { currentVersion: () => 'test-rules-v1' });
    runtimeAccess = new CommunityAccessService(prisma, environments, profile, unpublishedCommunityRules);
    blocks = new CommunityBlockService(prisma, accountAccess);
    content = new CommunityContentService(prisma, access, blocks, accountAccess, environments);
  });
  afterAll(async () => {
    await prisma.communityContentRevision.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.communityComment.deleteMany({ where: { authorAccountId: { in: accounts }, parentCommentId: { not: null } } });
    await prisma.communityComment.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.communityPost.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.accountBlock.deleteMany({ where: { OR: [{ blockerAccountId: { in: accounts } }, { blockedAccountId: { in: accounts } }] } });
    await prisma.profilePolicyAction.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.activeEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.learningEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.authSession.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.profile.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.account.deleteMany({ where: { id: { in: accounts } } });
    await prisma.$disconnect();
  }, 60_000);

  it('rejects unknown age, missing/currently stale rules and invalid session or context', async () => {
    const user = await learner('UNKNOWN');
    const minor = await learner('UNDER_18');
    await prisma.profilePolicyAction.create({ data: { accountId: minor.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'ACCEPT' } });
    await expect(access.requireEligible(minor.actor, minor.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await prisma.profile.update({ where: { accountId: user.actor.accountId }, data: { ageEligibility: 'DECLARED_ADULT', ageDeclaredAt: new Date() } });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await prisma.profilePolicyAction.create({ data: { accountId: user.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'old-rules', actionKind: 'ACCEPT' } });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await prisma.profilePolicyAction.create({ data: { accountId: user.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'ACCEPT' } });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).resolves.toBeUndefined();
    await expect(runtimeAccess.requireEligible(user.actor, user.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await prisma.profilePolicyAction.create({ data: { accountId: user.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'REVOKE' } });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    await expect(access.requireEligible(user.actor, user.environmentId, 0n)).rejects.toBeDefined();
    await prisma.authSession.update({ where: { id: user.actor.sessionId! }, data: { revokedAt: new Date() } });
    await expect(access.requireEligible(user.actor, user.environmentId, 1n)).rejects.toBeDefined();
  });

  it('makes blocks reciprocal across environments and rejects stale opposite requests', async () => {
    const one = await learner(); const two = await learner();
    expect(await blocks.isBlockedPair(one.actor.accountId, two.actor.accountId)).toBe(false);
    expect(await blocks.set(one.actor, two.actor.accountId, 0, true)).toMatchObject({ active: true, version: 1 });
    expect(await blocks.isBlockedPair(two.actor.accountId, one.actor.accountId)).toBe(true);
    expect(await blocks.exact(one.actor, two.actor.accountId)).toMatchObject({ active: true, version: 1 });
    expect(await blocks.listActive(one.actor)).toMatchObject([{ accountId: two.actor.accountId, version: 1 }]);
    await expect(blocks.set(two.actor, two.actor.accountId, 0, true)).rejects.toMatchObject({ code: 'SELF_BLOCK' });
    expect(await blocks.set(one.actor, two.actor.accountId, 1, false)).toMatchObject({ active: false, version: 2 });
    await expect(blocks.set(one.actor, two.actor.accountId, 1, true)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await blocks.isBlockedPair(two.actor.accountId, one.actor.accountId)).toBe(false);
  });

  it('pages own active blocks without returning another account’s relations', async () => {
    const owner = await learner(); const other = await learner();
    for (let index = 0; index < 21; index++) {
      const id = randomUUID(); accounts.push(id);
      await prisma.account.create({ data: { id, contactEmail: `${id}@example.test`, contactEmailVerifiedAt: new Date(), displayName: 'Target', status: 'ACTIVE' } });
      await blocks.set(owner.actor, id, 0, true);
    }
    const first = await blocks.listPage(owner.actor);
    expect(first.items).toHaveLength(20);
    expect(first.nextCursor).not.toBeNull();
    const second = await blocks.listPage(owner.actor, first.nextCursor!);
    expect(second.items).toHaveLength(1);
    expect(second.nextCursor).toBeNull();
    expect(await blocks.listPage(other.actor)).toEqual({ items: [], nextCursor: null });
  });

  it('stores initial Post/Comment text only as pending revisions and rejects stale edits', async () => {
    const author = await learner(); const reader = await learner();
    for (const user of [author, reader]) await prisma.profilePolicyAction.create({ data: { accountId: user.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'ACCEPT' } });
    const post = await content.stagePost(author.actor, author.environmentId, 1n, 'Learning tip', 'A safe fixture text');
    expect(post).toMatchObject({ visibility: 'PENDING', version: 1 });
    await expect(content.stagePost(reader.actor, author.environmentId, 1n, 'Wrong owner', 'Wrong context')).rejects.toBeDefined();
    await expect(prisma.communityContentRevision.create({ data: { authorAccountId: reader.actor.accountId,
      originEnvironmentId: reader.environmentId, postId: post.id, revisionNo: 99, title: 'Wrong', body: 'Wrong owner' } })).rejects.toBeDefined();
    expect(await content.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toBeNull();
    expect(await prisma.communityPost.findUniqueOrThrow({ where: { id: post.id } })).toMatchObject({ title: null, body: null, authorAccountId: author.actor.accountId, originEnvironmentId: author.environmentId });
    const firstRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    expect(firstRevision).toMatchObject({ status: 'PENDING', revisionNo: 1, title: 'Learning tip' });
    // Fixture-only accepted state: no runtime Moderation decision or publication route exists.
    await prisma.communityContentRevision.update({ where: { id: firstRevision.id }, data: { status: 'ACCEPTED', decidedAt: new Date() } });
    await prisma.communityPost.update({ where: { id: post.id }, data: { visibility: 'VISIBLE', title: 'Learning tip', body: 'A safe fixture text' } });
    expect(await content.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toMatchObject({ title: 'Learning tip' });
    const edit = await content.stagePostEdit(author.actor, author.environmentId, 1n, post.id, 1, 'Updated tip', 'Changed fixture text');
    expect(edit).toMatchObject({ status: 'PENDING', revisionNo: 2, version: 2 });
    await expect(content.stagePostEdit(reader.actor, reader.environmentId, 1n, post.id, 1, 'Foreign', 'Foreign edit')).rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
    await expect(content.stagePostEdit(author.actor, author.environmentId, 1n, post.id, 1, 'Stale', 'Stale text')).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    await expect(content.stagePostEdit(author.actor, author.environmentId, 1n, post.id, 2, 'Again', 'Pending exists')).rejects.toMatchObject({ code: 'REVISION_PENDING' });
    expect(await content.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toMatchObject({ title: 'Learning tip', body: 'A safe fixture text' });
    const comment = await content.stageComment(reader.actor, reader.environmentId, 1n, post.id, null, 'Pending comment');
    expect(comment).toMatchObject({ visibility: 'PENDING', authorAccountId: reader.actor.accountId, originEnvironmentId: reader.environmentId });
    expect(await prisma.communityComment.findUniqueOrThrow({ where: { id: comment.id } })).toMatchObject({ body: null });
    const commentRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { commentId: comment.id } });
    expect(commentRevision).toMatchObject({ body: 'Pending comment', status: 'PENDING' });
    await prisma.communityContentRevision.update({ where: { id: commentRevision.id }, data: { status: 'ACCEPTED', decidedAt: new Date() } });
    await prisma.communityComment.update({ where: { id: comment.id }, data: { visibility: 'VISIBLE', body: 'Pending comment' } });
    const commentEdit = await content.stageCommentEdit(reader.actor, reader.environmentId, 1n, comment.id, 1, 'Edited comment');
    expect(commentEdit).toMatchObject({ status: 'PENDING', revisionNo: 2, version: 2 });
    await expect(content.stageCommentEdit(reader.actor, reader.environmentId, 1n, comment.id, 1, 'Stale comment')).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await prisma.communityComment.findUniqueOrThrow({ where: { id: comment.id } })).toMatchObject({ body: 'Pending comment' });
    const reply = await content.stageComment(author.actor, author.environmentId, 1n, post.id, comment.id, 'One level reply');
    const replyRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { commentId: reply.id } });
    await prisma.communityContentRevision.update({ where: { id: replyRevision.id }, data: { status: 'ACCEPTED', decidedAt: new Date() } });
    await prisma.communityComment.update({ where: { id: reply.id }, data: { visibility: 'VISIBLE', body: 'One level reply' } });
    await expect(content.stageComment(reader.actor, reader.environmentId, 1n, post.id, reply.id, 'Too deep')).rejects.toMatchObject({ code: 'COMMENT_PARENT_INVALID' });
    await blocks.set(author.actor, reader.actor.accountId, 0, true);
    expect(await content.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toBeNull();
    await expect(content.stageComment(reader.actor, reader.environmentId, 1n, post.id, null, 'Blocked')).rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
  });
});
