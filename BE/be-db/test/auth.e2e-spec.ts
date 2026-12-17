import { randomUUID } from 'node:crypto';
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
import { PracticeProgressService } from '../src/modules/progress/practice-progress.service';

describe('Authentication HTTP slice', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  const sent: { email: string; code: string }[] = [];
  const emails: string[] = [];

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
        await prisma.account.deleteMany({ where: { id: claim.accountId } });
      }
    }
    await app?.close();
  });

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
    await request(app.getHttpServer())
      .delete(`/api/v1/collections/${collectionId}/items/${items[0].id}`)
      .set(headers)
      .set('If-Match', '"collection-3"')
      .expect(204);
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
    const account = await prisma.account.findUniqueOrThrow({ where: { id: session.body.accountId } });
    const otherLogin = await request(app.getHttpServer()).post('/api/v1/sessions')
      .send({ email: account.contactEmail, password: 'A long safe password 2026!', rememberMe: false }).expect(201);
    await request(app.getHttpServer()).get(`/api/v1/study-sessions/${started.body.id}`)
      .set({ Authorization: `Bearer ${otherLogin.body.token}`, 'X-Environment-Context-Version': '1' }).expect(404);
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
    await request(app.getHttpServer())
      .delete(`/api/v1/study-sessions/${secondSession.body.id}`)
      .set(headers)
      .set('If-Match', '"study-2"')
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
    await request(app.getHttpServer())
      .delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await request(app.getHttpServer())
      .get(`/api/v1/study-sessions/${started.body.id}`)
      .set(headers)
      .expect(401);
  }, 30000);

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
