import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { ProfileService } from '../src/modules/profile/profile.service';
import { CommunityAccessService } from '../src/modules/community/community-access.service';
import { CommunityBlockService } from '../src/modules/community/community-block.service';
import { CommunityContentService } from '../src/modules/community/community-content.service';
import { ModerationService } from '../src/modules/moderation/moderation.service';
import { denyAllModerationAuthority } from '../src/modules/moderation/moderation-authority';
import { CommunityDeletionFlow } from '../src/flows/community-deletion/community-deletion.flow';
import { NotificationService } from '../src/modules/notifications/notification.service';

describe('C5.3 Moderation with PostgreSQL', () => {
  let prisma: PrismaService, community: CommunityContentService, moderation: ModerationService, runtimeModeration: ModerationService, profile: ProfileService;
  let deletion: CommunityDeletionFlow;
  const accounts: string[] = [];
  async function learner() {
    const accountId = randomUUID(); accounts.push(accountId); const now = new Date();
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, displayName: 'Original', status: 'ACTIVE' } });
    await prisma.profile.create({ data: { accountId, displayName: 'Original', ageEligibility: 'DECLARED_ADULT', ageDeclaredAt: now } });
    await prisma.profilePolicyAction.create({ data: { accountId, policyKind: 'COMMUNITY_RULES', policyVersion: 'test-v1', actionKind: 'ACCEPT' } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    const environment = await prisma.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await prisma.activeEnvironment.create({ data: { accountId, environmentId: environment.id, contextVersion: 1n, selectedAt: now } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: environment.id };
  }
  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env)); await prisma.$connect();
    const accountsAccess = new AccountAccessService(), environments = new EnvironmentService(prisma, accountsAccess);
    profile = new ProfileService(prisma, accountsAccess, { listOwned: async () => [] } as never,
      { accountXpByEnvironment: async () => new Map() } as never, { countSavedItemsByEnvironment: async () => new Map() } as never);
    const access = new CommunityAccessService(prisma, environments, profile, { currentVersion: () => 'test-v1' });
    community = new CommunityContentService(prisma, access, new CommunityBlockService(prisma, accountsAccess), accountsAccess, environments);
    moderation = new ModerationService(prisma, community, profile, access, accountsAccess, {
      authorize: async (proof: string, scope: string) => proof === `staff:${scope}`
        ? { reviewerRef: 'fixture-staff', authorityRef: `fixture-${scope}` } : null,
    });
    runtimeModeration = new ModerationService(prisma, community, profile, access, accountsAccess, denyAllModerationAuthority);
    deletion = new CommunityDeletionFlow(prisma, access, community, moderation, new NotificationService(prisma, accountsAccess));
  });
  afterAll(async () => {
    await prisma.notificationInbox.deleteMany({ where: { recipientAccountId: { in: accounts } } });
    await prisma.moderationDecision.deleteMany({ where: { case: { subjectAccountId: { in: accounts } } } });
    await prisma.moderationCase.deleteMany({ where: { subjectAccountId: { in: accounts } } });
    await prisma.communityPost.updateMany({ where: { authorAccountId: { in: accounts } }, data: { acceptedRevisionId: null } });
    await prisma.communityComment.updateMany({ where: { authorAccountId: { in: accounts } }, data: { acceptedRevisionId: null } });
    await prisma.profile.updateMany({ where: { accountId: { in: accounts } }, data: { acceptedNameRevisionId: null } });
    await prisma.communityContentRevision.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.communityComment.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.communityPost.deleteMany({ where: { authorAccountId: { in: accounts } } });
    await prisma.profileNameRevision.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.profilePolicyAction.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.activeEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.learningEnvironment.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.authSession.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.profile.deleteMany({ where: { accountId: { in: accounts } } });
    await prisma.account.deleteMany({ where: { id: { in: accounts } } });
    await prisma.$disconnect();
  }, 60_000);

  it('binds a reviewed Post revision and publishes only after scoped staff decision', async () => {
    const author = await learner(), reader = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'First title', 'First body');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    expect(await community.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toBeNull();
    await expect(runtimeModeration.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT')).rejects.toMatchObject({ code: 'STAFF_UNAUTHORIZED' });
    await expect(moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:PROFILE')).rejects.toMatchObject({ code: 'STAFF_UNAUTHORIZED' });
    expect(await community.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toBeNull();
    const accepted = await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    expect(accepted).toMatchObject({ actionKind: 'ACCEPT_REVISION', reviewerRef: 'fixture-staff' });
    expect(await community.readVisible(reader.actor, reader.environmentId, 1n, post.id)).toMatchObject({ title: 'First title', body: 'First body' });
    await expect(moderation.decide(review.id, 1, 'REJECT_REVISION', 'LATE', 'staff:CONTENT')).rejects.toMatchObject({ code: 'CASE_CLOSED' });
    expect(await prisma.moderationDecision.count({ where: { caseId: review.id } })).toBe(1);
  });

  it('keeps a pending Profile name private and rejects a late or wrong-scope decision', async () => {
    const owner = await learner();
    const submitted = await profile.submitName(owner.actor, 1, 'Reviewed Name');
    const review = await moderation.openReview('PROFILE_NAME', owner.actor.accountId, submitted.id);
    expect(await profile.acceptedAttribution(owner.actor.accountId)).toMatchObject({ displayName: 'Original' });
    await expect(moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT')).rejects.toMatchObject({ code: 'STAFF_UNAUTHORIZED' });
    await profile.declareAge(owner.actor, 2, 'UNDER_18');
    await expect(moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:PROFILE')).rejects.toMatchObject({ code: 'REVISION_SUPERSEDED' });
    expect(await profile.acceptedAttribution(owner.actor.accountId)).toMatchObject({ displayName: 'Original' });
    expect(await prisma.moderationDecision.count({ where: { caseId: review.id } })).toBe(0);
  });

  it('applies an exact Profile name decision and leaves accepted name intact after rejection', async () => {
    const owner = await learner();
    const first = await profile.submitName(owner.actor, 1, 'Approved Name');
    const approvedCase = await moderation.openReview('PROFILE_NAME', owner.actor.accountId, first.id);
    await moderation.decide(approvedCase.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:PROFILE');
    expect(await profile.acceptedAttribution(owner.actor.accountId)).toMatchObject({ displayName: 'Approved Name' });
    const second = await profile.submitName(owner.actor, 3, 'Unsafe Name');
    const rejectedCase = await moderation.openReview('PROFILE_NAME', owner.actor.accountId, second.id);
    await moderation.decide(rejectedCase.id, 1, 'REJECT_REVISION', 'POLICY', 'staff:PROFILE');
    expect(await profile.acceptedAttribution(owner.actor.accountId)).toMatchObject({ displayName: 'Approved Name' });
    expect((await prisma.profile.findUniqueOrThrow({ where: { accountId: owner.actor.accountId } })).acceptedNameRevisionId).toBe(first.id);
  });

  it('accepts one exact Comment revision and rejects an edit without changing accepted text', async () => {
    const author = await learner(), commenter = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Public post', 'Post body');
    const postRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const postCase = await moderation.openReview('POST', post.id, postRevision.id);
    await moderation.decide(postCase.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const comment = await community.stageComment(commenter.actor, commenter.environmentId, 1n, post.id, null, 'Accepted comment');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { commentId: comment.id } });
    await expect(moderation.openReview('POST', post.id, revision.id)).rejects.toBeDefined();
    const review = await moderation.openReview('COMMENT', comment.id, revision.id);
    await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    expect(await prisma.communityComment.findUniqueOrThrow({ where: { id: comment.id } })).toMatchObject({ body: 'Accepted comment', acceptedRevisionId: revision.id, visibility: 'VISIBLE' });
    const edit = await community.stageCommentEdit(commenter.actor, commenter.environmentId, 1n, comment.id, 2, 'Rejected edit');
    const editReview = await moderation.openReview('COMMENT', comment.id, edit.id);
    await moderation.decide(editReview.id, 1, 'REJECT_REVISION', 'POLICY', 'staff:CONTENT');
    expect(await prisma.communityComment.findUniqueOrThrow({ where: { id: comment.id } })).toMatchObject({ body: 'Accepted comment', acceptedRevisionId: revision.id });
  });

  it('deduplicates a report against exact visible target version without suspending the subject', async () => {
    const author = await learner(), reporter = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Report target', 'Accepted text');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    await expect(moderation.submitReport(reporter.actor, reporter.environmentId, 1n, { targetKind: 'POST', targetId: post.id,
      targetVersion: 1, targetRevisionId: revision.id, reasonCode: 'SPAM', submissionKey: randomUUID() })).rejects.toMatchObject({ code: 'REPORT_TARGET_INVALID' });
    const review = await moderation.openReview('POST', post.id, revision.id);
    await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const input = { targetKind: 'POST' as const, targetId: post.id, targetVersion: 2, targetRevisionId: revision.id,
      reasonCode: 'SPAM', submissionKey: randomUUID() };
    const report = await moderation.submitReport(reporter.actor, reporter.environmentId, 1n, input);
    expect(report).toMatchObject({ status: 'REPORTED', subjectAccountId: author.actor.accountId });
    expect(await moderation.ownReportStatus(reporter.actor, report.id)).toMatchObject({ id: report.id, status: 'REPORTED', targetKind: 'POST' });
    await expect(moderation.ownReportStatus(author.actor, report.id)).rejects.toMatchObject({ code: 'CASE_UNAVAILABLE' });
    expect((await moderation.submitReport(reporter.actor, reporter.environmentId, 1n, input)).id).toBe(report.id);
    const concurrentIntent = { ...input, submissionKey: randomUUID() };
    const simultaneous = await Promise.all([
      moderation.submitReport(reporter.actor, reporter.environmentId, 1n, concurrentIntent),
      moderation.submitReport(reporter.actor, reporter.environmentId, 1n, concurrentIntent),
    ]);
    expect(simultaneous[0].id).toBe(simultaneous[1].id);
    expect(simultaneous[0].id).not.toBe(report.id);
    await expect(moderation.submitReport(reporter.actor, reporter.environmentId, 1n, { ...input, reasonCode: 'PRIVACY' })).rejects.toMatchObject({ code: 'SUBMISSION_CONFLICT' });
    await expect(moderation.submitReport(reporter.actor, reporter.environmentId, 1n, { ...input, submissionKey: randomUUID(), targetVersion: 1 })).rejects.toMatchObject({ code: 'REPORT_TARGET_INVALID' });
    expect((await prisma.account.findUniqueOrThrow({ where: { id: author.actor.accountId } })).status).toBe('ACTIVE');
    await expect(moderation.decide(report.id, 1, 'HIDE_CONTENT', 'SPAM', 'staff:PROFILE')).rejects.toMatchObject({ code: 'STAFF_UNAUTHORIZED' });
    await moderation.decide(report.id, 1, 'HIDE_CONTENT', 'SPAM', 'staff:CONTENT');
    expect(await community.readVisible(reporter.actor, reporter.environmentId, 1n, post.id)).toBeNull();
    expect((await moderation.submitReport(reporter.actor, reporter.environmentId, 1n, input)).status).toBe('CLOSED');
    expect(await moderation.ownReportStatus(reporter.actor, report.id)).toMatchObject({ id: report.id, status: 'CLOSED' });
    expect((await prisma.account.findUniqueOrThrow({ where: { id: author.actor.accountId } })).status).toBe('ACTIVE');
  });

  it('serializes concurrent staff decisions into one audit row', async () => {
    const author = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'One decision', 'Pending body');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    const outcomes = await Promise.allSettled([
      moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT'),
      moderation.decide(review.id, 1, 'REJECT_REVISION', 'POLICY', 'staff:CONTENT'),
    ]);
    expect(outcomes.filter((item) => item.status === 'fulfilled')).toHaveLength(1);
    expect(outcomes.filter((item) => item.status === 'rejected')).toHaveLength(1);
    expect(await prisma.moderationDecision.count({ where: { caseId: review.id } })).toBe(1);
  });

  it('cannot publish a revision after its origin content is deleted', async () => {
    const author = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Removed post', 'Pending content');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    await prisma.communityPost.update({ where: { id: post.id }, data: { visibility: 'DELETED', deletedAt: new Date(), version: { increment: 1 } } });
    await expect(moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT')).rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
    expect(await prisma.moderationDecision.count({ where: { caseId: review.id } })).toBe(0);
    expect(await prisma.communityPost.findUniqueOrThrow({ where: { id: post.id } })).toMatchObject({ visibility: 'DELETED', title: null, body: null });
  });

  it('U05 removes one authored thread, notices and revision text while retaining scoped audit', async () => {
    const author = await learner(), reader = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Delete thread', 'Private fixture body');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const reply = await community.stageComment(reader.actor, reader.environmentId, 1n, post.id, null, 'Reply to remove');
    const pending = await community.stagePostEdit(author.actor, author.environmentId, 1n, post.id, 2, 'Pending title', 'Pending private text');
    const lateReview = await moderation.openReview('POST', post.id, pending.id);
    await prisma.notificationInbox.create({ data: { recipientAccountId: reader.actor.accountId, kind: 'COMMUNITY',
      sourceEventKey: `POST:${post.id}`, targetKind: 'POST', targetId: post.id } });
    const other = await community.stagePost(author.actor, author.environmentId, 1n, 'Independent', 'Independent body');
    await deletion.deletePost(author.actor, author.environmentId, 1n, post.id, 3, true);
    expect(await prisma.communityPost.findUnique({ where: { id: post.id } })).toBeNull();
    expect(await prisma.communityComment.findUnique({ where: { id: reply.id } })).toBeNull();
    expect(await prisma.communityContentRevision.count({ where: { postId: post.id } })).toBe(0);
    expect(await prisma.notificationInbox.count({ where: { targetId: post.id } })).toBe(0);
    expect(await prisma.communityPost.findUnique({ where: { id: other.id } })).not.toBeNull();
    expect(await prisma.moderationCase.findUniqueOrThrow({ where: { id: lateReview.id } })).toMatchObject({ status: 'TARGET_DELETED', targetRevisionId: null });
    expect(await prisma.moderationDecision.findFirstOrThrow({ where: { caseId: review.id } })).toMatchObject({ contentRevisionId: null });
    await expect(moderation.decide(lateReview.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT')).rejects.toMatchObject({ code: 'CASE_CLOSED' });
  });

  it('expires an undecided live-target report 90 days after report creation', async () => {
    const author = await learner(), reporter = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Report target', 'Safe fixture body');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const reported = await moderation.submitReport(reporter.actor, reporter.environmentId, 1n, {
      targetKind: 'POST', targetId: post.id, targetVersion: 2, targetRevisionId: revision.id,
      reasonCode: 'SPAM', submissionKey: randomUUID(),
    });
    const now = new Date();
    await prisma.moderationCase.update({ where: { id: reported.id }, data: { createdAt: new Date(now.getTime() - 90 * 86_400_000 + 3_600_000) } });
    expect(await moderation.purgeExpiredDeletedTargets(now)).toBe(0);
    await prisma.moderationCase.update({ where: { id: reported.id }, data: { createdAt: new Date(now.getTime() - 90 * 86_400_000) } });
    await expect(moderation.decide(reported.id, 1, 'HIDE_CONTENT', 'SPAM', 'staff:CONTENT'))
      .rejects.toMatchObject({ code: 'CASE_EXPIRED' });
    const sweeps = await Promise.all([moderation.purgeExpiredDeletedTargets(now), moderation.purgeExpiredDeletedTargets(now)]);
    expect(sweeps[0] + sweeps[1]).toBe(1);
    expect(await prisma.moderationCase.findUnique({ where: { id: reported.id } })).toBeNull();
    expect(await prisma.communityPost.findUnique({ where: { id: post.id } })).not.toBeNull();
  });

  it('expires an undecided live-target REVIEW 90 days after creation without publishing its revision', async () => {
    const author = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Aging review', 'Pending private text');
    const revision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, revision.id);
    const now = new Date();
    await prisma.moderationCase.update({ where: { id: review.id }, data: { createdAt: new Date(now.getTime() - 90 * 86_400_000) } });
    await expect(moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT'))
      .rejects.toMatchObject({ code: 'CASE_EXPIRED' });
    expect(await moderation.purgeExpiredDeletedTargets(now)).toBe(1);
    expect(await prisma.moderationCase.findUnique({ where: { id: review.id } })).toBeNull();
    expect(await prisma.communityPost.findUniqueOrThrow({ where: { id: post.id } })).toMatchObject({ visibility: 'PENDING', title: null, body: null });
  });

  it('U09 removes an authored comment and dependent reply without removing the live post', async () => {
    const author = await learner(), commenter = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Live thread', 'Live body');
    const postRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { postId: post.id } });
    const review = await moderation.openReview('POST', post.id, postRevision.id);
    await moderation.decide(review.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const parent = await community.stageComment(commenter.actor, commenter.environmentId, 1n, post.id, null, 'Own comment');
    const commentRevision = await prisma.communityContentRevision.findFirstOrThrow({ where: { commentId: parent.id } });
    const commentReview = await moderation.openReview('COMMENT', parent.id, commentRevision.id);
    await moderation.decide(commentReview.id, 1, 'ACCEPT_REVISION', 'SAFE', 'staff:CONTENT');
    const reply = await community.stageComment(author.actor, author.environmentId, 1n, post.id, parent.id, 'Dependent reply');
    await prisma.notificationInbox.create({ data: { recipientAccountId: author.actor.accountId, kind: 'COMMUNITY',
      sourceEventKey: `COMMENT:${parent.id}`, targetKind: 'COMMENT', targetId: parent.id } });
    await deletion.deleteComment(commenter.actor, commenter.environmentId, 1n, parent.id, 2);
    expect(await prisma.communityComment.findUnique({ where: { id: parent.id } })).toBeNull();
    expect(await prisma.communityComment.findUnique({ where: { id: reply.id } })).toBeNull();
    expect(await prisma.notificationInbox.count({ where: { targetId: parent.id } })).toBe(0);
    expect(await community.readVisible(author.actor, author.environmentId, 1n, post.id)).toMatchObject({ id: post.id });
  });

  it('rejects foreign, stale and unconfirmed U05 deletion; concurrent requests have one effect', async () => {
    const author = await learner(), other = await learner();
    const post = await community.stagePost(author.actor, author.environmentId, 1n, 'Concurrent target', 'Pending text');
    await expect(deletion.deletePost(other.actor, other.environmentId, 1n, post.id, 1, true))
      .rejects.toMatchObject({ code: 'TARGET_UNAVAILABLE' });
    await expect(deletion.deletePost(author.actor, author.environmentId, 0n, post.id, 1, true)).rejects.toBeDefined();
    await expect(deletion.deletePost(author.actor, author.environmentId, 1n, post.id, 1, false))
      .rejects.toMatchObject({ code: 'DELETION_INVALID' });
    await expect(deletion.deletePost(author.actor, author.environmentId, 1n, post.id, 2, true))
      .rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    const outcomes = await Promise.allSettled([
      deletion.deletePost(author.actor, author.environmentId, 1n, post.id, 1, true),
      deletion.deletePost(author.actor, author.environmentId, 1n, post.id, 1, true),
    ]);
    expect(outcomes.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(await prisma.communityPost.findUnique({ where: { id: post.id } })).toBeNull();
    expect(await prisma.communityContentRevision.count({ where: { postId: post.id } })).toBe(0);
  });
});
