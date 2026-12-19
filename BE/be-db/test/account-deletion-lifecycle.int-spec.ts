import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { Test } from '@nestjs/testing';
import { AppModule } from '../src/app.module';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountDeletionFlow } from '../src/flows/account-deletion/account-deletion.flow';
import { AccountDeletionWorker } from '../src/flows/account-deletion/account-deletion.worker';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import { ACCOUNT_DELETION_CLOCK } from '../src/flows/account-deletion/account-deletion.flow';
import { ProfileService } from '../src/modules/profile/profile.service';
import { CameraService } from '../src/modules/camera/camera.service';

describe('C6.5D internal Account deletion lifecycle', () => {
  let db: PrismaService, flow: AccountDeletionFlow, worker: AccountDeletionWorker, access: AccountAccessService;
  let profile: ProfileService, camera: CameraService;
  let clock = new Date();
  const ownedIds: string[] = [];
  const DAY = 86_400_000;
  async function account() {
    const id = randomUUID(), now = new Date(); ownedIds.push(id);
    await db.account.create({ data: { id, contactEmail: `${id}@example.test`,
      contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await db.authSession.create({ data: { accountId: id,
      secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now,
      lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * DAY), idleSeconds: 86_400,
      rememberMe: false } });
    const grant = randomBytes(32).toString('hex');
    await db.reauthGrant.create({ data: { accountId: id, sessionId: session.id,
      secretDigest: createHash('sha256').update(grant).digest('hex'), operationScope: 'ACCOUNT_DELETE',
      issuedAt: now, expiresAt: new Date(now.getTime() + 300_000) } });
    return { accountId: id, sessionId: session.id, grant };
  }
  beforeAll(async () => {
    const module = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(ACCOUNT_DELETION_CLOCK).useValue(() => clock).compile();
    db = module.get(PrismaService); await db.$connect();
    flow = module.get(AccountDeletionFlow); worker = module.get(AccountDeletionWorker);
    access = module.get(AccountAccessService);
    profile = module.get(ProfileService); camera = module.get(CameraService);
  });
  beforeEach(() => { clock = new Date(); });
  afterAll(async () => {
    // Every fixture is a synthetic @example.test Account created by this suite.
    const receipts = await db.accountDeletionRequest.findMany({ where: { OR: [
      { accountId: { in: ownedIds } }, { id: { in: await db.operationReceipt.findMany({
        where: { scopeId: { in: ownedIds }, operationKind: 'DELETE_ACCOUNT' }, select: { outcomeRef: true },
      }).then((rows) => rows.flatMap((row) => row.outcomeRef ? [row.outcomeRef] : [])) } },
    ] }, select: { id: true } });
    const receiptIds = receipts.map((row) => row.id);
    await db.durableJob.deleteMany({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', sourceRef: { in: receiptIds } } });
    await db.operationReceipt.deleteMany({ where: { scopeId: { in: ownedIds }, operationKind: 'DELETE_ACCOUNT' } });
    await db.accountDeletionRequest.deleteMany({ where: { id: { in: receiptIds } } });
    await db.accountBlock.deleteMany({ where: { OR: [ { blockerAccountId: { in: ownedIds } },
      { blockedAccountId: { in: ownedIds } } ] } });
    await db.notificationInbox.deleteMany({ where: { recipientAccountId: { in: ownedIds } } });
    await db.activeEnvironment.deleteMany({ where: { accountId: { in: ownedIds } } });
    await db.profile.deleteMany({ where: { accountId: { in: ownedIds } } });
    await db.learningEnvironment.deleteMany({ where: { accountId: { in: ownedIds } } });
    await db.reauthGrant.deleteMany({ where: { accountId: { in: ownedIds } } });
    await db.authSession.deleteMany({ where: { accountId: { in: ownedIds } } });
    await db.account.deleteMany({ where: { id: { in: ownedIds } } });
    await db.$disconnect();
  });

  it('accepts once, blocks the old session, and physically removes only the target Account', async () => {
    const target = await account(), survivor = await account();
    const env = await db.learningEnvironment.create({ data: { accountId: target.accountId, languageCode: 'EN' } });
    await db.profile.create({ data: { accountId: target.accountId, displayName: 'Synthetic owner' } });
    await db.activeEnvironment.create({ data: { accountId: target.accountId, environmentId: env.id, selectedAt: new Date() } });
    await db.notificationInbox.create({ data: { recipientAccountId: target.accountId,
      kind: 'SECURITY_ACCOUNT', sourceEventKey: `SECURITY:${randomUUID()}` } });
    await db.accountBlock.create({ data: { blockerAccountId: survivor.accountId,
      blockedAccountId: target.accountId } });
    const caseRow = await db.moderationCase.create({ data: { caseKind: 'REPORT',
      reporterAccountId: target.accountId, subjectAccountId: survivor.accountId,
      targetKind: 'POST', targetId: randomUUID(), targetRevisionId: randomUUID(),
      targetVersion: 1, submissionKey: randomUUID(), reasonCode: 'SPAM', status: 'CLOSED' } });
    await db.moderationDecision.create({ data: { caseId: caseRow.id, reviewerRef: 'synthetic-staff',
      authorityRef: 'synthetic-authority', actionKind: 'HIDE_CONTENT', reasonCode: 'SPAM' } });
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    expect(state.status).toBe('PENDING_ACTIVE_CLEANUP');
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'DELETING' });
    await expect(db.$transaction((tx) => access.requireActive(tx, target))).rejects.toBeDefined();
    await expect(flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() })).rejects.toBeDefined();
    expect(await worker.tick()).toBe(1);
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toBeNull();
    expect(await db.learningEnvironment.findUnique({ where: { id: env.id } })).toBeNull();
    expect(await db.profile.findUnique({ where: { accountId: target.accountId } })).toBeNull();
    expect(await db.accountBlock.count({ where: { blockedAccountId: target.accountId } })).toBe(0);
    expect(await db.moderationCase.findUnique({ where: { id: caseRow.id } })).toBeNull();
    expect(await db.moderationDecision.count({ where: { caseId: caseRow.id } })).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ accountId: null, status: 'COMPLETE_ACTIVE' });
    await expect(db.$transaction((tx) => access.requireActive(tx, survivor))).resolves.toBeUndefined();
  });

  it('rejects invalid confirmation and preserves proof and active access', async () => {
    const target = await account();
    await expect(flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'WRONG', requestKey: randomUUID() })).rejects.toThrow('ACCOUNT_DELETION_INVALID');
    expect(await db.reauthGrant.findFirstOrThrow({ where: { accountId: target.accountId } }))
      .toMatchObject({ consumedAt: null });
    await expect(db.$transaction((tx) => access.requireActive(tx, target))).resolves.toBeUndefined();
  });

  it('rolls back owner cleanup on failure, then retries without restoring access', async () => {
    const target = await account();
    await db.profile.create({ data: { accountId: target.accountId, displayName: 'Synthetic retry owner' } });
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    const fail = jest.spyOn(profile, 'removeAccountInTransaction').mockRejectedValueOnce(new Error('synthetic failure'));
    expect(await worker.tick()).toBe(0);
    fail.mockRestore();
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'DELETING' });
    expect(await db.profile.findUnique({ where: { accountId: target.accountId } })).not.toBeNull();
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'PENDING_ACTIVE_CLEANUP' });
    clock = new Date(clock.getTime() + 61_000);
    expect(await worker.tick()).toBe(1);
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toBeNull();
  });

  it('does not report completion while media removal fails and recovers on bounded retry', async () => {
    const target = await account(), now = clock;
    const envReceipt = await db.environmentDeletionReceipt.create({ data: { accountId: target.accountId,
      environmentId: randomUUID(), activeEnvironmentId: null, contextVersionAfter: 1n,
      status: 'PENDING_ACTIVE_CLEANUP', acceptedAt: now,
      cleanupDueAt: new Date(now.getTime() + DAY), expiresAt: new Date(now.getTime() + 31 * DAY) } });
    const key = `${randomUUID()}.jpg`;
    await db.durableJob.create({ data: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', sourceKind: 'ENVIRONMENT_DELETION',
      sourceRef: envReceipt.id, dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${envReceipt.id}`,
      dueAt: now, expiresAt: new Date(now.getTime() + DAY), status: 'PENDING', payloadMinimal: { keys: [key] } } });
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ accountId: null, status: 'PENDING_MEDIA_CLEANUP' });
    const remove = jest.spyOn(camera, 'removePrivateMedia').mockRejectedValueOnce(new Error('synthetic media outage'));
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'PENDING_MEDIA_CLEANUP', completedAt: null });
    clock = new Date(clock.getTime() + 61_000);
    remove.mockResolvedValueOnce();
    expect(await worker.tick()).toBe(1);
    remove.mockRestore();
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'COMPLETE_ACTIVE' });
  });

  it('marks a missed seven-day active deadline failed and keeps the Account inaccessible', async () => {
    const target = await account();
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    clock = new Date(clock.getTime() + 7 * DAY + 1);
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'FAILED_ACTIVE_CLEANUP', completedAt: null });
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'DELETING' });
  });

  it('blocks Account cleanup instead of deleting another Account’s dependent comment', async () => {
    const target = await account(), survivor = await account();
    const ownerEnv = await db.learningEnvironment.create({ data: { accountId: target.accountId, languageCode: 'EN' } });
    const otherEnv = await db.learningEnvironment.create({ data: { accountId: survivor.accountId, languageCode: 'EN' } });
    const post = await db.communityPost.create({ data: { authorAccountId: target.accountId,
      originEnvironmentId: ownerEnv.id, languageCode: 'EN', visibility: 'PENDING' } });
    const comment = await db.communityComment.create({ data: { postId: post.id,
      authorAccountId: survivor.accountId, originEnvironmentId: otherEnv.id, visibility: 'PENDING' } });
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'PENDING_ACTIVE_CLEANUP', completedAt: null });
    expect(await db.communityComment.findUnique({ where: { id: comment.id } })).not.toBeNull();
    // Synthetic dependency removal permits the next bounded worker attempt.
    await db.communityComment.delete({ where: { id: comment.id } });
    clock = new Date(clock.getTime() + 61_000);
    expect(await worker.tick()).toBe(1);
    expect(await db.communityPost.findUnique({ where: { id: post.id } })).toBeNull();
    expect(await db.account.findUnique({ where: { id: survivor.accountId } })).not.toBeNull();
  });

  it('accepts only one concurrent request and creates one durable cleanup intent', async () => {
    const target = await account();
    const input = { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() };
    const outcomes = await Promise.allSettled([flow.accept(target, input), flow.accept(target, input)]);
    expect(outcomes.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    const receipt = await db.accountDeletionRequest.findUniqueOrThrow({ where: { accountId: target.accountId } });
    expect(await db.durableJob.count({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', sourceRef: receipt.id } })).toBe(1);
    const dedupe = await db.operationReceipt.findFirstOrThrow({ where: { operationKind: 'DELETE_ACCOUNT', scopeId: target.accountId } });
    expect(dedupe.requestKey).toBe(createHash('sha256').update(input.requestKey).digest('hex'));
    expect(await worker.tick()).toBe(1);
  });

  it('purges the minimal receipt and Account-ID dedupe after 30 days from active completion', async () => {
    const target = await account();
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    expect(await worker.tick()).toBe(1);
    const receipt = await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } });
    expect(receipt.completedAt).not.toBeNull();
    clock = new Date(receipt.expiresAt.getTime() + 1);
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUnique({ where: { id: state.deletionId } })).toBeNull();
    expect(await db.operationReceipt.count({ where: { operationKind: 'DELETE_ACCOUNT', scopeId: target.accountId } })).toBe(0);
    expect(await db.durableJob.count({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', sourceRef: state.deletionId } })).toBe(0);
  });

  it('does not complete when an older E05 media receipt has no reconciliable job', async () => {
    const target = await account(), now = clock;
    const prior = await db.environmentDeletionReceipt.create({ data: { accountId: target.accountId,
      environmentId: randomUUID(), activeEnvironmentId: null, contextVersionAfter: 1n,
      status: 'PENDING_ACTIVE_CLEANUP', acceptedAt: now,
      cleanupDueAt: new Date(now.getTime() + DAY), expiresAt: new Date(now.getTime() + 31 * DAY) } });
    const state = await flow.accept(target, { expectedVersion: 1, reauthenticationGrant: target.grant,
      confirmation: 'DELETE_MY_ACCOUNT', requestKey: randomUUID() });
    expect(await worker.tick()).toBe(0);
    expect(await db.accountDeletionRequest.findUniqueOrThrow({ where: { id: state.deletionId } }))
      .toMatchObject({ status: 'PENDING_ACTIVE_CLEANUP', completedAt: null });
    expect(await db.account.findUnique({ where: { id: target.accountId } })).toMatchObject({ status: 'DELETING' });
    // Test-only repair of a synthetic orphan lets the next bounded attempt finish.
    await db.environmentDeletionReceipt.delete({ where: { id: prior.id } });
    clock = new Date(clock.getTime() + 61_000);
    expect(await worker.tick()).toBe(1);
  });
});
