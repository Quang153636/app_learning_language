import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { LearningCalendarService } from '../src/modules/progress/learning-calendar.service';
import { PracticeProgressService } from '../src/modules/progress/practice-progress.service';
import { LibrarySaveService } from '../src/modules/library/library-save.service';
import { StudyService } from '../src/modules/study/study.service';
import { VocabularyItemService } from '../src/modules/vocabulary/vocabulary-item.service';
import { PronunciationService } from '../src/modules/vocabulary/pronunciation.service';
import { PronunciationWorker } from '../src/modules/vocabulary/pronunciation.worker';
import { FixtureTtsAdapter } from '../src/modules/vocabulary/tts.port';
import { LocalAudioStore } from '../src/modules/vocabulary/local-audio.store';

describe('C4.4 saved Vocabulary item with PostgreSQL', () => {
  let prisma: PrismaService;
  let items: VocabularyItemService;
  const accountIds: string[] = [];

  async function owner() {
    const accountId = randomUUID(); accountIds.push(accountId);
    const now = new Date();
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: now, status: 'ACTIVE' } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    const env = await prisma.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await prisma.activeEnvironment.create({ data: { accountId, environmentId: env.id, contextVersion: 1n, selectedAt: now } });
    await prisma.learningCalendar.create({ data: { accountId, currentZone: 'UTC' } });
    const item = await prisma.vocabularyItem.create({ data: { accountId, environmentId: env.id, term: 'cup', termKey: 'cup', meaningVi: 'cốc', exampleTarget: 'A cup.', exampleVi: 'Một cái cốc.', sourceLabel: 'red cup' } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: env.id, itemId: item.id };
  }

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env)); await prisma.$connect();
    const access = new AccountAccessService();
    const environments = new EnvironmentService(prisma, access);
    const calendar = new LearningCalendarService(prisma, access, () => new Date());
    items = new VocabularyItemService(prisma, environments, new PracticeProgressService(calendar), new LibrarySaveService(), new StudyService(prisma, environments), new LocalAudioStore());
  });
  afterAll(async () => {
    for (const accountId of accountIds) {
      const itemIds = (await prisma.vocabularyItem.findMany({ where: { accountId }, select: { id: true } })).map((item) => item.id);
      const draftIds = (await prisma.vocabularyDraft.findMany({ where: { accountId }, select: { id: true } })).map((draft) => draft.id);
      await prisma.durableJob.deleteMany({ where: { jobKind: 'PRONUNCIATION_GENERATE', sourceRef: { in: [...itemIds, ...draftIds] } } });
      await prisma.dailyItemCredit.deleteMany({ where: { environment: { accountId } } });
      await prisma.studyAssessment.deleteMany({ where: { accountId } });
      await prisma.studyOption.deleteMany({ where: { question: { session: { accountId } } } });
      await prisma.studyQuestion.deleteMany({ where: { session: { accountId } } });
      await prisma.studySession.deleteMany({ where: { accountId } });
      await prisma.environmentDay.deleteMany({ where: { accountId } });
      await prisma.vocabularyProgress.deleteMany({ where: { environment: { accountId } } });
      await prisma.vocabularyItem.deleteMany({ where: { accountId } });
      await prisma.vocabularyDraft.deleteMany({ where: { accountId } });
      await prisma.activeEnvironment.deleteMany({ where: { accountId } });
      await prisma.environmentGoal.deleteMany({ where: { environment: { accountId } } });
      await prisma.learningEnvironment.deleteMany({ where: { accountId } });
      await prisma.learningDay.deleteMany({ where: { accountId } });
      await prisma.learningCalendar.deleteMany({ where: { accountId } });
      await prisma.authSession.deleteMany({ where: { accountId } });
      await prisma.account.deleteMany({ where: { id: accountId } });
    }
    await prisma.$disconnect();
  }, 60_000);

  it('shows only the owned live item in its active Environment with current state', async () => {
    const user = await owner(); const other = await owner();
    expect(await items.read(user.actor, user.itemId, 1n)).toMatchObject({ itemId: user.itemId, term: 'cup', status: 'NOT_STUDIED', materialVersion: 1 });
    expect(await prisma.learningDay.count({ where: { accountId: user.actor.accountId } })).toBe(0);
    await expect(items.read(other.actor, user.itemId, 1n)).rejects.toMatchObject({ code: 'ITEM_UNAVAILABLE' });
    await expect(items.read(user.actor, user.itemId, 2n)).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
  });

  it('material edit increments versions and moves current Progress to review without awarding credit', async () => {
    const user = await owner();
    await prisma.vocabularyProgress.create({ data: { vocabularyItemId: user.itemId, environmentId: user.environmentId, materialVersion: 1, status: 'MASTERED', nextDueOrdinal: 999999n } });
    const edited = await items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'CREATE_NEW', reviewedCandidates: [] });
    expect(edited).toMatchObject({ itemId: user.itemId, term: 'mug', contentVersion: 2, materialVersion: 2, status: 'NEEDS_REVIEW', reviewDue: true });
    expect(await prisma.dailyItemCredit.count({ where: { vocabularyItemId: user.itemId } })).toBe(0);
    expect(await prisma.environmentDay.count({ where: { environmentId: user.environmentId } })).toBe(0);
    await expect(items.edit(user.actor, user.itemId, 1n, 1, { term: 'wrong' }, { decision: 'CREATE_NEW', reviewedCandidates: [] })).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
  });

  it('V08 removes an owned item and its current eligibility without changing earned day totals', async () => {
    const user = await owner();
    await prisma.vocabularyProgress.create({ data: { vocabularyItemId: user.itemId, environmentId: user.environmentId, materialVersion: 1, status: 'MASTERED' } });
    await items.delete(user.actor, user.itemId, 1n, 1);
    await expect(items.read(user.actor, user.itemId, 1n)).rejects.toMatchObject({ code: 'ITEM_UNAVAILABLE' });
    expect(await prisma.vocabularyItem.findUnique({ where: { id: user.itemId } })).toBeNull();
    expect(await prisma.vocabularyProgress.findUnique({ where: { vocabularyItemId: user.itemId } })).toBeNull();
    await expect(items.delete(user.actor, user.itemId, 1n, 1)).rejects.toMatchObject({ code: 'ITEM_UNAVAILABLE' });
    const study = await prisma.studySession.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, originSessionId: user.actor.sessionId!, contextVersion: 1n, mode: 'FLASHCARD', sourceKind: 'ALL', status: 'ACTIVE' } });
    await expect(prisma.studyQuestion.create({ data: { environmentId: user.environmentId, sessionId: study.id, vocabularyItemId: user.itemId,
      itemMaterialVersion: 1, sequence: 1, front: 'stale', back: 'stale' } })).rejects.toThrow();
  });

  it('V08 rejects foreign, stale and repeated requests; a concurrent delete has one winner', async () => {
    const user = await owner(); const other = await owner();
    await expect(items.delete(other.actor, user.itemId, 1n, 1)).rejects.toMatchObject({ code: 'ITEM_UNAVAILABLE' });
    await expect(items.delete(user.actor, user.itemId, 2n, 1)).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(items.delete(user.actor, user.itemId, 1n, 2)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    const outcomes = await Promise.allSettled([items.delete(user.actor, user.itemId, 1n, 1), items.delete(user.actor, user.itemId, 1n, 1)]);
    expect(outcomes.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(outcomes.filter((result) => result.status === 'rejected')).toHaveLength(1);
    expect(await prisma.vocabularyItem.count({ where: { id: user.itemId } })).toBe(0);
  });

  it('V08 redacts its saved draft and cancels outstanding pronunciation before deletion', async () => {
    const user = await owner();
    const draft = await prisma.vocabularyDraft.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, originSessionId: user.actor.sessionId!, contextVersion: 1n,
      languageCode: 'EN', sourceRequestRef: randomUUID(), sourceCandidateRef: randomUUID(), sourceLabel: 'cup', boxX1: 0.1, boxY1: 0.1, boxX2: 0.5, boxY2: 0.5,
      status: 'SAVED', savedItemId: user.itemId, term: 'cup', termKey: 'cup', meaningVi: 'cốc', exampleTarget: 'A cup.', exampleVi: 'Một cái cốc.' } });
    await prisma.vocabularyItem.update({ where: { id: user.itemId }, data: { sourceDraftId: draft.id } });
    await prisma.durableJob.create({ data: { jobKind: 'PRONUNCIATION_GENERATE', sourceKind: 'VOCABULARY_ITEM', sourceRef: user.itemId,
      dedupeKey: `PRONUNCIATION:VOCABULARY_ITEM:${user.itemId}:1`, dueAt: new Date(), status: 'PENDING', payloadMinimal: { accountId: user.actor.accountId } } });
    await items.delete(user.actor, user.itemId, 1n, 1);
    expect(await prisma.vocabularyDraft.findUniqueOrThrow({ where: { id: draft.id } })).toMatchObject({ status: 'INVALID', term: null, sourceLabel: '', savedItemId: null });
    expect((await prisma.durableJob.findFirstOrThrow({ where: { sourceRef: user.itemId, jobKind: 'PRONUNCIATION_GENERATE' } })).status).toBe('CANCELLED');
  });

  it('V08 redacts accepted and unanswered Study content but keeps one earned credit', async () => {
    const user = await owner();
    const now = new Date();
    const day = await prisma.learningDay.create({ data: { accountId: user.actor.accountId, ordinal: 1n, startsAt: new Date(now.getTime() - 1_000), endsAt: new Date(now.getTime() + 86_400_000), zoneName: 'UTC', calendarLabel: '2026-12-19' } });
    const environmentDay = await prisma.environmentDay.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, learningDayId: day.id, goalTarget: 5, distinctPracticedCount: 1, xpTotal: 5 } });
    const acceptedSession = await prisma.studySession.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, originSessionId: user.actor.sessionId!, contextVersion: 1n, mode: 'QUIZ', sourceKind: 'ALL', status: 'COMPLETED' } });
    const accepted = await prisma.studyQuestion.create({ data: { environmentId: user.environmentId, sessionId: acceptedSession.id, vocabularyItemId: user.itemId, itemMaterialVersion: 1, sequence: 1, front: 'cup', back: 'cốc', exampleTarget: 'A cup.', status: 'ANSWERED', quizDirection: 'TERM_TO_MEANING' } });
    const option = await prisma.studyOption.create({ data: { environmentId: user.environmentId, questionId: accepted.id, sourceItemId: user.itemId, sourceMaterialVersion: 1, position: 0, text: 'cốc', isCorrect: true } });
    const assessment = await prisma.studyAssessment.create({ data: { questionId: accepted.id, accountId: user.actor.accountId, environmentId: user.environmentId, learningDayId: day.id, originalSequence: 1n, effectiveKind: 'POSITIVE', selectedOptionId: option.id } });
    await prisma.dailyItemCredit.create({ data: { environmentDayId: environmentDay.id, environmentId: user.environmentId, vocabularyItemId: user.itemId, sourceAssessmentId: assessment.id, xpAwarded: 5 } });
    const pendingSession = await prisma.studySession.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, originSessionId: user.actor.sessionId!, contextVersion: 1n, mode: 'FLASHCARD', sourceKind: 'ALL', status: 'ACTIVE' } });
    const pending = await prisma.studyQuestion.create({ data: { environmentId: user.environmentId, sessionId: pendingSession.id, vocabularyItemId: user.itemId, itemMaterialVersion: 1, sequence: 1, front: 'cup', back: 'cốc' } });
    await items.delete(user.actor, user.itemId, 1n, 1);
    expect(await prisma.vocabularyItem.findUnique({ where: { id: user.itemId } })).toBeNull();
    expect(await prisma.studyQuestion.findUniqueOrThrow({ where: { id: accepted.id } })).toMatchObject({ front: '', back: '', status: 'ANSWERED' });
    expect(await prisma.studyQuestion.findUniqueOrThrow({ where: { id: pending.id } })).toMatchObject({ front: '', back: '', status: 'INVALID' });
    expect(await prisma.studyOption.findUniqueOrThrow({ where: { id: option.id } })).toMatchObject({ text: '' });
    expect(await prisma.studyAssessment.count({ where: { id: assessment.id } })).toBe(1);
    expect(await prisma.dailyItemCredit.count({ where: { sourceAssessmentId: assessment.id } })).toBe(1);
    expect(await prisma.environmentDay.findUniqueOrThrow({ where: { id: environmentDay.id } })).toMatchObject({ distinctPracticedCount: 1, xpTotal: 5 });
  });

  it('preserves audio and mastery on a normalized no-op; requires exact duplicate review for changed content', async () => {
    const user = await owner();
    await prisma.vocabularyItem.update({ where: { id: user.itemId }, data: { audioObjectKey: 'local-audio', audioContentVersion: 1 } });
    await prisma.vocabularyProgress.create({ data: { vocabularyItemId: user.itemId, environmentId: user.environmentId, materialVersion: 1, status: 'MASTERED', nextDueOrdinal: 999999n } });
    const noop = await items.edit(user.actor, user.itemId, 1n, 1, { term: ' cup ' });
    expect(noop).toMatchObject({ contentVersion: 1, materialVersion: 1, status: 'MASTERED' });
    expect(await prisma.vocabularyItem.findUniqueOrThrow({ where: { id: user.itemId } })).toMatchObject({ audioObjectKey: 'local-audio', audioContentVersion: 1 });
    const collision = await prisma.vocabularyItem.create({ data: { accountId: user.actor.accountId, environmentId: user.environmentId, term: 'mug', termKey: 'mug', meaningVi: 'cốc', exampleTarget: 'A mug.', exampleVi: 'Một cái cốc.' } });
    await expect(items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'CREATE_NEW', reviewedCandidates: [] })).rejects.toMatchObject({ code: 'DUPLICATE_REVIEW_REQUIRED' });
    expect((await prisma.vocabularyItem.findUniqueOrThrow({ where: { id: user.itemId } })).contentVersion).toBe(1);
    expect(await items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'DISTINCT_SENSE', reviewedCandidates: [{ id: collision.id, version: 1 }] }))
      .toMatchObject({ term: 'mug', contentVersion: 2, status: 'NEEDS_REVIEW' });
  });

  it('serializes simultaneous edits so only one old version can win', async () => {
    const user = await owner();
    const results = await Promise.allSettled([
      items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'CREATE_NEW', reviewedCandidates: [] }),
      items.edit(user.actor, user.itemId, 1n, 1, { term: 'bowl' }, { decision: 'CREATE_NEW', reviewedCandidates: [] }),
    ]);
    expect(results.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(results.filter((result) => result.status === 'rejected')).toHaveLength(1);
    expect((results.find((result) => result.status === 'rejected') as PromiseRejectedResult).reason).toMatchObject({ code: 'VERSION_CONFLICT' });
    expect((await prisma.vocabularyItem.findUniqueOrThrow({ where: { id: user.itemId } })).contentVersion).toBe(2);
  });

  it('generates version-bound fixture audio, then rejects stale playback after a material edit', async () => {
    const user = await owner();
    const store = new LocalAudioStore();
    const environments = new EnvironmentService(prisma, new AccountAccessService());
    const pronunciations = new PronunciationService(prisma, environments, store);
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    const worker = new PronunciationWorker(prisma, environments, new FixtureTtsAdapter(new Map([[JSON.stringify(['VOCABULARY_ITEM', user.itemId, 'EN', 'cup', null, 1]), wav]])), store);
    expect(await pronunciations.read(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'UNAVAILABLE' });
    expect(await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'PROCESSING' });
    expect(await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'PROCESSING' });
    expect(await prisma.durableJob.count({ where: { jobKind: 'PRONUNCIATION_GENERATE', sourceRef: user.itemId } })).toBe(1);
    await worker.tick();
    const available = await pronunciations.read(user.actor, { itemId: user.itemId }, 1, 1n);
    expect(available).toMatchObject({ status: 'AVAILABLE', contentVersion: 1 });
    expect(available.playbackUrl).toContain('/api/v1/pronunciations/audio?');
    expect(await pronunciations.audio(user.actor, { itemId: user.itemId }, 1, 1n)).toEqual(wav);
    await items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'CREATE_NEW', reviewedCandidates: [] });
    await expect(pronunciations.audio(user.actor, { itemId: user.itemId }, 1, 1n)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await pronunciations.read(user.actor, { itemId: user.itemId }, 2, 1n)).toMatchObject({ status: 'UNAVAILABLE' });
  });

  it('keeps valid text when the local TTS fixture is unavailable and rejects unowned or stale requests', async () => {
    const user = await owner(); const other = await owner();
    const store = new LocalAudioStore();
    const environments = new EnvironmentService(prisma, new AccountAccessService());
    const pronunciations = new PronunciationService(prisma, environments, store);
    const worker = new PronunciationWorker(prisma, environments, new FixtureTtsAdapter(), store);
    await expect(pronunciations.request(other.actor, { itemId: user.itemId }, 1, 1n)).rejects.toMatchObject({ code: 'ITEM_UNAVAILABLE' });
    await expect(pronunciations.request(user.actor, { itemId: user.itemId, draftId: randomUUID() }, 1, 1n)).rejects.toMatchObject({ code: 'TARGET_INVALID' });
    await expect(pronunciations.request(user.actor, { itemId: user.itemId }, 2, 1n)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n);
    await worker.tick();
    expect(await pronunciations.read(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'FAILED', failureCode: 'TTS_UNAVAILABLE' });
    expect(await items.read(user.actor, user.itemId, 1n)).toMatchObject({ term: 'cup', contentVersion: 1 });
    expect(await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'PROCESSING' });
    await worker.tick();
    expect(await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n)).toMatchObject({ status: 'FAILED' });
    expect((await prisma.durableJob.findFirstOrThrow({ where: { jobKind: 'PRONUNCIATION_GENERATE', sourceRef: user.itemId } })).attemptCount).toBe(2);
  });

  it('binds draft audio to the original session and current content version', async () => {
    const user = await owner();
    const other = await owner();
    const draft = await prisma.vocabularyDraft.create({ data: {
      accountId: user.actor.accountId, environmentId: user.environmentId, originSessionId: user.actor.sessionId!, contextVersion: 1n,
      languageCode: 'EN', sourceRequestRef: randomUUID(), sourceCandidateRef: randomUUID(), sourceLabel: 'cup',
      boxX1: 0.1, boxY1: 0.1, boxX2: 0.5, boxY2: 0.5, status: 'READY',
      term: 'cup', termKey: 'cup', meaningVi: 'cốc', exampleTarget: 'A cup.', exampleVi: 'Một cái cốc.',
    } });
    const store = new LocalAudioStore();
    const environments = new EnvironmentService(prisma, new AccountAccessService());
    const pronunciations = new PronunciationService(prisma, environments, store);
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    const worker = new PronunciationWorker(prisma, environments, new FixtureTtsAdapter(new Map([[JSON.stringify(['VOCABULARY_DRAFT', draft.id, 'EN', 'cup', null, 1]), wav]])), store);
    await expect(pronunciations.read(other.actor, { draftId: draft.id }, 1, 1n)).rejects.toMatchObject({ code: 'DRAFT_UNAVAILABLE' });
    const foreignSession = { ...user.actor, sessionId: other.actor.sessionId };
    await expect(pronunciations.read(foreignSession, { draftId: draft.id }, 1, 1n)).rejects.toMatchObject({ code: 'DRAFT_UNAVAILABLE' });
    await pronunciations.request(user.actor, { draftId: draft.id }, 1, 1n);
    await worker.tick();
    expect(await pronunciations.read(user.actor, { draftId: draft.id }, 1, 1n)).toMatchObject({ status: 'AVAILABLE' });
    await prisma.vocabularyDraft.update({ where: { id: draft.id }, data: { contentVersion: 2, audioContentVersion: null } });
    await expect(pronunciations.audio(user.actor, { draftId: draft.id }, 1, 1n)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(await pronunciations.read(user.actor, { draftId: draft.id }, 2, 1n)).toMatchObject({ status: 'UNAVAILABLE' });
  });

  it('discards a late TTS result after the saved text changes', async () => {
    const user = await owner();
    const store = new LocalAudioStore();
    const environments = new EnvironmentService(prisma, new AccountAccessService());
    const pronunciations = new PronunciationService(prisma, environments, store);
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    let signalStart!: () => void;
    let releaseAudio!: (value: Buffer) => void;
    const started = new Promise<void>((resolve) => { signalStart = resolve; });
    const delayed = new Promise<Buffer>((resolve) => { releaseAudio = resolve; });
    const worker = new PronunciationWorker(prisma, environments, { synthesize: async () => { signalStart(); return delayed; } }, store);
    await pronunciations.request(user.actor, { itemId: user.itemId }, 1, 1n);
    const processing = worker.tick();
    await started;
    await items.edit(user.actor, user.itemId, 1n, 1, { term: 'mug' }, { decision: 'CREATE_NEW', reviewedCandidates: [] });
    releaseAudio(wav);
    await processing;
    await expect(pronunciations.audio(user.actor, { itemId: user.itemId }, 1, 1n)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect((await prisma.vocabularyItem.findUniqueOrThrow({ where: { id: user.itemId } })).audioObjectKey).toBeNull();
    expect(await pronunciations.read(user.actor, { itemId: user.itemId }, 2, 1n)).toMatchObject({ status: 'UNAVAILABLE' });
  });
});
