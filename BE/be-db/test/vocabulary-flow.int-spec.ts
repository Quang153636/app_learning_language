import { createHash, randomUUID } from 'node:crypto';
import sharp from 'sharp';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { CameraMediaStore } from '../src/modules/camera/camera-media.store';
import { CameraService } from '../src/modules/camera/camera.service';
import { CameraWorker } from '../src/modules/camera/camera.worker';
import { VocabularyService } from '../src/modules/vocabulary/vocabulary.service';
import { LibrarySaveService } from '../src/modules/library/library-save.service';
import { VocabularyWorker } from '../src/modules/vocabulary/vocabulary.worker';
import { FixtureVocabularyGenerationAdapter } from '../src/modules/vocabulary/generation.port';
import type { VocabularyContent } from '../src/modules/vocabulary/domain/vocabulary-content';

describe('C4.3 Camera to Vocabulary with PostgreSQL', () => {
  let prisma: PrismaService;
  let environments: EnvironmentService;
  let media: CameraMediaStore;
  let camera: CameraService;
  let cameraWorker: CameraWorker;
  let vocabulary: VocabularyService;
  const accounts: string[] = [];
  const image = sharp(Buffer.from('<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/><rect x="60" y="5" width="20" height="35" fill="red"/></svg>')).png().toBuffer();
  const content: VocabularyContent = { term: 'cup', meaningVi: 'cốc', exampleTarget: 'This is a cup.', exampleVi: 'Đây là một cái cốc.', contentVersion: 1 };

  async function owner() {
    const accountId = randomUUID(); accounts.push(accountId);
    const now = new Date();
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86400_000), idleSeconds: 86400, rememberMe: false } });
    const environment = await prisma.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await prisma.activeEnvironment.create({ data: { accountId, environmentId: environment.id, contextVersion: 1n, selectedAt: now } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: environment.id };
  }
  async function selected(user: Awaited<ReturnType<typeof owner>>, instance = 0) {
    const request = await camera.submit(user.actor, user.environmentId, 1n, randomUUID(), true, { buffer: await image, mimetype: 'image/png' });
    await cameraWorker.tick();
    const result = await camera.read(user.actor, request.requestId, 1n);
    const candidate = result.candidates[instance];
    await camera.select(user.actor, request.requestId, 1n, result.version, candidate.candidateId);
    return { requestId: request.requestId, candidateId: candidate.candidateId };
  }
  function generator(candidateId: string, value = content) {
    return new VocabularyWorker(prisma, environments, camera, new FixtureVocabularyGenerationAdapter(new Map([[`EN:${candidateId}`, value]])));
  }
  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env)); await prisma.$connect();
    environments = new EnvironmentService(prisma, new AccountAccessService());
    media = new CameraMediaStore(loadAppConfig(process.env));
    camera = new CameraService(prisma, environments, media, () => new Date());
    cameraWorker = new CameraWorker(prisma, new AccountAccessService(), environments, media, { detect: async () => [
      { instanceId: 'block-1', label: 'red block', box: { x1: 0.1, y1: 0.1, x2: 0.3, y2: 0.8 }, uncertainty: 'LOW' },
      { instanceId: 'block-2', label: 'red block', box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.8 }, uncertainty: 'LOW' },
    ] }, () => new Date());
    vocabulary = new VocabularyService(prisma, environments, camera, new LibrarySaveService());
  });
  afterAll(async () => {
    for (const accountId of accounts) {
      const requests = await prisma.cameraRequest.findMany({ where: { accountId } });
      const drafts = await prisma.vocabularyDraft.findMany({ where: { accountId }, select: { id: true } });
      const assets = await prisma.cameraMedia.findMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      for (const asset of assets) await media.remove(asset.privateObjectKey);
      await prisma.collectionMembership.deleteMany({ where: { environment: { accountId } } });
      await prisma.vocabularyItem.deleteMany({ where: { accountId } });
      await prisma.vocabularyDraft.deleteMany({ where: { accountId } });
      await prisma.collection.deleteMany({ where: { accountId } });
      await prisma.durableJob.deleteMany({ where: { sourceRef: { in: [...requests.map((r) => r.id), ...drafts.map((r) => r.id)] } } });
      await prisma.detectionCandidate.deleteMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      await prisma.cameraMedia.deleteMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      await prisma.cameraRequest.deleteMany({ where: { accountId } });
      await prisma.operationReceipt.deleteMany({ where: { scopeId: accountId } });
      await prisma.activeEnvironment.deleteMany({ where: { accountId } });
      await prisma.learningEnvironment.deleteMany({ where: { accountId } });
      await prisma.authSession.deleteMany({ where: { accountId } });
      await prisma.account.deleteMany({ where: { id: accountId } });
    }
    await prisma.$disconnect();
  });

  it('generates only the selected instance, edits, saves atomically to Library and replays one receipt', async () => {
    const user = await owner();
    const source = await selected(user, 1);
    await expect(vocabulary.create(user.actor, source.requestId, randomUUID(), 1n)).rejects.toMatchObject({ code: 'CANDIDATE_INVALID' });
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    expect((await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n)).draftId).toBe(draft.draftId);
    await generator(source.candidateId).tick();
    const ready = await vocabulary.read(user.actor, draft.draftId, 1n);
    expect(ready.status).toBe('READY');
    expect(ready.content?.term).toBe('cup');
    const edited = await vocabulary.edit(user.actor, draft.draftId, 1n, ready.version, { meaningVi: 'cái cốc' });
    const collection = await prisma.collection.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, name: 'Objects', nameKey: 'objects' } });
    const intent = { expectedVersion: edited.version, sourceRequestId: source.requestId, sourceCandidateId: source.candidateId, duplicateReview: { decision: 'CREATE_NEW' as const, reviewedCandidates: [] }, collectionIds: [collection.id] };
    const key = randomUUID();
    const [saved, simultaneous] = await Promise.all([
      vocabulary.save(user.actor, draft.draftId, 1n, key, intent),
      vocabulary.save(user.actor, draft.draftId, 1n, key, intent),
    ]);
    expect(saved.itemId).toBe(simultaneous.itemId);
    expect([saved.replayed, simultaneous.replayed]).toContain(false);
    expect([saved.replayed, simultaneous.replayed]).toContain(true);
    expect((await vocabulary.save(user.actor, draft.draftId, 1n, key, intent)).replayed).toBe(true);
    expect(await prisma.vocabularyItem.count({ where: { sourceDraftId: draft.draftId } })).toBe(1);
    expect(await prisma.collectionMembership.count({ where: { collectionId: collection.id, vocabularyItemId: saved.itemId } })).toBe(1);
    expect((await prisma.vocabularyItem.findUniqueOrThrow({ where: { id: saved.itemId } })).meaningVi).toBe('cái cốc');
  });

  it('blocks missing fixture, stale edit, wrong context, incomplete collection save and duplicate retry', async () => {
    const user = await owner(); const source = await selected(user);
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    await new VocabularyWorker(prisma, environments, camera, new FixtureVocabularyGenerationAdapter()).tick();
    expect((await vocabulary.read(user.actor, draft.draftId, 1n)).status).toBe('FAILED');
    const pending = await vocabulary.regenerate(user.actor, draft.draftId, 1n, 2, 'fixture supplied');
    await generator(source.candidateId).tick();
    const ready = await vocabulary.read(user.actor, draft.draftId, 1n);
    expect(ready.version).toBeGreaterThan(pending.version);
    await expect(vocabulary.edit(user.actor, draft.draftId, 1n, 2, { term: 'mug' })).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    const intent = { expectedVersion: ready.version, sourceRequestId: source.requestId, sourceCandidateId: source.candidateId, duplicateReview: { decision: 'CREATE_NEW' as const, reviewedCandidates: [] }, collectionIds: [randomUUID()] };
    await expect(vocabulary.save(user.actor, draft.draftId, 1n, randomUUID(), intent)).rejects.toMatchObject({ code: 'COLLECTION_INVALID' });
    expect(await prisma.vocabularyItem.count({ where: { sourceDraftId: draft.draftId } })).toBe(0);
    await expect(vocabulary.read(user.actor, draft.draftId, 2n)).rejects.toMatchObject({ code: 'DRAFT_INVALIDATED' });
  });

  it('keeps text draft usable after Camera image cleanup without extending media retention', async () => {
    const user = await owner(); const source = await selected(user);
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    await generator(source.candidateId).tick();
    await prisma.cameraRequest.update({ where: { id: source.requestId }, data: { useExpiresAt: new Date(Date.now() - 1000) } });
    await cameraWorker.cleanup();
    const ready = await vocabulary.read(user.actor, draft.draftId, 1n);
    expect(ready.status).toBe('READY');
    expect((await prisma.cameraMedia.findUniqueOrThrow({ where: { requestId_variant: { requestId: source.requestId, variant: 'ORIENTED' } } })).deletedAt).not.toBeNull();
    await expect(vocabulary.regenerate(user.actor, draft.draftId, 1n, ready.version, 'new wording')).rejects.toMatchObject({ code: 'IMAGE_EXPIRED' });
    const saved = await vocabulary.save(user.actor, draft.draftId, 1n, randomUUID(), { expectedVersion: ready.version, sourceRequestId: source.requestId, sourceCandidateId: source.candidateId, duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] }, collectionIds: [] });
    expect(saved.itemId).toBeTruthy();
  });

  it('serializes concurrent same-term saves and requires a fresh duplicate review', async () => {
    const user = await owner();
    const firstSource = await selected(user); const secondSource = await selected(user);
    const first = await vocabulary.create(user.actor, firstSource.requestId, firstSource.candidateId, 1n);
    const second = await vocabulary.create(user.actor, secondSource.requestId, secondSource.candidateId, 1n);
    await new VocabularyWorker(prisma, environments, camera, new FixtureVocabularyGenerationAdapter(new Map([
      [`EN:${firstSource.candidateId}`, content], [`EN:${secondSource.candidateId}`, content],
    ]))).tick();
    const firstReady = await vocabulary.read(user.actor, first.draftId, 1n);
    const secondReady = await vocabulary.read(user.actor, second.draftId, 1n);
    const intent = (source: typeof firstSource, version: number) => ({ expectedVersion: version, sourceRequestId: source.requestId, sourceCandidateId: source.candidateId, duplicateReview: { decision: 'CREATE_NEW' as const, reviewedCandidates: [] }, collectionIds: [] });
    const outcomes = await Promise.allSettled([
      vocabulary.save(user.actor, first.draftId, 1n, randomUUID(), intent(firstSource, firstReady.version)),
      vocabulary.save(user.actor, second.draftId, 1n, randomUUID(), intent(secondSource, secondReady.version)),
    ]);
    expect(outcomes.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(await prisma.vocabularyItem.count({ where: { accountId: user.actor.accountId } })).toBe(1);
    const remaining = outcomes[0].status === 'rejected' ? first : second;
    const remainingSource = outcomes[0].status === 'rejected' ? firstSource : secondSource;
    const reviewed = await vocabulary.read(user.actor, remaining.draftId, 1n);
    expect(reviewed.duplicateCandidates).toHaveLength(1);
    const saved = await vocabulary.save(user.actor, remaining.draftId, 1n, randomUUID(), {
      expectedVersion: reviewed.version, sourceRequestId: remainingSource.requestId, sourceCandidateId: remainingSource.candidateId,
      duplicateReview: { decision: 'DISTINCT_SENSE', reviewedCandidates: reviewed.duplicateCandidates.map((item) => ({ id: item.id, version: item.version })) }, collectionIds: [],
    });
    expect(saved.itemId).toBeTruthy();
    expect(await prisma.vocabularyItem.count({ where: { accountId: user.actor.accountId } })).toBe(2);
  });

  it('stops a stalled generation as unknown and rejects revoked original sessions', async () => {
    const user = await owner(); const source = await selected(user);
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    await prisma.durableJob.updateMany({ where: { sourceRef: draft.draftId, jobKind: 'VOCABULARY_GENERATE' }, data: { status: 'RUNNING', updatedAt: new Date(Date.now() - 3 * 60_000) } });
    await generator(source.candidateId).tick();
    const failed = await vocabulary.read(user.actor, draft.draftId, 1n);
    expect(failed).toMatchObject({ status: 'FAILED', failureCode: 'OUTCOME_UNKNOWN' });
    await expect(vocabulary.regenerate(user.actor, draft.draftId, 1n, failed.version, 'retry')).rejects.toMatchObject({ code: 'DRAFT_INVALIDATED' });
    await prisma.authSession.update({ where: { id: user.actor.sessionId }, data: { revokedAt: new Date() } });
    await expect(vocabulary.read(user.actor, draft.draftId, 1n)).rejects.toMatchObject({ code: 'SESSION_INVALID' });
  });

  it('invalidates draft access when the active Environment changes', async () => {
    const user = await owner(); const source = await selected(user);
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    await generator(source.candidateId).tick();
    const next = await prisma.learningEnvironment.create({ data: { accountId: user.actor.accountId, languageCode: 'JA' } });
    await prisma.activeEnvironment.update({ where: { accountId: user.actor.accountId }, data: { environmentId: next.id, contextVersion: 2n, selectedAt: new Date() } });
    await expect(vocabulary.read(user.actor, draft.draftId, 1n)).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(vocabulary.save(user.actor, draft.draftId, 1n, randomUUID(), { expectedVersion: 2, sourceRequestId: source.requestId, sourceCandidateId: source.candidateId, duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] }, collectionIds: [] })).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
  });

  it('persists headword corrections without stale reading, audio or part of speech', async () => {
    const user = await owner(); const source = await selected(user);
    const draft = await vocabulary.create(user.actor, source.requestId, source.candidateId, 1n);
    await generator(source.candidateId, { ...content, readingText: '/kʌp/', readingKind: 'IPA', partOfSpeech: 'noun', partOfSpeechGrounded: true, audioContentVersion: 1 }).tick();
    const ready = await vocabulary.read(user.actor, draft.draftId, 1n);
    const edited = await vocabulary.edit(user.actor, draft.draftId, 1n, ready.version, { term: 'mug' });
    expect(edited.content).toMatchObject({ term: 'mug', contentVersion: 2 });
    const row = await prisma.vocabularyDraft.findUniqueOrThrow({ where: { id: draft.draftId } });
    expect([row.readingText, row.readingKind, row.partOfSpeech, row.audioContentVersion]).toEqual([null, null, null, null]);
  });
});
