import { randomUUID } from 'node:crypto';
import sharp from 'sharp';
import { Test } from '@nestjs/testing';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { configureHttp } from '../src/platform/http/configure-http';
import {
  AUTH_MAIL,
  AUTH_SCREEN,
} from '../src/modules/identity-access/identity-access.module';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { CameraMediaStore } from '../src/modules/camera/camera-media.store';
import { CameraWorker } from '../src/modules/camera/camera.worker';
import { OBJECT_DETECTION_PORT } from '../src/modules/camera/ai-ports';
import { VOCABULARY_GENERATION_PORT, FixtureVocabularyGenerationAdapter } from '../src/modules/vocabulary/generation.port';
import { VocabularyWorker } from '../src/modules/vocabulary/vocabulary.worker';
import { PronunciationWorker } from '../src/modules/vocabulary/pronunciation.worker';
import { FixtureTtsAdapter, TTS_PORT } from '../src/modules/vocabulary/tts.port';
import type { VocabularyContent } from '../src/modules/vocabulary/domain/vocabulary-content';
import { PracticeProgressService } from '../src/modules/progress/practice-progress.service';
import { PROGRESS_CLOCK } from '../src/modules/progress/learning-calendar.service';

describe('Authentication HTTP slice', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  const sent: { email: string; code: string }[] = [];
  const emails: string[] = [];
  let logicalNow: Date | null = null;
  const vocabularyFixtures = new Map<string, VocabularyContent>();
  const ttsFixtures = new Map<string, Buffer>();

  beforeAll(async () => {
    const module = await Test.createTestingModule({ imports: [AppModule] })
      .overrideProvider(AUTH_MAIL)
      .useValue({
        sendInitialCode: async (email: string, code: string) => {
          sent.push({ email, code });
        },
      })
      .overrideProvider(AUTH_SCREEN)
      .useValue({ isCompromised: async () => false })
      .overrideProvider(PROGRESS_CLOCK)
      .useValue(() => logicalNow ?? new Date())
      .overrideProvider(OBJECT_DETECTION_PORT)
      .useValue({ detect: async () => [
        { instanceId: 'block-1', label: 'red block', box: { x1: 0.1, y1: 0.1, x2: 0.3, y2: 0.8 }, uncertainty: 'LOW' },
        { instanceId: 'block-2', label: 'red block', box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.8 }, uncertainty: 'LOW' },
      ] })
      .overrideProvider(VOCABULARY_GENERATION_PORT)
      .useValue(new FixtureVocabularyGenerationAdapter(vocabularyFixtures))
      .overrideProvider(TTS_PORT)
      .useValue(new FixtureTtsAdapter(ttsFixtures))
      .compile();
    app = module.createNestApplication();
    configureHttp(app);
    await app.init();
    prisma = app.get(PrismaService);
  });

  afterAll(async () => {
    for (const emailKey of emails) {
      const claim = await prisma.emailClaim.findUnique({ where: { emailKey } });
      await prisma.emailClaim.deleteMany({ where: { emailKey } });
      const attempts = await prisma.registrationAttempt.findMany({
        where: { emailKey },
      });
      for (const item of attempts) {
        await prisma.otpChallenge.deleteMany({ where: { flowId: item.id } });
        await prisma.verificationProof.deleteMany({
          where: { flowId: item.id },
        });
        await prisma.registrationPolicyAction.deleteMany({
          where: { registrationId: item.id },
        });
      }
      await prisma.registrationAttempt.deleteMany({ where: { emailKey } });
      await prisma.otpRateState.deleteMany({ where: { emailKey } });
      if (claim?.accountId) {
        await prisma.notificationInbox.deleteMany({ where: { recipientAccountId: claim.accountId } });
        await prisma.notificationPreference.deleteMany({ where: { accountId: claim.accountId } });
        await prisma.accountBlock.deleteMany({ where: { OR: [{ blockerAccountId: claim.accountId }, { blockedAccountId: claim.accountId }] } });
        await prisma.profilePolicyAction.deleteMany({ where: { accountId: claim.accountId } });
        const captures = await prisma.cameraRequest.findMany({ where: { accountId: claim.accountId } });
        const drafts = await prisma.vocabularyDraft.findMany({ where: { accountId: claim.accountId }, select: { id: true } });
        const assets = await prisma.cameraMedia.findMany({ where: { requestId: { in: captures.map((item) => item.id) } } });
        for (const asset of assets) await app.get(CameraMediaStore).remove(asset.privateObjectKey);
        await prisma.durableJob.deleteMany({ where: { sourceRef: { in: [...captures.map((item) => item.id), ...drafts.map((item) => item.id)] } } });
        await prisma.detectionCandidate.deleteMany({ where: { requestId: { in: captures.map((item) => item.id) } } });
        await prisma.cameraMedia.deleteMany({ where: { requestId: { in: captures.map((item) => item.id) } } });
        await prisma.cameraRequest.deleteMany({ where: { accountId: claim.accountId } });
        await prisma.dailyItemCredit.deleteMany({
          where: { environmentDay: { accountId: claim.accountId } },
        });
        await prisma.vocabularyProgress.deleteMany({
          where: { environment: { accountId: claim.accountId } },
        });
        await prisma.studyAssessment.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.environmentDay.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.studyOption.deleteMany({
          where: { question: { session: { accountId: claim.accountId } } },
        });
        await prisma.studyQuestion.deleteMany({
          where: { session: { accountId: claim.accountId } },
        });
        await prisma.studySession.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.collectionMembership.deleteMany({
          where: { collection: { accountId: claim.accountId } },
        });
        await prisma.collection.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.vocabularyItem.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.vocabularyDraft.deleteMany({ where: { accountId: claim.accountId } });
        await prisma.operationReceipt.deleteMany({
          where: { scopeId: claim.accountId },
        });
        await prisma.environmentGoal.deleteMany({
          where: { environment: { accountId: claim.accountId } },
        });
        await prisma.activeEnvironment.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.learningDay.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.learningCalendar.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.learningEnvironment.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.reauthGrant.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.authSession.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.passwordCredential.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.profileNameRevision.deleteMany({ where: { accountId: claim.accountId } });
        await prisma.profile.deleteMany({ where: { accountId: claim.accountId } });
        await prisma.account.deleteMany({ where: { id: claim.accountId } });
      }
    }
    await app?.close();
  }, 60_000);

  async function registeredSession() {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const password = 'A long safe password 2026!';
    const policy = {
      termsVersion: 'dev-terms-v1',
      privacyVersion: 'dev-privacy-v1',
      termsAccepted: true,
      privacyAcknowledged: true,
    };
    const started = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send({ email, displayName: 'Learner', password, ...policy })
      .expect(202);
    const { attemptId, flowSecret } = started.body;
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/verification-requests`)
      .send({ flowSecret })
      .expect(202);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/email-verifications`)
      .send({ flowSecret, code: sent.at(-1)?.code })
      .expect(200);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/completion`)
      .send({ flowSecret, ...policy })
      .expect(201);
    const login = await request(app.getHttpServer())
      .post('/api/v1/sessions')
      .send({ email, password, rememberMe: false })
      .expect(201);
    return login.body.token as string;
  }

  it('keeps Profile revision and age declaration private without granting Community access', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const session = await request(app.getHttpServer()).get('/api/v1/me/session').set(headers).expect(200);
    expect(await prisma.profile.count({ where: { accountId: session.body.accountId } })).toBe(1);
    const initial = await request(app.getHttpServer()).get('/api/v1/me/profile').set(headers).expect(200);
    expect(initial.body).toMatchObject({ displayName: 'Learner', ageEligibility: 'UNKNOWN', communityEligible: false, totalXp: 0, totalSavedWords: 0 });
    await request(app.getHttpServer()).post('/api/v1/me/profile/name-revisions').set(headers).send({ name: 'No version' }).expect(428);
    await request(app.getHttpServer()).post('/api/v1/me/profile/name-revisions')
      .set(headers).set('If-Match', initial.headers.etag).send({ name: '\u200b' }).expect(400);
    const revision = await request(app.getHttpServer()).post('/api/v1/me/profile/name-revisions')
      .set(headers).set('If-Match', initial.headers.etag).send({ name: 'New Learner' }).expect(202);
    expect(revision.body).toMatchObject({ proposedName: 'New Learner', status: 'PENDING', profileVersion: 2 });
    const afterName = await request(app.getHttpServer()).get('/api/v1/me/profile').set(headers).expect(200);
    expect(afterName.body).toMatchObject({ displayName: 'Learner', pendingNameRevision: { proposedName: 'New Learner' } });
    await request(app.getHttpServer()).post('/api/v1/me/profile/name-revisions')
      .set(headers).set('If-Match', initial.headers.etag).send({ name: 'Stale' }).expect(412);
    const age = await request(app.getHttpServer()).post('/api/v1/me/age-declarations')
      .set(headers).set('If-Match', afterName.headers.etag).send({ declaration: 'UNDER_18' }).expect(200);
    expect(age.body).toMatchObject({ ageEligibility: 'UNDER_18', communityEligible: false, version: 3 });
    await request(app.getHttpServer()).post('/api/v1/me/age-declarations')
      .set(headers).set('If-Match', afterName.headers.etag).send({ declaration: 'UNDER_18' }).expect(412);
    await request(app.getHttpServer()).post('/api/v1/me/age-declarations')
      .set(headers).set('If-Match', '"profile-3"').send({ declaration: 'DECLARED_ADULT' }).expect(409);
    await request(app.getHttpServer()).get(`/api/v1/community/profiles/${session.body.accountId}`).set(headers).expect(404);
    await request(app.getHttpServer()).get('/api/v1/me/profile').expect(401);
  });

  it('reads and updates account-wide optional notification preferences with a strong version', async () => {
    const token = await registeredSession(); const headers = { Authorization: `Bearer ${token}` };
    await request(app.getHttpServer()).get('/api/v1/me/notification-preferences').expect(401);
    const initial = await request(app.getHttpServer()).get('/api/v1/me/notification-preferences').set(headers).expect(200);
    expect(initial.body).toEqual({ learningEnabled: false, communityEnabled: false, version: 0 });
    await request(app.getHttpServer()).patch('/api/v1/me/notification-preferences').set(headers).send({ learningEnabled: true }).expect(428);
    await request(app.getHttpServer()).patch('/api/v1/me/notification-preferences').set(headers).set('If-Match', initial.headers.etag)
      .send({ securityEnabled: false }).expect(400);
    const changed = await request(app.getHttpServer()).patch('/api/v1/me/notification-preferences').set(headers)
      .set('If-Match', initial.headers.etag).send({ learningEnabled: true }).expect(200);
    expect(changed.body).toEqual({ learningEnabled: true, communityEnabled: false, version: 1 });
    await request(app.getHttpServer()).patch('/api/v1/me/notification-preferences').set(headers).set('If-Match', initial.headers.etag)
      .send({ communityEnabled: true }).expect(412);
    const finalState = await request(app.getHttpServer()).get('/api/v1/me/notification-preferences').set(headers).expect(200);
    expect(finalState.body).toEqual(changed.body);
    await request(app.getHttpServer()).get('/api/v1/me/notifications').set(headers).expect(404);
    await request(app.getHttpServer()).get('/api/v1/me/notifications/unread-count').set(headers).expect(404);
    await request(app.getHttpServer()).put(`/api/v1/me/notifications/${randomUUID()}/read`).set(headers).expect(404);
    await request(app.getHttpServer()).post('/api/v1/me/notifications/read-all').set(headers).send({}).expect(404);
  });

  it('manages account-wide blocks with the real session and relation version while UGC stays closed', async () => {
    const firstToken = await registeredSession(); const secondToken = await registeredSession();
    const first = { Authorization: `Bearer ${firstToken}` }, second = { Authorization: `Bearer ${secondToken}` };
    const firstId = (await request(app.getHttpServer()).get('/api/v1/me/session').set(first).expect(200)).body.accountId as string;
    const secondId = (await request(app.getHttpServer()).get('/api/v1/me/session').set(second).expect(200)).body.accountId as string;
    await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${secondId}`).set(first).expect(428);
    await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${secondId}`).set(first).set('If-Match', '"block-0"').send({ hidden: true }).expect(400);
    await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${firstId}`).set(first).set('If-Match', '"block-0"').expect(400);
    await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${firstId.toUpperCase()}`).set(first).set('If-Match', '"block-0"').expect(400);
    const blocked = await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${secondId}`).set(first).set('If-Match', '"block-0"').expect(200);
    expect(blocked.body).toMatchObject({ accountId: secondId, active: true, version: 1 });
    const own = await request(app.getHttpServer()).get(`/api/v1/me/blocked-accounts?accountId=${secondId}`).set(first).expect(200);
    expect(own.body.items).toMatchObject([{ accountId: secondId, active: true, version: 1 }]);
    await request(app.getHttpServer()).get(`/api/v1/me/blocked-accounts?accountId=${secondId}&cursor=${firstId}`).set(first).expect(400);
    const other = await request(app.getHttpServer()).get(`/api/v1/me/blocked-accounts?accountId=${firstId}`).set(second).expect(200);
    expect(other.body.items).toEqual([{ accountId: firstId, active: false, version: 0 }]);
    await request(app.getHttpServer()).delete(`/api/v1/me/blocked-accounts/${secondId}`).set(first).set('If-Match', '"block-0"').expect(412);
    await request(app.getHttpServer()).delete(`/api/v1/me/blocked-accounts/${secondId}`).set(first).set('If-Match', '"block-1"').expect(204);
    await request(app.getHttpServer()).put(`/api/v1/me/blocked-accounts/${secondId}`).set(first).set('If-Match', '"block-1"').expect(412);
    await request(app.getHttpServer()).get('/api/v1/environments/00000000-0000-4000-8000-000000000001/community/feed').set(first).expect(404);
    await request(app.getHttpServer()).get('/api/v1/community/posts/00000000-0000-4000-8000-000000000001').set(first).expect(404);
    await request(app.getHttpServer()).get('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/comments').set(first).expect(404);
    await request(app.getHttpServer()).put('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/like').set(first).send({}).expect(404);
    await request(app.getHttpServer()).delete('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/like').set(first).expect(404);
    await request(app.getHttpServer()).put('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/bookmark').set(first).send({}).expect(404);
    await request(app.getHttpServer()).delete('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/bookmark').set(first).expect(404);
    await request(app.getHttpServer()).post('/api/v1/community/reports').set(first).send({}).expect(404);
    await request(app.getHttpServer()).get('/api/v1/me/moderation-cases').set(first).expect(404);
    await request(app.getHttpServer()).post('/api/v1/moderation-cases/00000000-0000-4000-8000-000000000001/decisions').set(first).send({}).expect(404);
    await request(app.getHttpServer()).get('/api/v1/me/blocked-accounts').expect(401);
  });

  it('protects Camera C01/C02 with a real opaque session, exact owner and active context', async () => {
    const token = await registeredSession();
    const otherToken = await registeredSession();
    const created = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const path = `/api/v1/environments/${created.body.id}/camera-requests`;
    const image = await sharp(Buffer.from('<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/><rect x="60" y="5" width="20" height="35" fill="red"/></svg>')).png().toBuffer();
    const upload = (bearer: string, bytes: Buffer, choice = 'true') => request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${bearer}`)
      .set('X-Environment-Context-Version', '1')
      .set('Idempotency-Key', randomUUID())
      .field('cloudPurposeAccepted', choice)
      .attach('image', bytes, { filename: 'capture.png', contentType: 'image/png' });
    await upload(token, image, 'false').expect(400);
    await upload(token, Buffer.from('malformed')).expect(400);
    const oversized = await upload(token, Buffer.alloc(8 * 1024 * 1024 + 1)).expect(413);
    expect(oversized.body.code).toBe('PAYLOAD_TOO_LARGE');
    await upload(otherToken, image).expect(409);
    const accepted = await upload(token, image).expect(202);
    expect(accepted.headers.location).toBe(`/api/v1/camera-requests/${accepted.body.requestId}`);
    expect(accepted.body).toMatchObject({ status: 'PENDING', width: 100, height: 50 });
    expect(accepted.body).not.toHaveProperty('imageKey');
    expect(accepted.body).not.toHaveProperty('accountId');
    await request(app.getHttpServer()).get(accepted.headers.location).expect(401);
    await request(app.getHttpServer()).get(accepted.headers.location)
      .set('Authorization', `Bearer ${otherToken}`)
      .set('X-Environment-Context-Version', '1').expect(404);
    await app.get(CameraWorker).tick();
    const detected = await request(app.getHttpServer()).get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1').expect(200);
    expect(detected.body.candidates).toHaveLength(2);
    const selected = await request(app.getHttpServer())
      .post(`/api/v1/camera-requests/${accepted.body.requestId}/selections`)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .send({ candidateId: detected.body.candidates[1].candidateId, expectedVersion: detected.body.version })
      .expect(201);
    expect(selected.body.candidateId).toBe(detected.body.candidates[1].candidateId);
    const selectedState = await request(app.getHttpServer()).get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1').expect(200);
    await request(app.getHttpServer()).delete(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .send({ expectedVersion: selectedState.body.version }).expect(204);
    await app.get(CameraWorker).cleanup();
    await request(app.getHttpServer()).delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`).expect(204);
    await request(app.getHttpServer()).get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1').expect(401);
  });

  it('serves V01–V05 with fixture generation, review, atomic save and Library visibility', async () => {
    const token = await registeredSession();
    const env = await request(app.getHttpServer()).post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`).set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' }).expect(201);
    const headers = { Authorization: `Bearer ${token}`, 'X-Environment-Context-Version': '1' };
    const image = await sharp(Buffer.from('<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/></svg>')).png().toBuffer();
    const capture = await request(app.getHttpServer()).post(`/api/v1/environments/${env.body.id}/camera-requests`)
      .set(headers).set('Idempotency-Key', randomUUID()).field('cloudPurposeAccepted', 'true')
      .attach('image', image, { filename: 'capture.png', contentType: 'image/png' }).expect(202);
    await app.get(CameraWorker).tick();
    const detected = await request(app.getHttpServer()).get(`/api/v1/camera-requests/${capture.body.requestId}`).set(headers).expect(200);
    const candidateId = detected.body.candidates[0].candidateId as string;
    await request(app.getHttpServer()).post(`/api/v1/camera-requests/${capture.body.requestId}/selections`)
      .set(headers).send({ candidateId, expectedVersion: detected.body.version }).expect(201);
    vocabularyFixtures.set(`EN:${candidateId}`, { term: 'cup', meaningVi: 'cốc', exampleTarget: 'This is a cup.', exampleVi: 'Đây là một cái cốc.', contentVersion: 1 });
    const draftPath = `/api/v1/camera-requests/${capture.body.requestId}/candidates/${candidateId}/drafts`;
    await request(app.getHttpServer()).post(draftPath).expect(401);
    await request(app.getHttpServer()).post(`/api/v1/camera-requests/${capture.body.requestId}/candidates/${randomUUID()}/drafts`)
      .set(headers).expect(400);
    const created = await request(app.getHttpServer()).post(draftPath).set(headers).expect(202);
    await app.get(VocabularyWorker).tick();
    const path = `/api/v1/vocabulary-drafts/${created.body.draftId}`;
    const ready = await request(app.getHttpServer()).get(path).set(headers).expect(200);
    expect(ready.body).toMatchObject({ status: 'READY', sourceCandidateId: candidateId, content: { term: 'cup' }, duplicateCandidates: [] });
    const edited = await request(app.getHttpServer()).patch(path).set(headers)
      .send({ expectedVersion: ready.body.version, meaningVi: 'cái cốc' }).expect(200);
    const draftAudio = { draftId: ready.body.draftId, contentVersion: edited.body.content.contentVersion };
    await request(app.getHttpServer()).get('/api/v1/pronunciations').set(headers).query(draftAudio).expect(200, {
      status: 'UNAVAILABLE', contentVersion: draftAudio.contentVersion, playbackUrl: null, failureCode: null,
    });
    const requestedAudio = await request(app.getHttpServer()).post('/api/v1/pronunciation-requests').set(headers).send(draftAudio).expect(202);
    expect(requestedAudio.headers.location).toContain('/api/v1/pronunciations?');
    await app.get(PronunciationWorker).tick();
    expect((await request(app.getHttpServer()).get('/api/v1/pronunciations').set(headers).query(draftAudio).expect(200)).body.status).toBe('FAILED');
    const collection = await request(app.getHttpServer()).post(`/api/v1/environments/${env.body.id}/collections`)
      .set(headers).send({ name: 'Objects' }).expect(201);
    const intent = { expectedVersion: edited.body.version, sourceRequestId: capture.body.requestId, sourceCandidateId: candidateId,
      duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] }, collectionIds: [collection.body.id] };
    const key = randomUUID();
    const saved = await request(app.getHttpServer()).post(`${path}/save`).set(headers).set('Idempotency-Key', key).send(intent).expect(201);
    expect(saved.body).toMatchObject({ replayed: false, term: 'cup', meaningVi: 'cái cốc', environmentId: env.body.id });
    const replay = await request(app.getHttpServer()).post(`${path}/save`).set(headers).set('Idempotency-Key', key).send(intent).expect(200);
    expect(replay.body.itemId).toBe(saved.body.itemId);
    const library = await request(app.getHttpServer()).get(`/api/v1/environments/${env.body.id}/vocabulary`)
      .set(headers).expect(200);
    expect(library.body.items.some((item: { id: string }) => item.id === saved.body.itemId)).toBe(true);
    const itemPath = `/api/v1/vocabulary-items/${saved.body.itemId}`;
    const detail = await request(app.getHttpServer()).get(itemPath).set(headers).expect(200);
    expect(detail.body).toMatchObject({ term: 'cup', status: 'NOT_STUDIED', contentVersion: 2 });
    const itemAudio = { itemId: saved.body.itemId, contentVersion: 2 };
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    ttsFixtures.set('EN:cup:', wav);
    await request(app.getHttpServer()).post('/api/v1/pronunciation-requests').set(headers).send(itemAudio).expect(202);
    await app.get(PronunciationWorker).tick();
    let availableAudio = await request(app.getHttpServer()).get('/api/v1/pronunciations').set(headers).query(itemAudio).expect(200);
    const audioDeadline = Date.now() + 3_000;
    while (availableAudio.body.status === 'PROCESSING' && Date.now() < audioDeadline) {
      await new Promise((resolve) => setTimeout(resolve, 50));
      availableAudio = await request(app.getHttpServer()).get('/api/v1/pronunciations').set(headers).query(itemAudio).expect(200);
    }
    expect(availableAudio.body.status).toBe('AVAILABLE');
    await request(app.getHttpServer()).get(availableAudio.body.playbackUrl).expect(401);
    const playback = await request(app.getHttpServer()).get(availableAudio.body.playbackUrl).set(headers).expect(200);
    expect(playback.headers['content-type']).toContain('audio/wav');
    expect(playback.body).toEqual(wav);
    const studyPath = `/api/v1/environments/${env.body.id}/study-sessions`;
    const studied = await request(app.getHttpServer()).post(studyPath).set(headers).set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' }).expect(201);
    const acceptedQuestion = studied.body.questions[0].id as string;
    await request(app.getHttpServer()).post(`/api/v1/study-sessions/${studied.body.id}/questions/${acceptedQuestion}/reveal`)
      .set(headers).send({ expectedVersion: 1 }).expect(200);
    const acceptedAssessment = await request(app.getHttpServer()).put(`/api/v1/study-sessions/${studied.body.id}/questions/${acceptedQuestion}/assessment`)
      .set(headers).send({ rating: 'REMEMBERED', expectedVersion: 1 }).expect(200);
    const pendingStudy = await request(app.getHttpServer()).post(studyPath).set(headers).set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' }).expect(201);
    const creditBeforeEdit = (await request(app.getHttpServer()).get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`).expect(200)).body[0].progress;
    const revised = await request(app.getHttpServer()).patch(itemPath).set(headers).set('If-Match', detail.headers.etag)
      .send({ term: 'mug', duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] } }).expect(200);
    expect(revised.body).toMatchObject({ term: 'mug', materialVersion: 2, status: 'NEEDS_REVIEW' });
    const invalidatedStudy = await request(app.getHttpServer()).get(`/api/v1/study-sessions/${pendingStudy.body.id}`).set(headers).expect(200);
    expect(invalidatedStudy.body.questions[0].status).toBe('INVALID');
    const historyAfterEdit = await request(app.getHttpServer()).get(`/api/v1/environments/${env.body.id}/practice-history`).set(headers).expect(200);
    expect(historyAfterEdit.body.items).toHaveLength(1);
    expect(historyAfterEdit.body.items[0].assessmentId).toBe(acceptedAssessment.body.assessmentId);
    const creditAfterEdit = (await request(app.getHttpServer()).get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`).expect(200)).body[0].progress;
    expect(creditAfterEdit).toMatchObject({ distinctItemsToday: creditBeforeEdit.distinctItemsToday, xpToday: creditBeforeEdit.xpToday });
    const privateProfile = await request(app.getHttpServer()).get('/api/v1/me/profile').set(headers).expect(200);
    expect(privateProfile.body).toMatchObject({ totalXp: 5, totalSavedWords: 1,
      environments: [{ id: env.body.id, language: 'EN', xp: 5, savedWords: 1 }] });
    await request(app.getHttpServer()).get('/api/v1/pronunciations').set(headers)
      .query({ itemId: saved.body.itemId, contentVersion: 2 }).expect(409);
    await request(app.getHttpServer()).get(availableAudio.body.playbackUrl).set(headers).expect(409);
    await request(app.getHttpServer()).patch(itemPath).set(headers).send({ term: 'wrong' }).expect(428);
    await request(app.getHttpServer()).patch(itemPath).set(headers).set('If-Match', detail.headers.etag)
      .send({ term: 'bowl', duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] } }).expect(412);
    vocabularyFixtures.delete(`EN:${candidateId}`);
    ttsFixtures.delete('EN:cup:');
  });

  it('keeps E01 and E03/E04 scoped to the authenticated Account', async () => {
    const tokenA = await registeredSession();
    const tokenB = await registeredSession();
    const create = async (token: string, language: string) =>
      (
        await request(app.getHttpServer())
          .post('/api/v1/me/environments')
          .set('Authorization', `Bearer ${token}`)
          .set('Idempotency-Key', randomUUID())
          .send({
            language,
            goal: 5,
            confirmedLearningZone: 'Asia/Ho_Chi_Minh',
          })
          .expect(201)
      ).body;
    const own = await create(tokenA, 'EN');
    const foreign = await create(tokenB, 'JA');
    const listed = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${tokenA}`)
      .expect(200);
    expect(listed.body.map((item: { id: string }) => item.id)).toEqual([
      own.id,
    ]);
    await request(app.getHttpServer())
      .put('/api/v1/me/active-environment')
      .set('Authorization', `Bearer ${tokenA}`)
      .send({ environmentId: foreign.id, expectedContextVersion: '1' })
      .expect(404);
    await request(app.getHttpServer())
      .patch(`/api/v1/me/environments/${foreign.id}/goal`)
      .set('Authorization', `Bearer ${tokenA}`)
      .set('If-Match', '"goal-1"')
      .send({ goal: 10 })
      .expect(404);
  });

  it('creates and lists an owned Collection through the real session and current Environment context', async () => {
    const token = await registeredSession();
    const createdEnvironment = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const path = `/api/v1/environments/${createdEnvironment.body.id}/collections`;
    await request(app.getHttpServer())
      .post(path)
      .set('X-Environment-Context-Version', '1')
      .send({ name: '  Travel  ' })
      .expect(401);
    const created = await request(app.getHttpServer())
      .post(path)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .send({ name: '  Travel  ' })
      .expect(201);
    expect(created.body).toMatchObject({
      name: 'Travel',
      version: 1,
      itemCount: 0,
    });
    const listed = await request(app.getHttpServer())
      .get(path)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    expect(listed.body).toMatchObject({
      items: [expect.objectContaining({ id: created.body.id })],
      hasMore: false,
      nextCursor: null,
    });
  });

  it('browses saved fixtures and mutates owned Collection memberships with version checks', async () => {
    const token = await registeredSession();
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    const accountId = session.body.accountId as string;
    const environment = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'ZH', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const environmentId = environment.body.id as string;
    const items = [];
    for (const [term, reading, meaning] of [
      ['苹果', 'píngguǒ', 'táo'],
      ['香蕉', 'xiāngjiāo', 'chuối'],
      ['橘子', 'júzi', 'quýt'],
    ]) {
      items.push(
        await prisma.vocabularyItem.create({
          data: {
            accountId,
            environmentId,
            term,
            termKey: term,
            readingText: reading,
            readingKind: 'PINYIN',
            meaningVi: meaning,
            exampleTarget: `${term}。`,
            exampleVi: `${meaning}.`,
          },
        }),
      );
    }
    const headers = {
      Authorization: `Bearer ${token}`,
      'X-Environment-Context-Version': '1',
    };
    const vocabularyPath = `/api/v1/environments/${environmentId}/vocabulary`;
    const first = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ limit: 2, sort: 'oldest' })
      .expect(200);
    expect(first.body).toMatchObject({
      hasMore: true,
      items: expect.arrayContaining([
        expect.objectContaining({ term: '苹果' }),
      ]),
    });
    expect(first.body.items).toHaveLength(2);
    expect(first.body.items[0]).not.toHaveProperty('accountId');
    expect(first.body.items[0]).not.toHaveProperty('audioObjectKey');
    const second = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ limit: 2, sort: 'oldest', cursor: first.body.nextCursor })
      .expect(200);
    expect(second.body.items).toHaveLength(1);
    const search = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ q: 'píngguǒ' })
      .expect(200);
    expect(search.body.items.map((item: { id: string }) => item.id)).toEqual([
      items[0].id,
    ]);
    await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ q: 'banana', cursor: first.body.nextCursor })
      .expect(400);
    const group = await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/collections`)
      .set(headers)
      .send({ name: 'Fruit' })
      .expect(201);
    const collectionId = group.body.id as string;
    const renamed = await request(app.getHttpServer())
      .patch(`/api/v1/collections/${collectionId}`)
      .set(headers)
      .set('If-Match', '"collection-1"')
      .send({ name: '  Fruits  ' })
      .expect(200);
    expect(renamed.body).toMatchObject({ name: 'Fruits', version: 2 });
    await request(app.getHttpServer())
      .patch(`/api/v1/collections/${collectionId}`)
      .set(headers)
      .set('If-Match', '"collection-1"')
      .send({ name: 'Old' })
      .expect(409);
    const membershipPath = `/api/v1/environments/${environmentId}/collection-memberships`;
    const added = await request(app.getHttpServer())
      .post(membershipPath)
      .set(headers)
      .send({
        pairs: [
          { collectionId, itemId: items[0].id, expectedVersion: 2 },
          { collectionId, itemId: items[1].id, expectedVersion: 2 },
        ],
      })
      .expect(200);
    expect(added.body.collections[0]).toMatchObject({
      id: collectionId,
      version: 3,
      itemCount: 2,
    });
    expect(added.body.acceptedPairs).toHaveLength(2);
    const repeated = await request(app.getHttpServer())
      .post(membershipPath)
      .set(headers)
      .send({
        pairs: [{ collectionId, itemId: items[0].id, expectedVersion: 3 }],
      })
      .expect(200);
    expect(repeated.body.collections[0]).toMatchObject({
      version: 3,
      itemCount: 2,
    });
    await request(app.getHttpServer())
      .post(membershipPath)
      .set(headers)
      .send({
        pairs: [
          { collectionId, itemId: items[2].id, expectedVersion: 3 },
          { collectionId, itemId: randomUUID(), expectedVersion: 3 },
        ],
      })
      .expect(400);
    expect(
      await prisma.collectionMembership.count({ where: { collectionId } }),
    ).toBe(2);
    const filtered = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ collectionId })
      .expect(200);
    expect(filtered.body.items).toHaveLength(2);
    const combined = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({
        collectionId,
        q: 'g',
        status: 'NOT_STUDIED',
        reviewDue: 'false',
        limit: 1,
      })
      .expect(200);
    expect(combined.body.items).toHaveLength(1);
    expect(combined.body.hasMore).toBe(true);
    const combinedNext = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({
        collectionId,
        q: 'g',
        status: 'NOT_STUDIED',
        reviewDue: 'false',
        limit: 1,
        cursor: combined.body.nextCursor,
      })
      .expect(200);
    expect(combinedNext.body.items).toHaveLength(1);
    await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({
        collectionId,
        q: 'g',
        status: 'LEARNING',
        reviewDue: 'false',
        limit: 1,
        cursor: combined.body.nextCursor,
      })
      .expect(400);
    const study = await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/study-sessions`)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'COLLECTION', collectionId })
      .expect(201);
    expect(study.body.questions).toHaveLength(2);
    await request(app.getHttpServer())
      .delete(`/api/v1/collections/${collectionId}/items/${items[0].id}`)
      .set(headers)
      .set('If-Match', '"collection-3"')
      .expect(204);
    const changedStudy = await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${study.body.id}`)
      .set(headers)
      .expect(200);
    const skipped = changedStudy.body.questions.find(
      (question: { itemId: string }) => question.itemId === items[0].id,
    );
    const valid = changedStudy.body.questions.find(
      (question: { itemId: string }) => question.itemId === items[1].id,
    );
    expect(skipped.status).toBe('INVALID');
    expect(valid.status).toBe('FROZEN');
    await request(app.getHttpServer())
      .post(
        `/api/v1/study-sessions/${study.body.id}/questions/${valid.id}/reveal`,
      )
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${study.body.id}/questions/${valid.id}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(200);
    const completedStudy = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${study.body.id}/completion`)
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    expect(completedStudy.body).toMatchObject({
      assessedCount: 1,
      skippedCount: 1,
    });
    const after = await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .query({ collectionId })
      .expect(200);
    expect(after.body.items.map((item: { id: string }) => item.id)).toEqual([
      items[1].id,
    ]);
    const otherToken = await registeredSession();
    await request(app.getHttpServer())
      .patch(`/api/v1/collections/${collectionId}`)
      .set({
        Authorization: `Bearer ${otherToken}`,
        'X-Environment-Context-Version': '1',
      })
      .set('If-Match', '"collection-4"')
      .send({ name: 'Stolen' })
      .expect(404);
    await request(app.getHttpServer())
      .get(vocabularyPath)
      .set({
        Authorization: `Bearer ${otherToken}`,
        'X-Environment-Context-Version': '1',
      })
      .expect(409);
    const switched = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5 })
      .expect(201);
    await request(app.getHttpServer())
      .put('/api/v1/me/active-environment')
      .set('Authorization', `Bearer ${token}`)
      .send({ environmentId: switched.body.id, expectedContextVersion: '1' })
      .expect(200);
    await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .expect(409);
    await request(app.getHttpServer())
      .delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await request(app.getHttpServer())
      .get(vocabularyPath)
      .set(headers)
      .expect(401);
  });

  it('starts a bound Flashcard session and withholds its back until reveal', async () => {
    const token = await registeredSession();
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    const environment = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const environmentId = environment.body.id as string;
    const item = await prisma.vocabularyItem.create({
      data: {
        accountId: session.body.accountId,
        environmentId,
        term: 'apple',
        termKey: 'apple',
        meaningVi: 'táo',
        exampleTarget: 'An apple.',
        exampleVi: 'Một quả táo.',
      },
    });
    const path = `/api/v1/environments/${environmentId}/study-sessions`;
    const headers = {
      Authorization: `Bearer ${token}`,
      'X-Environment-Context-Version': '1',
    };
    await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'QUIZ', sourceKind: 'ALL' })
      .expect(404);
    const key = randomUUID();
    const started = await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', key)
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
      .expect(201);
    expect(started.body).toMatchObject({ mode: 'FLASHCARD', status: 'ACTIVE' });
    const same = await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', key)
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
      .expect(201);
    expect(same.body.id).toBe(started.body.id);
    const account = await prisma.account.findUniqueOrThrow({
      where: { id: session.body.accountId },
    });
    const otherLogin = await request(app.getHttpServer())
      .post('/api/v1/sessions')
      .send({
        email: account.contactEmail,
        password: 'A long safe password 2026!',
        rememberMe: false,
      })
      .expect(201);
    await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set({
        Authorization: `Bearer ${otherLogin.body.token}`,
        'X-Environment-Context-Version': '1',
      })
      .expect(404);
    const read = await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(200);
    expect(read.body.questions).toHaveLength(1);
    expect(read.body.questions[0]).toMatchObject({
      itemId: item.id,
      front: 'apple',
      revealed: false,
    });
    expect(read.text).not.toContain('táo');
    const questionId = read.body.questions[0].id as string;
    const revealed = await request(app.getHttpServer())
      .post(
        `/api/v1/study-sessions/${started.body.id}/questions/${questionId}/reveal`,
      )
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    expect(revealed.body).toMatchObject({
      id: questionId,
      back: 'táo',
      revealed: true,
    });
    const assessed = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${started.body.id}/questions/${questionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'NOT_REMEMBERED', expectedVersion: 1 })
      .expect(200);
    expect(assessed.body).toMatchObject({
      questionId,
      effectiveResult: 'NEGATIVE',
      progress: { distinctItemsToday: 1, xpToday: 5, goalCompleted: false },
    });
    const replaced = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${started.body.id}/questions/${questionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(200);
    expect(replaced.body).toMatchObject({
      assessmentId: assessed.body.assessmentId,
      learningDayId: assessed.body.learningDayId,
      originalOrder: assessed.body.originalOrder,
      effectiveResult: 'POSITIVE',
      version: 2,
      progress: {
        distinctItemsToday: 1,
        xpToday: 5,
        vocabularyStatus: 'LEARNING',
      },
    });
    await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${started.body.id}/questions/${questionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'NOT_REMEMBERED', expectedVersion: 1 })
      .expect(409);
    expect(
      await prisma.dailyItemCredit.count({
        where: { sourceAssessmentId: assessed.body.assessmentId },
      }),
    ).toBe(1);
    const overview = await request(app.getHttpServer())
      .get(`/api/v1/environments/${environmentId}/progress/overview`)
      .set(headers)
      .expect(200);
    expect(overview.body).toMatchObject({
      distinctItemsToday: 1,
      xpToday: 5,
      goalTarget: 5,
      goalCompleted: false,
      dueCount: 0,
      vocabularyStates: { LEARNING: 1 },
    });
    const finished = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${started.body.id}/completion`)
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    expect(finished.body).toMatchObject({
      id: started.body.id,
      status: 'COMPLETED',
      version: 2,
      assessedCount: 1,
    });
    const secondSession = await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
      .expect(201);
    const secondQuestionId = secondSession.body.questions[0].id as string;
    await request(app.getHttpServer())
      .post(
        `/api/v1/study-sessions/${secondSession.body.id}/questions/${secondQuestionId}/reveal`,
      )
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    const secondAssessment = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${secondSession.body.id}/questions/${secondQuestionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(200);
    expect(secondAssessment.body.progress).toMatchObject({
      distinctItemsToday: 1,
      xpToday: 5,
    });
    expect(
      await prisma.dailyItemCredit.count({
        where: { vocabularyItemId: item.id },
      }),
    ).toBe(1);
    const paused = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${secondSession.body.id}/pause`)
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    expect(paused.body).toMatchObject({
      status: 'PAUSED',
      version: 2,
      assessedCount: 1,
    });
    const resumed = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${secondSession.body.id}/resume`)
      .set(headers)
      .send({ expectedVersion: 2 })
      .expect(200);
    expect(resumed.body).toMatchObject({ status: 'ACTIVE', version: 3 });
    await request(app.getHttpServer())
      .delete(`/api/v1/study-sessions/${secondSession.body.id}`)
      .set(headers)
      .set('If-Match', '"study-3"')
      .expect(204);
    expect(
      await prisma.studyAssessment.count({
        where: { question: { sessionId: secondSession.body.id } },
      }),
    ).toBe(1);
    const rollbackSession = await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
      .expect(201);
    const rollbackQuestionId = rollbackSession.body.questions[0].id as string;
    await request(app.getHttpServer())
      .post(
        `/api/v1/study-sessions/${rollbackSession.body.id}/questions/${rollbackQuestionId}/reveal`,
      )
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    const progressFault = jest
      .spyOn(app.get(PracticeProgressService), 'acceptInTransaction')
      .mockRejectedValueOnce(new Error('TEST_PROGRESS_FAILURE'));
    await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${rollbackSession.body.id}/questions/${rollbackQuestionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(500);
    progressFault.mockRestore();
    expect(
      await prisma.studyAssessment.count({
        where: { questionId: rollbackQuestionId },
      }),
    ).toBe(0);
    expect(
      (
        await prisma.studyQuestion.findUnique({
          where: { id: rollbackQuestionId },
        })
      )?.status,
    ).toBe('REVEALED');
    await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${rollbackSession.body.id}/questions/${rollbackQuestionId}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(200);
    const foreignToken = await registeredSession();
    await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set({
        Authorization: `Bearer ${foreignToken}`,
        'X-Environment-Context-Version': '1',
      })
      .expect(404);
    const otherEnvironment = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'JA', goal: 5 })
      .expect(201);
    await request(app.getHttpServer())
      .put('/api/v1/me/active-environment')
      .set('Authorization', `Bearer ${token}`)
      .send({
        environmentId: otherEnvironment.body.id,
        expectedContextVersion: '1',
      })
      .expect(200);
    await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(409);
    const ownedAfterSwitch = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(
      ownedAfterSwitch.body.find(
        (entry: { id: string }) => entry.id === environmentId,
      ).progress,
    ).toMatchObject({ distinctItemsToday: 1, xpToday: 5 });
    await request(app.getHttpServer())
      .delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(401);
  }, 30000);

  it('keeps Quiz answers hidden, freezes options and credits one accepted answer', async () => {
    const token = await registeredSession();
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    const env = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'ZH', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const environmentId = env.body.id as string;
    for (const [term, meaningVi] of [
      ['苹果', 'táo'],
      ['书', 'sách'],
      ['椅子', 'ghế'],
      ['门', 'cửa'],
    ]) {
      await prisma.vocabularyItem.create({
        data: {
          accountId: session.body.accountId,
          environmentId,
          term,
          termKey: term,
          meaningVi,
          exampleTarget: `${term}。`,
          exampleVi: `Một ${meaningVi}.`,
        },
      });
    }
    const headers = {
      Authorization: `Bearer ${token}`,
      'X-Environment-Context-Version': '1',
    };
    const started = await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/study-sessions`)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'QUIZ', sourceKind: 'ALL' })
      .expect(201);
    expect(started.body.questions).toHaveLength(4);
    const first = started.body.questions[0];
    expect(first.options).toHaveLength(4);
    expect(first).not.toHaveProperty('correctOptionId');
    expect(first).not.toHaveProperty('correctAnswer');
    expect(first).not.toHaveProperty('itemId');
    expect(JSON.stringify(started.body)).not.toContain('isCorrect');
    const read = await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(200);
    expect(read.body.questions[0].options).toEqual(first.options);
    const assessedSource = await prisma.studyQuestion.findUniqueOrThrow({
      where: { id: first.id },
    });
    const group = await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/collections`)
      .set(headers)
      .send({ name: 'Quiz source' })
      .expect(201);
    await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/collection-memberships`)
      .set(headers)
      .send({
        pairs: [
          {
            collectionId: group.body.id,
            itemId: assessedSource.vocabularyItemId,
            expectedVersion: 1,
          },
        ],
      })
      .expect(200);
    const collectionQuiz = await request(app.getHttpServer())
      .post(`/api/v1/environments/${environmentId}/study-sessions`)
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({
        mode: 'QUIZ',
        sourceKind: 'COLLECTION',
        collectionId: group.body.id,
      })
      .expect(201);
    expect(collectionQuiz.body.questions).toHaveLength(1);
    expect(collectionQuiz.body.questions[0].options).toHaveLength(4);
    await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${started.body.id}/pause`)
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    const resumed = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${started.body.id}/resume`)
      .set(headers)
      .send({ expectedVersion: 2 })
      .expect(200);
    expect(resumed.body.questions[0].options).toEqual(first.options);
    const accepted = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${started.body.id}/questions/${first.id}/assessment`,
      )
      .set(headers)
      .send({ optionId: first.options[1].id, expectedVersion: 1 })
      .expect(200);
    expect(accepted.body).toMatchObject({
      questionId: first.id,
      effectiveResult: 'NEGATIVE',
      progress: { xpToday: 5, distinctItemsToday: 1 },
    });
    expect(accepted.body.correctOptionId).toEqual(expect.any(String));
    const retry = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${started.body.id}/questions/${first.id}/assessment`,
      )
      .set(headers)
      .send({ optionId: first.options[1].id, expectedVersion: 1 })
      .expect(200);
    expect(retry.body.assessmentId).toBe(accepted.body.assessmentId);
    expect(
      await prisma.studyAssessment.count({ where: { questionId: first.id } }),
    ).toBe(1);
    const stats = await request(app.getHttpServer())
      .get(
        `/api/v1/environments/${environmentId}/progress/statistics?range=day`,
      )
      .set(headers)
      .expect(200);
    expect(stats.body).toMatchObject({
      range: 'day',
      savedItems: 4,
      distinctPracticedItems: 1,
      totalAttempts: 1,
      xpEarned: 5,
      quiz: { correct: 0, incorrect: 1 },
    });
    expect(
      Object.values(stats.body.vocabularyStates).reduce(
        (sum: number, count) => sum + Number(count),
        0,
      ),
    ).toBe(stats.body.savedItems);
    const environments = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(environments.body[0].progress).toMatchObject({
      environmentId,
      distinctItemsToday: 1,
      xpToday: 5,
    });
    const filtered = await request(app.getHttpServer())
      .get(
        `/api/v1/environments/${environmentId}/vocabulary?status=${accepted.body.progress.vocabularyStatus}&q=${encodeURIComponent(first.front)}&limit=1`,
      )
      .set(headers)
      .expect(200);
    expect(filtered.body.items).toHaveLength(1);
    expect(filtered.body.items[0]).toMatchObject({
      status: accepted.body.progress.vocabularyStatus,
      reviewDue: false,
    });
    const due = await request(app.getHttpServer())
      .get(`/api/v1/environments/${environmentId}/vocabulary?reviewDue=true`)
      .set(headers)
      .expect(200);
    expect(due.body.items).toHaveLength(0);
    const history = await request(app.getHttpServer())
      .get(`/api/v1/environments/${environmentId}/practice-history?limit=1`)
      .set(headers)
      .expect(200);
    expect(history.body.items).toEqual([
      expect.objectContaining({
        assessmentId: accepted.body.assessmentId,
        learningDayId: accepted.body.learningDayId,
        effectiveResult: accepted.body.effectiveResult,
        mode: 'QUIZ',
      }),
    ]);
    const distractor = await prisma.studyOption.findFirstOrThrow({
      where: {
        questionId: first.id,
        isCorrect: false,
      },
    });
    await prisma.vocabularyItem.update({
      where: { id: distractor.sourceItemId },
      data: { materialVersion: { increment: 1 } },
    });
    const afterEdit = await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(200);
    expect(
      afterEdit.body.questions.filter(
        (question: { status: string }) => question.status === 'INVALID',
      ),
    ).toHaveLength(3);
    const completed = await request(app.getHttpServer())
      .post(`/api/v1/study-sessions/${started.body.id}/completion`)
      .set(headers)
      .send({ expectedVersion: 3 })
      .expect(200);
    expect(completed.body).toMatchObject({
      status: 'COMPLETED',
      assessedCount: 1,
      skippedCount: 3,
    });
    const assessedItem = await prisma.studyQuestion.findUniqueOrThrow({
      where: { id: first.id },
    });
    await prisma.vocabularyItem.update({
      where: { id: assessedItem.vocabularyItemId },
      data: { deletedAt: new Date() },
    });
    const redactedHistory = await request(app.getHttpServer())
      .get(`/api/v1/environments/${environmentId}/practice-history`)
      .set(headers)
      .expect(200);
    expect(redactedHistory.body.items[0]).toMatchObject({
      assessmentId: accepted.body.assessmentId,
      itemId: null,
      redacted: true,
    });
    expect(redactedHistory.text).not.toContain(assessedItem.vocabularyItemId);
  }, 30000);

  it('caps XP at 100 while counting a 21st distinct item across sessions', async () => {
    const token = await registeredSession();
    const account = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    const created = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set('Authorization', `Bearer ${token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 20, confirmedLearningZone: 'UTC' })
      .expect(201);
    const environmentId = created.body.id as string;
    await prisma.vocabularyItem.createMany({
      data: Array.from({ length: 21 }, (_, index) => ({
        id: randomUUID(),
        accountId: account.body.accountId,
        environmentId,
        term: `word-${index}`,
        termKey: `word-${index}`,
        meaningVi: `nghĩa-${index}`,
        exampleTarget: `This is word-${index}.`,
        exampleVi: `Đây là nghĩa-${index}.`,
      })),
    });
    const headers = {
      Authorization: `Bearer ${token}`,
      'X-Environment-Context-Version': '1',
    };
    const start = async () =>
      (
        await request(app.getHttpServer())
          .post(`/api/v1/environments/${environmentId}/study-sessions`)
          .set(headers)
          .set('Idempotency-Key', randomUUID())
          .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
          .expect(201)
      ).body;
    const first = await start();
    expect(first.questions).toHaveLength(20);
    for (const question of first.questions) {
      await request(app.getHttpServer())
        .post(
          `/api/v1/study-sessions/${first.id}/questions/${question.id}/reveal`,
        )
        .set(headers)
        .send({ expectedVersion: 1 })
        .expect(200);
      await request(app.getHttpServer())
        .put(
          `/api/v1/study-sessions/${first.id}/questions/${question.id}/assessment`,
        )
        .set(headers)
        .send({ rating: 'NOT_REMEMBERED', expectedVersion: 1 })
        .expect(200);
    }
    const second = await start();
    const remaining = second.questions.find(
      (question: { itemId: string }) =>
        !first.questions.some(
          (prior: { itemId: string }) => prior.itemId === question.itemId,
        ),
    );
    expect(remaining).toBeDefined();
    await request(app.getHttpServer())
      .post(
        `/api/v1/study-sessions/${second.id}/questions/${remaining.id}/reveal`,
      )
      .set(headers)
      .send({ expectedVersion: 1 })
      .expect(200);
    const credited = await request(app.getHttpServer())
      .put(
        `/api/v1/study-sessions/${second.id}/questions/${remaining.id}/assessment`,
      )
      .set(headers)
      .send({ rating: 'REMEMBERED', expectedVersion: 1 })
      .expect(200);
    expect(credited.body.progress).toMatchObject({
      distinctItemsToday: 21,
      xpToday: 100,
      goalCompleted: true,
    });
    const stats = await request(app.getHttpServer())
      .get(
        `/api/v1/environments/${environmentId}/progress/statistics?range=day`,
      )
      .set(headers)
      .expect(200);
    expect(stats.body).toMatchObject({
      distinctPracticedItems: 21,
      totalAttempts: 21,
      xpEarned: 100,
      completedGoalDays: 1,
    });
  }, 90000);

  it('replaces an old Flashcard result after midnight without moving its day or overtaking a later result', async () => {
    logicalNow = new Date('2026-12-20T23:59:00Z');
    try {
      const token = await registeredSession();
      const account = await request(app.getHttpServer())
        .get('/api/v1/me/session')
        .set('Authorization', `Bearer ${token}`)
        .expect(200);
      const env = await request(app.getHttpServer())
        .post('/api/v1/me/environments')
        .set('Authorization', `Bearer ${token}`)
        .set('Idempotency-Key', randomUUID())
        .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
        .expect(201);
      const environmentId = env.body.id as string;
      await prisma.vocabularyItem.create({
        data: {
          accountId: account.body.accountId,
          environmentId,
          term: 'apple',
          termKey: 'apple',
          meaningVi: 'táo',
          exampleTarget: 'An apple.',
          exampleVi: 'Một quả táo.',
        },
      });
      const headers = {
        Authorization: `Bearer ${token}`,
        'X-Environment-Context-Version': '1',
      };
      const start = async () =>
        (
          await request(app.getHttpServer())
            .post(`/api/v1/environments/${environmentId}/study-sessions`)
            .set(headers)
            .set('Idempotency-Key', randomUUID())
            .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
            .expect(201)
        ).body;
      const rate = async (
        session: { id: string; questions: Array<{ id: string }> },
        rating: string,
      ) => {
        const questionId = session.questions[0].id;
        await request(app.getHttpServer())
          .post(
            `/api/v1/study-sessions/${session.id}/questions/${questionId}/reveal`,
          )
          .set(headers)
          .send({ expectedVersion: 1 })
          .expect(200);
        return (
          await request(app.getHttpServer())
            .put(
              `/api/v1/study-sessions/${session.id}/questions/${questionId}/assessment`,
            )
            .set(headers)
            .send({ rating, expectedVersion: 1 })
            .expect(200)
        ).body;
      };
      const earlier = await start();
      const original = await rate(earlier, 'REMEMBERED');
      logicalNow = new Date('2026-12-21T00:01:00Z');
      const later = await start();
      const newer = await rate(later, 'REMEMBERED');
      expect(newer.learningDayId).not.toBe(original.learningDayId);
      const replacement = await request(app.getHttpServer())
        .put(
          `/api/v1/study-sessions/${earlier.id}/questions/${earlier.questions[0].id}/assessment`,
        )
        .set(headers)
        .send({ rating: 'NOT_REMEMBERED', expectedVersion: 1 })
        .expect(200);
      expect(replacement.body).toMatchObject({
        assessmentId: original.assessmentId,
        learningDayId: original.learningDayId,
        originalOrder: original.originalOrder,
        effectiveResult: 'NEGATIVE',
        progress: {
          distinctItemsToday: 1,
          xpToday: 5,
          vocabularyStatus: 'LEARNING',
        },
      });
      const overview = await request(app.getHttpServer())
        .get(`/api/v1/environments/${environmentId}/progress/overview`)
        .set(headers)
        .expect(200);
      expect(overview.body).toMatchObject({
        learningDayId: newer.learningDayId,
        distinctItemsToday: 1,
        xpToday: 5,
        vocabularyStates: { LEARNING: 1 },
      });
      const daily = await request(app.getHttpServer())
        .get(
          `/api/v1/environments/${environmentId}/progress/statistics?range=day`,
        )
        .set(headers)
        .expect(200);
      expect(daily.body).toMatchObject({
        totalAttempts: 1,
        xpEarned: 5,
        flashcard: { remembered: 1, notRemembered: 0 },
      });
      const weekly = await request(app.getHttpServer())
        .get(
          `/api/v1/environments/${environmentId}/progress/statistics?range=week`,
        )
        .set(headers)
        .expect(200);
      expect(weekly.body).toMatchObject({
        totalAttempts: 1,
        distinctPracticedItems: 1,
        xpEarned: 5,
        flashcard: { remembered: 1, notRemembered: 0 },
      });
      const overall = await request(app.getHttpServer())
        .get(
          `/api/v1/environments/${environmentId}/progress/statistics?range=overall`,
        )
        .set(headers)
        .expect(200);
      expect(overall.body).toMatchObject({
        totalAttempts: 2,
        distinctPracticedItems: 1,
        xpEarned: 10,
        flashcard: { remembered: 1, notRemembered: 1 },
      });
      const history = await request(app.getHttpServer())
        .get(`/api/v1/environments/${environmentId}/practice-history?limit=1`)
        .set(headers)
        .expect(200);
      expect(history.body.items[0].assessmentId).toBe(newer.assessmentId);
      expect(history.body.hasMore).toBe(true);
      const olderPage = await request(app.getHttpServer())
        .get(
          `/api/v1/environments/${environmentId}/practice-history?limit=1&cursor=${encodeURIComponent(history.body.nextCursor)}`,
        )
        .set(headers)
        .expect(200);
      expect(olderPage.body.items[0]).toMatchObject({
        assessmentId: original.assessmentId,
        effectiveResult: 'NEGATIVE',
        learningDayId: original.learningDayId,
      });
      logicalNow = new Date('2026-12-23T00:01:00Z');
      const due = await request(app.getHttpServer())
        .get(`/api/v1/environments/${environmentId}/vocabulary?reviewDue=true`)
        .set(headers)
        .expect(200);
      expect(due.body.items).toEqual([
        expect.objectContaining({ status: 'NEEDS_REVIEW', reviewDue: true }),
      ]);
      const dueOverview = await request(app.getHttpServer())
        .get(`/api/v1/environments/${environmentId}/progress/overview`)
        .set(headers)
        .expect(200);
      expect(dueOverview.body.dueCount).toBe(1);
    } finally {
      logicalNow = null;
    }
  }, 30000);

  it.each([
    ['EN', 'apple', 'book'],
    ['JA', 'りんご', '本'],
    ['KO', '사과', '책'],
  ])(
    'starts and grades a two-option %s Quiz through the real guard',
    async (language, firstTerm, secondTerm) => {
      const token = await registeredSession();
      const account = await request(app.getHttpServer())
        .get('/api/v1/me/session')
        .set('Authorization', `Bearer ${token}`)
        .expect(200);
      const env = await request(app.getHttpServer())
        .post('/api/v1/me/environments')
        .set('Authorization', `Bearer ${token}`)
        .set('Idempotency-Key', randomUUID())
        .send({ language, goal: 5, confirmedLearningZone: 'UTC' })
        .expect(201);
      const environmentId = env.body.id as string;
      for (const [term, meaningVi] of [
        [firstTerm, 'táo'],
        [secondTerm, 'sách'],
      ]) {
        await prisma.vocabularyItem.create({
          data: {
            accountId: account.body.accountId,
            environmentId,
            term,
            termKey: term,
            meaningVi,
            exampleTarget: `Example ${term}`,
            exampleVi: `Ví dụ ${meaningVi}`,
          },
        });
      }
      const headers = {
        Authorization: `Bearer ${token}`,
        'X-Environment-Context-Version': '1',
      };
      const started = await request(app.getHttpServer())
        .post(`/api/v1/environments/${environmentId}/study-sessions`)
        .set(headers)
        .set('Idempotency-Key', randomUUID())
        .send({ mode: 'QUIZ', sourceKind: 'ALL' })
        .expect(201);
      expect(started.body.questions).toHaveLength(2);
      expect(started.body.questions[0].options).toHaveLength(2);
      expect(started.body.questions[1].direction).toBe('MEANING_TO_TERM');
      const q = started.body.questions[0];
      const answer = () =>
        request(app.getHttpServer())
          .put(
            `/api/v1/study-sessions/${started.body.id}/questions/${q.id}/assessment`,
          )
          .set(headers)
          .send({ optionId: q.options[0].id, expectedVersion: 1 });
      const concurrent =
        language === 'EN' ? await Promise.all([answer(), answer()]) : null;
      const response = concurrent ? concurrent[0] : await answer();
      expect(response.status).toBe(200);
      if (concurrent) {
        expect(concurrent[1].status).toBe(200);
        expect(concurrent[1].body.assessmentId).toBe(
          response.body.assessmentId,
        );
        expect(
          await prisma.studyAssessment.count({ where: { questionId: q.id } }),
        ).toBe(1);
      }
      expect(response.body.correctOptionId).toEqual(expect.any(String));
      expect(response.body.progress.xpToday).toBe(5);
      if (language === 'KO') {
        const unfinished = await request(app.getHttpServer())
          .post(`/api/v1/environments/${environmentId}/study-sessions`)
          .set(headers)
          .set('Idempotency-Key', randomUUID())
          .send({ mode: 'QUIZ', sourceKind: 'ALL' })
          .expect(201);
        const changed = await prisma.vocabularyItem.findFirstOrThrow({
          where: {
            accountId: account.body.accountId,
            environmentId,
          },
        });
        await prisma.vocabularyItem.update({
          where: { id: changed.id },
          data: { materialVersion: { increment: 1 } },
        });
        const invalid = await request(app.getHttpServer())
          .get(`/api/v1/study-sessions/${unfinished.body.id}`)
          .set(headers)
          .expect(200);
        expect(invalid.body.status).toBe('INVALID');
        expect(
          invalid.body.questions.every(
            (question: { status: string }) => question.status === 'INVALID',
          ),
        ).toBe(true);
        await request(app.getHttpServer())
          .post(`/api/v1/study-sessions/${unfinished.body.id}/completion`)
          .set(headers)
          .send({ expectedVersion: 1 })
          .expect(409);
      }
    },
    30000,
  );

  it('starts a restricted registration with B6 I01 and never returns credential material', async () => {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const response = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send({
        email,
        displayName: 'Learner',
        password: 'A long safe password 2026!',
        termsAccepted: true,
        privacyAcknowledged: true,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
      })
      .expect(202);
    expect(response.body).toMatchObject({
      attemptId: expect.any(String),
      flowSecret: expect.any(String),
    });
    expect(response.text).not.toContain('A long safe password 2026!');
    expect(sent.some((message) => message.email === email)).toBe(false);
  });

  it('verifies email and completes only the exact pending registration over HTTP', async () => {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const started = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send({
        email,
        displayName: 'Learner',
        password: 'A long safe password 2026!',
        termsAccepted: true,
        privacyAcknowledged: true,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
      })
      .expect(202);
    const { attemptId, flowSecret } = started.body;
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/verification-requests`)
      .send({ flowSecret })
      .expect(202);
    const code = sent.at(-1)?.code;
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/email-verifications`)
      .send({ flowSecret, code })
      .expect(200);
    const completed = await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/completion`)
      .send({
        flowSecret,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
        termsAccepted: true,
        privacyAcknowledged: true,
      })
      .expect(201);
    expect(completed.body.accountId).toMatch(/^[0-9a-f-]{36}$/);
    expect(completed.text).not.toContain(code);
  });

  it('creates, resolves and revokes a Backend session through I10–I12', async () => {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const password = 'A long safe password 2026!';
    const started = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send({
        email,
        displayName: 'Learner',
        password,
        termsAccepted: true,
        privacyAcknowledged: true,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
      })
      .expect(202);
    const { attemptId, flowSecret } = started.body;
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/verification-requests`)
      .send({ flowSecret })
      .expect(202);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/email-verifications`)
      .send({ flowSecret, code: sent.at(-1)?.code })
      .expect(200);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/completion`)
      .send({
        flowSecret,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
        termsAccepted: true,
        privacyAcknowledged: true,
      })
      .expect(201);
    await request(app.getHttpServer()).get('/api/v1/me/session').expect(401);
    const login = await request(app.getHttpServer())
      .post('/api/v1/sessions')
      .send({ email, password, rememberMe: false })
      .expect(201);
    const token = login.body.token;
    expect(token).toMatch(/^[0-9a-f]{64}$/);
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(200);
    expect(session.body).toMatchObject({
      accountId: login.body.accountId,
      sessionId: login.body.sessionId,
      activeEnvironmentId: null,
    });
    const reauth = await request(app.getHttpServer())
      .post('/api/v1/me/reauthentications')
      .set('Authorization', `Bearer ${token}`)
      .send({ password, operationScope: 'ENVIRONMENT_DELETE' })
      .expect(201);
    expect(reauth.body.grant).toMatch(/^[0-9a-f]{64}$/);
    await request(app.getHttpServer())
      .delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(401);
  });

  it('keeps duplicate pending registration and OTP request responses non-enumerating', async () => {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const body = {
      email,
      displayName: 'Learner',
      password: 'A long safe password 2026!',
      termsAccepted: true,
      privacyAcknowledged: true,
      termsVersion: 'dev-terms-v1',
      privacyVersion: 'dev-privacy-v1',
    };
    const first = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send(body)
      .expect(202);
    const duplicate = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send(body)
      .expect(202);
    expect(Object.keys(duplicate.body).sort()).toEqual(
      Object.keys(first.body).sort(),
    );
    expect(duplicate.body.attemptId).not.toBe(first.body.attemptId);
    await request(app.getHttpServer())
      .post(
        `/api/v1/registrations/${duplicate.body.attemptId}/verification-requests`,
      )
      .send({ flowSecret: duplicate.body.flowSecret })
      .expect(202);
    expect(sent.some((message) => message.email === email)).toBe(false);
    expect(
      await prisma.registrationAttempt.count({ where: { emailKey: email } }),
    ).toBe(1);
  });

  it('creates a first Environment only through a real Backend session and reconciles repeated intent', async () => {
    const email = `${randomUUID()}@example.test`;
    emails.push(email);
    const password = 'A long safe password 2026!';
    const start = await request(app.getHttpServer())
      .post('/api/v1/registrations/email')
      .send({
        email,
        displayName: 'Learner',
        password,
        termsAccepted: true,
        privacyAcknowledged: true,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
      })
      .expect(202);
    const { attemptId, flowSecret } = start.body;
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/verification-requests`)
      .send({ flowSecret })
      .expect(202);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/email-verifications`)
      .send({ flowSecret, code: sent.at(-1)?.code })
      .expect(200);
    await request(app.getHttpServer())
      .post(`/api/v1/registrations/${attemptId}/completion`)
      .send({
        flowSecret,
        termsVersion: 'dev-terms-v1',
        privacyVersion: 'dev-privacy-v1',
        termsAccepted: true,
        privacyAcknowledged: true,
      })
      .expect(201);
    const login = await request(app.getHttpServer())
      .post('/api/v1/sessions')
      .send({ email, password, rememberMe: false })
      .expect(201);
    const payload = {
      language: 'EN',
      goal: 5,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
    };
    const url = '/api/v1/me/environments';
    const key = randomUUID();
    await request(app.getHttpServer())
      .post(url)
      .set('Idempotency-Key', key)
      .send(payload)
      .expect(401);
    const created = await request(app.getHttpServer())
      .post(url)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('Idempotency-Key', key)
      .send(payload)
      .expect(201);
    expect(created.body).toMatchObject({
      language: 'EN',
      currentGoal: 5,
      active: true,
    });
    const retry = await request(app.getHttpServer())
      .post(url)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('Idempotency-Key', key)
      .send(payload)
      .expect(201);
    expect(retry.body.id).toBe(created.body.id);
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${login.body.token}`)
      .expect(200);
    expect(session.body.activeEnvironmentId).toBe(created.body.id);
    const listed = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set('Authorization', `Bearer ${login.body.token}`)
      .expect(200);
    expect(listed.body).toEqual([
      expect.objectContaining({
        id: created.body.id,
        language: 'EN',
        active: true,
        currentGoal: 5,
        pendingGoal: null,
        goalVersion: 1,
      }),
    ]);
    const zh = await request(app.getHttpServer())
      .post(url)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'ZH', goal: 10 })
      .expect(201);
    expect(zh.body.active).toBe(false);
    const switched = await request(app.getHttpServer())
      .put('/api/v1/me/active-environment')
      .set('Authorization', `Bearer ${login.body.token}`)
      .send({ environmentId: zh.body.id, expectedContextVersion: '1' })
      .expect(200);
    expect(switched.body).toEqual({
      environmentId: zh.body.id,
      contextVersion: '2',
    });
    await request(app.getHttpServer())
      .put('/api/v1/me/active-environment')
      .set('Authorization', `Bearer ${login.body.token}`)
      .send({ environmentId: created.body.id, expectedContextVersion: '1' })
      .expect(409);
    const afterSwitch = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set('Authorization', `Bearer ${login.body.token}`)
      .expect(200);
    expect(afterSwitch.body).toMatchObject({
      activeEnvironmentId: zh.body.id,
      contextVersion: '2',
    });
    const goalUrl = `/api/v1/me/environments/${zh.body.id}/goal`;
    const goalChanged = await request(app.getHttpServer())
      .patch(goalUrl)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('If-Match', '"goal-1"')
      .send({ goal: 20 })
      .expect(200);
    expect(goalChanged.body).toMatchObject({
      currentGoal: 10,
      pendingGoal: 20,
      pendingFromOrdinal: '2',
      version: 2,
    });
    await request(app.getHttpServer())
      .patch(goalUrl)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('If-Match', '"goal-1"')
      .send({ goal: 5 })
      .expect(409);
    await request(app.getHttpServer())
      .patch(goalUrl)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('If-Match', '"goal-2"')
      .send({ goal: 7 })
      .expect(400);
    const cancelled = await request(app.getHttpServer())
      .patch(goalUrl)
      .set('Authorization', `Bearer ${login.body.token}`)
      .set('If-Match', '"goal-2"')
      .send({ goal: 10 })
      .expect(200);
    expect(cancelled.body).toMatchObject({
      currentGoal: 10,
      pendingGoal: null,
      pendingFromOrdinal: null,
      version: 3,
    });
  });
});
