import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { ProfileService } from '../src/modules/profile/profile.service';
import { CommunityAccessService, unpublishedCommunityRules } from '../src/modules/community/community-access.service';
import { CommunityBlockService } from '../src/modules/community/community-block.service';
import { CommunityFeedService } from '../src/modules/community/community-feed.service';
import { CommunityContentService } from '../src/modules/community/community-content.service';

describe('C5.4 feed and interactions through internal Community interface', () => {
  let db: PrismaService;
  let feed: CommunityFeedService;
  let denied: CommunityFeedService;
  let blocks: CommunityBlockService;
  let content: CommunityContentService;
  const ids: string[] = [];
  async function learner(languageCode = 'EN') {
    const id = randomUUID(); ids.push(id); const now = new Date();
    await db.account.create({ data: { id, contactEmail: `${id}@example.test`, contactEmailVerifiedAt: now, displayName: 'Private account', status: 'ACTIVE' } });
    await db.profile.create({ data: { accountId: id, displayName: 'Public name', ageEligibility: 'DECLARED_ADULT', ageDeclaredAt: now } });
    const session = await db.authSession.create({ data: { accountId: id, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86400000), idleSeconds: 86400, rememberMe: false } });
    const env = await db.learningEnvironment.create({ data: { accountId: id, languageCode } });
    await db.activeEnvironment.create({ data: { accountId: id, environmentId: env.id, contextVersion: 1n, selectedAt: now } });
    await db.profilePolicyAction.create({ data: { accountId: id, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'ACCEPT' } });
    return { actor: { accountId: id, sessionId: session.id } as AuthorizedAccountActor, environmentId: env.id };
  }
  async function acceptedPost(user: Awaited<ReturnType<typeof learner>>, title: string) {
    const post = await db.communityPost.create({ data: { authorAccountId: user.actor.accountId, originEnvironmentId: user.environmentId, languageCode: 'EN', visibility: 'PENDING' } });
    const revision = await db.communityContentRevision.create({ data: { authorAccountId: user.actor.accountId, originEnvironmentId: user.environmentId, postId: post.id, revisionNo: 1, title, body: 'Accepted body', status: 'ACCEPTED', decidedAt: new Date() } });
    await db.communityPost.update({ where: { id: post.id }, data: { title, body: 'Accepted body', visibility: 'VISIBLE', acceptedRevisionId: revision.id, version: 2 } });
    return post.id;
  }
  async function acceptedComment(user: Awaited<ReturnType<typeof learner>>, postId: string, body: string) {
    const row = await db.communityComment.create({ data: { postId, authorAccountId: user.actor.accountId,
      originEnvironmentId: user.environmentId, visibility: 'PENDING' } });
    const revision = await db.communityContentRevision.create({ data: { authorAccountId: user.actor.accountId,
      originEnvironmentId: user.environmentId, commentId: row.id, revisionNo: 1, body, status: 'ACCEPTED', decidedAt: new Date() } });
    await db.communityComment.update({ where: { id: row.id }, data: { body, visibility: 'VISIBLE', acceptedRevisionId: revision.id, version: 2 } });
    return row.id;
  }
  beforeAll(async () => {
    db = new PrismaService(loadAppConfig(process.env)); await db.$connect();
    const accounts = new AccountAccessService(); const envs = new EnvironmentService(db, accounts);
    const profile = new ProfileService(db, accounts, { listOwned: async () => [] } as never, { accountXpByEnvironment: async () => new Map() } as never, { countSavedItemsByEnvironment: async () => new Map() } as never);
    blocks = new CommunityBlockService(db, accounts);
    const access = new CommunityAccessService(db, envs, profile, { currentVersion: () => 'test-rules-v1' });
    content = new CommunityContentService(db, access, blocks, accounts, envs);
    feed = new CommunityFeedService(db, access, blocks, accounts, envs, profile);
    denied = new CommunityFeedService(db, new CommunityAccessService(db, envs, profile, unpublishedCommunityRules), blocks, accounts, envs, profile);
  });
  afterAll(async () => {
    await db.communityInteraction.deleteMany({ where: { actorAccountId: { in: ids } } });
    await db.communityComment.updateMany({ where: { authorAccountId: { in: ids } }, data: { acceptedRevisionId: null } });
    await db.communityPost.updateMany({ where: { authorAccountId: { in: ids } }, data: { acceptedRevisionId: null } });
    await db.communityContentRevision.deleteMany({ where: { authorAccountId: { in: ids } } });
    await db.communityComment.deleteMany({ where: { authorAccountId: { in: ids } } });
    await db.communityPost.deleteMany({ where: { authorAccountId: { in: ids } } });
    await db.accountBlock.deleteMany({ where: { OR: [{ blockerAccountId: { in: ids } }, { blockedAccountId: { in: ids } }] } });
    await db.profilePolicyAction.deleteMany({ where: { accountId: { in: ids } } });
    await db.activeEnvironment.deleteMany({ where: { accountId: { in: ids } } });
    await db.learningEnvironment.deleteMany({ where: { accountId: { in: ids } } });
    await db.authSession.deleteMany({ where: { accountId: { in: ids } } });
    await db.profile.deleteMany({ where: { accountId: { in: ids } } });
    await db.account.deleteMany({ where: { id: { in: ids } } });
    await db.$disconnect();
  }, 60000);

  it('shows accepted text with public attribution only and denies unpublished rules', async () => {
    const author = await learner(); const reader = await learner(); const postId = await acceptedPost(author, 'One');
    await expect(denied.list(reader.actor, reader.environmentId, 1n, {})).rejects.toMatchObject({ code: 'COMMUNITY_INELIGIBLE' });
    const page = await feed.list(reader.actor, reader.environmentId, 1n, {});
    expect(page.items).toEqual(expect.arrayContaining([expect.objectContaining({ id: postId, title: 'One', author: { accountId: author.actor.accountId, displayName: 'Public name', avatar: null } })]));
    expect(JSON.stringify(page)).not.toContain('Private account');
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, postId)).toMatchObject({ id: postId, title: 'One' });
  });

  it('excludes pending, rejected, hidden, foreign language and reciprocally blocked content', async () => {
    const author = await learner(); const reader = await learner(); const foreign = await learner('ZH');
    const visible = await acceptedPost(author, 'Visible'); const hidden = await acceptedPost(author, 'Hidden');
    await db.communityPost.update({ where: { id: hidden }, data: { visibility: 'HIDDEN' } });
    await db.communityPost.create({ data: { authorAccountId: author.actor.accountId, originEnvironmentId: author.environmentId, languageCode: 'EN', visibility: 'PENDING' } });
    const wrongLanguage = await acceptedPost(foreign, 'Foreign');
    await db.communityPost.update({ where: { id: wrongLanguage }, data: { languageCode: 'ZH' } });
    const rejected = await acceptedPost(author, 'Rejected');
    const rejectedPost = await db.communityPost.findUniqueOrThrow({ where: { id: rejected } });
    await db.communityContentRevision.update({ where: { id: rejectedPost.acceptedRevisionId! }, data: { status: 'REJECTED' } });
    const idsBefore = (await feed.list(reader.actor, reader.environmentId, 1n, {})).items.map((item) => item.id);
    expect(idsBefore).toContain(visible);
    for (const id of [hidden, wrongLanguage, rejected]) expect(idsBefore).not.toContain(id);
    await blocks.set(author.actor, reader.actor.accountId, 0, true);
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, visible)).toBeNull();
    expect((await feed.list(reader.actor, reader.environmentId, 1n, {})).items.map((item) => item.id)).not.toContain(visible);
  });

  it('keeps Like and Bookmark distinct, idempotent and versioned while Popular counts current interactions', async () => {
    const author = await learner(); const reader = await learner(); const postId = await acceptedPost(author, 'Popularity');
    const post = await feed.detail(reader.actor, reader.environmentId, 1n, postId);
    expect(post).toMatchObject({ likeCount: 0, popularity: 0, bookmarkedByMe: false });
    const [a, b] = await Promise.all([
      feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 0, true),
      feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 0, true),
    ]);
    expect(a).toMatchObject({ active: true, version: 1 }); expect(b).toMatchObject({ active: true, version: 1 });
    expect(await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'BOOKMARK', 0, true)).toMatchObject({ active: true, version: 1 });
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, postId)).toMatchObject({ likeCount: 1, popularity: 1, likedByMe: true, bookmarkedByMe: true });
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 0, false)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 1, false)).toMatchObject({ active: false, version: 2 });
    expect(await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 1, false)).toMatchObject({ active: false, version: 2 });
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, postId)).toMatchObject({ likeCount: 0, popularity: 0, bookmarkedByMe: true });
    expect(await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 2, true)).toMatchObject({ active: true, version: 3 });
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, post!.version, 'LIKE', 0, true)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 0n, postId, post!.version, 'LIKE', 2, true)).rejects.toBeDefined();
  });

  it('lists only approved comments and keeps pagination cursors within actor, context and filter scope', async () => {
    const author = await learner(); const reader = await learner();
    const p1 = await acceptedPost(author, 'Page one'); const p2 = await acceptedPost(author, 'Page two');
    const approved = await acceptedComment(reader, p1, 'Approved comment');
    await db.communityComment.create({ data: { postId: p1, authorAccountId: reader.actor.accountId, originEnvironmentId: reader.environmentId, visibility: 'PENDING' } });
    const comments = await feed.comments(author.actor, author.environmentId, 1n, p1);
    expect(comments.items.map((item) => item.id)).toEqual([approved]);
    const first = await feed.list(reader.actor, reader.environmentId, 1n, { limit: 1 });
    expect(first.nextCursor).toBeTruthy();
    const second = await feed.list(reader.actor, reader.environmentId, 1n, { limit: 1, cursor: first.nextCursor! });
    expect(second.items[0].id).not.toBe(first.items[0].id);
    await expect(feed.list(author.actor, author.environmentId, 1n, { cursor: first.nextCursor! })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(feed.list(reader.actor, reader.environmentId, 1n, { sort: 'POPULAR', cursor: first.nextCursor! })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(feed.list(reader.actor, reader.environmentId, 2n, { cursor: first.nextCursor! })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(feed.list(reader.actor, reader.environmentId, 1n, { cursor: `${first.nextCursor!}x` })).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    expect([p1, p2]).toContain(first.items[0].id);
  });

  it('ranks Popular by current seven-day Likes and accepted Comments, excluding old and hidden activity', async () => {
    const author = await learner(); const reader = await learner(); const oldPost = await acceptedPost(author, 'Old');
    const popularPost = await acceptedPost(author, 'Popular'); const hiddenPost = await acceptedPost(author, 'Hidden');
    const oldVersion = (await feed.detail(reader.actor, reader.environmentId, 1n, oldPost))!.version;
    await feed.setInteraction(reader.actor, reader.environmentId, 1n, oldPost, oldVersion, 'LIKE', 0, true);
    await db.communityInteraction.update({ where: { postId_actorAccountId_kind: { postId: oldPost, actorAccountId: reader.actor.accountId, kind: 'LIKE' } },
      data: { changedAt: new Date(Date.now() - 8 * 86400000) } });
    const countedComment = await acceptedComment(reader, popularPost, 'Counted');
    const hiddenComment = await acceptedComment(reader, hiddenPost, 'Hidden activity');
    await db.communityComment.update({ where: { id: hiddenComment }, data: { visibility: 'HIDDEN' } });
    const sorted = await feed.list(reader.actor, reader.environmentId, 1n, { sort: 'POPULAR' });
    expect(sorted.items.find((item) => item.id === popularPost)).toMatchObject({ popularity: 1, commentCount: 1 });
    expect(sorted.items.find((item) => item.id === oldPost)).toMatchObject({ popularity: 0, likeCount: 1 });
    expect(sorted.items.find((item) => item.id === hiddenPost)).toMatchObject({ popularity: 0, commentCount: 0 });
    expect(sorted.items.findIndex((item) => item.id === popularPost)).toBeLessThan(sorted.items.findIndex((item) => item.id === oldPost));
    await db.communityComment.update({ where: { id: countedComment }, data: { visibility: 'HIDDEN' } });
    expect((await feed.detail(reader.actor, reader.environmentId, 1n, popularPost))?.popularity).toBe(0);
  });

  it('keeps Bookmarks private and refuses a stale post version or revoked author origin', async () => {
    const author = await learner(); const reader = await learner(); const other = await learner(); const postId = await acceptedPost(author, 'Private bookmark');
    const version = (await feed.detail(reader.actor, reader.environmentId, 1n, postId))!.version;
    await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version, 'BOOKMARK', 0, true);
    expect((await feed.list(reader.actor, reader.environmentId, 1n, { bookmarkedByMe: true })).items.map((item) => item.id)).toContain(postId);
    expect((await feed.list(other.actor, other.environmentId, 1n, { bookmarkedByMe: true })).items.map((item) => item.id)).not.toContain(postId);
    expect(await feed.detail(other.actor, other.environmentId, 1n, postId)).toMatchObject({ bookmarkedByMe: false });
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version - 1, 'LIKE', 0, true)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    await db.learningEnvironment.update({ where: { id: author.environmentId }, data: { inaccessibleAt: new Date() } });
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, postId)).toBeNull();
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version, 'LIKE', 0, true)).rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
  });

  it('shows unaccepted Post and Comment revisions only to their author', async () => {
    const author = await learner(); const reader = await learner();
    const pending = await content.stagePost(author.actor, author.environmentId, 1n, 'Pending title', 'Pending body');
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, pending.id)).toBeNull();
    expect(await feed.detail(author.actor, author.environmentId, 1n, pending.id)).toMatchObject({
      id: pending.id, ownRevision: { status: 'PENDING', title: 'Pending title', body: 'Pending body' },
    });
    expect((await feed.list(author.actor, author.environmentId, 1n, {})).items.map((item) => item.id)).not.toContain(pending.id);
    const accepted = await acceptedPost(author, 'Accepted title');
    const comment = await content.stageComment(reader.actor, reader.environmentId, 1n, accepted, null, 'Private pending comment');
    expect((await feed.comments(author.actor, author.environmentId, 1n, accepted)).items).toEqual([]);
    expect((await feed.comments(author.actor, author.environmentId, 1n, accepted)).ownRevisions).toEqual([]);
    expect((await feed.comments(reader.actor, reader.environmentId, 1n, accepted)).ownRevisions).toEqual([
      expect.objectContaining({ commentId: comment.id, status: 'PENDING', body: 'Private pending comment' }),
    ]);
  });

  it('removes interactions and comments from Popular when their Account is blocked by the Post author', async () => {
    const author = await learner(); const interactor = await learner(); const observer = await learner();
    const postId = await acceptedPost(author, 'Block validity'); const version = (await feed.detail(interactor.actor, interactor.environmentId, 1n, postId))!.version;
    await feed.setInteraction(interactor.actor, interactor.environmentId, 1n, postId, version, 'LIKE', 0, true);
    await acceptedComment(interactor, postId, 'Before block');
    expect(await feed.detail(observer.actor, observer.environmentId, 1n, postId)).toMatchObject({ popularity: 2, likeCount: 1, commentCount: 1 });
    await blocks.set(author.actor, interactor.actor.accountId, 0, true);
    expect(await feed.detail(observer.actor, observer.environmentId, 1n, postId)).toMatchObject({ popularity: 0, likeCount: 0, commentCount: 0 });
    expect((await feed.comments(observer.actor, observer.environmentId, 1n, postId)).items).toEqual([]);
  });

  it('stops counting an interaction after its Account revokes current Community Rules', async () => {
    const author = await learner(); const interactor = await learner(); const observer = await learner();
    const postId = await acceptedPost(author, 'Policy validity'); const version = (await feed.detail(interactor.actor, interactor.environmentId, 1n, postId))!.version;
    await feed.setInteraction(interactor.actor, interactor.environmentId, 1n, postId, version, 'LIKE', 0, true);
    expect((await feed.detail(observer.actor, observer.environmentId, 1n, postId))?.popularity).toBe(1);
    await db.profilePolicyAction.create({ data: { accountId: interactor.actor.accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-rules-v1', actionKind: 'REVOKE' } });
    expect(await feed.detail(observer.actor, observer.environmentId, 1n, postId)).toMatchObject({ popularity: 0, likeCount: 0 });
  });

  it('does not expose a saved relation whose original Environment is inaccessible', async () => {
    const author = await learner(); const reader = await learner(); const postId = await acceptedPost(author, 'Origin validity');
    const version = (await feed.detail(reader.actor, reader.environmentId, 1n, postId))!.version;
    await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version, 'LIKE', 0, true);
    await feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version, 'BOOKMARK', 0, true);
    const obsolete = await db.learningEnvironment.create({ data: { accountId: reader.actor.accountId, languageCode: 'EN', inaccessibleAt: new Date() } });
    await db.communityInteraction.updateMany({ where: { postId, actorAccountId: reader.actor.accountId }, data: { originEnvironmentId: obsolete.id } });
    expect(await feed.detail(reader.actor, reader.environmentId, 1n, postId)).toMatchObject({ likeCount: 0, likedByMe: false, bookmarkedByMe: false });
    expect((await feed.list(reader.actor, reader.environmentId, 1n, { bookmarkedByMe: true })).items.map((item) => item.id)).not.toContain(postId);
    await expect(feed.setInteraction(reader.actor, reader.environmentId, 1n, postId, version, 'LIKE', 1, true)).rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
  });
});
