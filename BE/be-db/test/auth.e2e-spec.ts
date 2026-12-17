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
