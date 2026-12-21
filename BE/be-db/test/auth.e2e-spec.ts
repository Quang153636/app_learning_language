import { randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import path from 'node:path';
import Ajv from 'ajv';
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
import {
  VOCABULARY_GENERATION_PORT,
  FixtureVocabularyGenerationAdapter,
} from '../src/modules/vocabulary/generation.port';
import { VocabularyWorker } from '../src/modules/vocabulary/vocabulary.worker';
import { PronunciationWorker } from '../src/modules/vocabulary/pronunciation.worker';
import {
  FixtureTtsAdapter,
  TTS_PORT,
} from '../src/modules/vocabulary/tts.port';
import type { VocabularyContent } from '../src/modules/vocabulary/domain/vocabulary-content';
import { PracticeProgressService } from '../src/modules/progress/practice-progress.service';
import { PROGRESS_CLOCK } from '../src/modules/progress/learning-calendar.service';
import { EnvironmentDeletionMediaWorker } from '../src/flows/environment-lifecycle/environment-deletion-media.worker';
import { ENVIRONMENT_DELETE_CLOCK } from '../src/flows/environment-lifecycle/delete-environment.flow';
import { CommunityContentService } from '../src/modules/community/community-content.service';
import { ModerationService } from '../src/modules/moderation/moderation.service';

const localContract = JSON.parse(
  readFileSync(
    path.resolve(process.cwd(), '../../FE/docs/PHASE_C7_3_LOCAL_OPENAPI.json'),
    'utf8',
  ),
) as {
  paths: Record<
    string,
    Record<
      string,
      {
        operationId: string;
        responses: Record<
          string,
          { content?: Record<string, { schema: object }> }
        >;
      }
    >
  >;
  components: object;
};
const contractValidator = new Ajv({ strict: false, allErrors: true });
contractValidator.addFormat(
  'uuid',
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu,
);
contractValidator.addFormat('date-time', {
  type: 'string',
  validate: (value: string) =>
    !Number.isNaN(Date.parse(value)) && value.endsWith('Z'),
});
contractValidator.addFormat('email', /^[^@\s]+@[^@\s]+$/u);
contractValidator.addFormat('password', {
  type: 'string',
  validate: () => true,
});
const responseValidators = new Map<
  string,
  ReturnType<typeof contractValidator.compile>
>();
for (const pathItem of Object.values(localContract.paths)) {
  for (const operation of Object.values(pathItem)) {
    for (const [status, response] of Object.entries(operation.responses)) {
      const schema = response.content?.['application/json']?.schema;
      if (schema)
        responseValidators.set(
          `${operation.operationId}:${status}`,
          contractValidator.compile({
            ...schema,
            components: localContract.components,
          }),
        );
    }
  }
}
const d9dContract = JSON.parse(
  readFileSync(
    path.resolve(
      process.cwd(),
      '../../FE/docs/PHASE_D9D_LOCAL_OPENAPI_OVERLAY.json',
    ),
    'utf8',
  ),
) as {
  paths: Record<
    string,
    Record<
      string,
      {
        responses: Record<
          string,
          { content?: Record<string, { schema: object }> }
        >;
      }
    >
  >;
  components: object;
};
const d9dCalendarSchema =
  d9dContract.paths['/api/v1/me/learning-calendar'].get.responses['200']
    .content?.['application/json'].schema;
if (!d9dCalendarSchema) throw new Error('D9D_OPENAPI_RESPONSE_MISSING');
const validateD9dCalendar = contractValidator.compile({
  ...d9dCalendarSchema,
  components: d9dContract.components,
});

function expectLocalResponse(id: string, status: number, body: unknown): void {
  const validate = responseValidators.get(`${id}:${status}`);
  if (!validate) throw new Error(`OPENAPI_RESPONSE_MISSING:${id}:${status}`);
  if (!validate(body))
    throw new Error(
      `OPENAPI_RESPONSE_MISMATCH:${id}:${JSON.stringify(validate.errors)}`,
    );
}

describe('Authentication HTTP slice', () => {
  let app: INestApplication;
  let prisma: PrismaService;
  const sent: { email: string; code: string }[] = [];
  const emails: string[] = [];
  let logicalNow: Date | null = null;
  let deletionNow: Date | null = null;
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
      .overrideProvider(ENVIRONMENT_DELETE_CLOCK)
      .useValue(() => deletionNow ?? new Date())
      .overrideProvider(OBJECT_DETECTION_PORT)
      .useValue({
        detect: async () => [
          {
            instanceId: 'block-1',
            label: 'red block',
            box: { x1: 0.1, y1: 0.1, x2: 0.3, y2: 0.8 },
            uncertainty: 'LOW',
          },
          {
            instanceId: 'block-2',
            label: 'red block',
            box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.8 },
            uncertainty: 'LOW',
          },
        ],
      })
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
        const deletionIds = (
          await prisma.environmentDeletionReceipt.findMany({
            where: { accountId: claim.accountId },
            select: { id: true },
          })
        ).map((row) => row.id);
        await prisma.durableJob.deleteMany({
          where: {
            jobKind: 'ENVIRONMENT_DELETE_MEDIA',
            sourceRef: { in: deletionIds },
          },
        });
        await prisma.moderationDecision.deleteMany({
          where: { case: { subjectAccountId: claim.accountId } },
        });
        await prisma.moderationCase.deleteMany({
          where: { subjectAccountId: claim.accountId },
        });
        await prisma.communityInteraction.deleteMany({
          where: {
            OR: [
              { actorAccountId: claim.accountId },
              { post: { authorAccountId: claim.accountId } },
            ],
          },
        });
        await prisma.communityPost.updateMany({
          where: { authorAccountId: claim.accountId },
          data: { acceptedRevisionId: null },
        });
        await prisma.communityComment.updateMany({
          where: { authorAccountId: claim.accountId },
          data: { acceptedRevisionId: null, parentCommentId: null },
        });
        await prisma.communityContentRevision.deleteMany({
          where: { authorAccountId: claim.accountId },
        });
        await prisma.communityComment.deleteMany({
          where: { authorAccountId: claim.accountId },
        });
        await prisma.communityPost.deleteMany({
          where: { authorAccountId: claim.accountId },
        });
        await prisma.notificationInbox.deleteMany({
          where: { recipientAccountId: claim.accountId },
        });
        await prisma.notificationPreference.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.accountBlock.deleteMany({
          where: {
            OR: [
              { blockerAccountId: claim.accountId },
              { blockedAccountId: claim.accountId },
            ],
          },
        });
        await prisma.profilePolicyAction.deleteMany({
          where: { accountId: claim.accountId },
        });
        const captures = await prisma.cameraRequest.findMany({
          where: { accountId: claim.accountId },
        });
        const drafts = await prisma.vocabularyDraft.findMany({
          where: { accountId: claim.accountId },
          select: { id: true },
        });
        const assets = await prisma.cameraMedia.findMany({
          where: { requestId: { in: captures.map((item) => item.id) } },
        });
        for (const asset of assets)
          await app.get(CameraMediaStore).remove(asset.privateObjectKey);
        await prisma.durableJob.deleteMany({
          where: {
            sourceRef: {
              in: [
                ...captures.map((item) => item.id),
                ...drafts.map((item) => item.id),
              ],
            },
          },
        });
        await prisma.detectionCandidate.deleteMany({
          where: { requestId: { in: captures.map((item) => item.id) } },
        });
        await prisma.cameraMedia.deleteMany({
          where: { requestId: { in: captures.map((item) => item.id) } },
        });
        await prisma.cameraRequest.deleteMany({
          where: { accountId: claim.accountId },
        });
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
        await prisma.vocabularyDraft.deleteMany({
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
        await prisma.profileNameRevision.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.profile.deleteMany({
          where: { accountId: claim.accountId },
        });
        await prisma.environmentDeletionReceipt.deleteMany({
          where: { accountId: claim.accountId },
        });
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

  it('P04 and P05 reject a registered Account before E02 initializes its calendar', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    const read = await request(app.getHttpServer())
      .get('/api/v1/me/learning-calendar')
      .set(headers)
      .expect(409);
    expect(read.body.code).toBe('CALENDAR_NOT_INITIALIZED');
    const change = await request(app.getHttpServer())
      .put('/api/v1/me/learning-timezone')
      .set(headers)
      .set('If-Match', '"calendar-1"')
      .send({ zone: 'Asia/Tokyo' })
      .expect(409);
    expect(change.body.code).toBe('CALENDAR_NOT_INITIALIZED');
    expect(
      await prisma.learningCalendar.count({
        where: { accountId: session.body.accountId },
      }),
    ).toBe(0);
    expect(
      await prisma.learningDay.count({
        where: { accountId: session.body.accountId },
      }),
    ).toBe(0);
  });

  it('P04 reads the authenticated Account calendar without creating a day', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({
        language: 'EN',
        goal: 5,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      })
      .expect(201);
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    await request(app.getHttpServer())
      .get('/api/v1/me/learning-calendar')
      .expect(401);
    const first = await request(app.getHttpServer())
      .get('/api/v1/me/learning-calendar')
      .set(headers)
      .expect(200);
    const second = await request(app.getHttpServer())
      .get('/api/v1/me/learning-calendar')
      .set(headers)
      .expect(200);
    expect(first.headers.etag).toBe('"calendar-1"');
    expect(first.body).toEqual({
      currentZone: 'Asia/Ho_Chi_Minh',
      pendingZone: null,
      transitionStartedAt: null,
      transitionEndsAt: null,
      version: 1,
      currentDay: null,
    });
    expect(validateD9dCalendar(first.body)).toBe(true);
    expect(second.body).toEqual(first.body);
    expect(
      await prisma.learningDay.count({
        where: { accountId: session.body.accountId },
      }),
    ).toBe(0);
  });

  it('P05 requires a calendar ETag and returns the Backend transition without rewriting the old day', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({
        language: 'EN',
        goal: 5,
        confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      })
      .expect(201);
    logicalNow = new Date('2026-12-14T16:00:00Z');
    try {
      const before = await request(app.getHttpServer())
        .get('/api/v1/me/learning-calendar')
        .set(headers)
        .expect(200);
      const url = '/api/v1/me/learning-timezone';
      await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .send({ zone: 'Asia/Tokyo' })
        .expect(400);
      await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .set('If-Match', 'calendar-1')
        .send({ zone: 'Asia/Tokyo' })
        .expect(400);
      await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .set('If-Match', before.headers.etag)
        .send({ zone: 'Not/A_Zone' })
        .expect(400);
      const changed = await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .set('If-Match', before.headers.etag)
        .send({ zone: 'Asia/Tokyo' })
        .expect(200);
      expect(changed.headers.etag).toBe('"calendar-2"');
      expect(changed.body).toMatchObject({
        currentZone: 'Asia/Ho_Chi_Minh',
        pendingZone: 'Asia/Tokyo',
        transitionStartedAt: '2026-12-14T17:00:00.000Z',
        transitionEndsAt: '2026-12-16T15:00:00.000Z',
        version: 2,
        currentDay: {
          ordinal: '1',
          zone: 'Asia/Ho_Chi_Minh',
          transition: false,
        },
      });
      expect(validateD9dCalendar(changed.body)).toBe(true);
      const read = await request(app.getHttpServer())
        .get('/api/v1/me/learning-calendar')
        .set(headers)
        .expect(200);
      expect(read.body).toEqual(changed.body);
      await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .set('If-Match', before.headers.etag)
        .send({ zone: 'Asia/Dubai' })
        .expect(409);
      await request(app.getHttpServer())
        .put(url)
        .set(headers)
        .set('If-Match', changed.headers.etag)
        .send({ zone: 'Asia/Dubai' })
        .expect(409);
    } finally {
      logicalNow = null;
    }
  });

  it('E05 accepts exact owner deletion with reauthentication and switches to the chosen surviving Environment', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const first = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const second = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'ZH', goal: 10 })
      .expect(201);
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    const accountId = session.body.accountId as string;
    const sessionId = session.body.sessionId as string;
    const item = await prisma.vocabularyItem.create({
      data: {
        accountId,
        environmentId: first.body.id,
        term: 'cup',
        termKey: 'cup',
        meaningVi: 'cốc',
        exampleTarget: 'A cup.',
        exampleVi: 'Một cái cốc.',
      },
    });
    const survivingItem = await prisma.vocabularyItem.create({
      data: {
        accountId,
        environmentId: second.body.id,
        term: '本',
        termKey: '本',
        meaningVi: 'sách',
        exampleTarget: '本です。',
        exampleVi: 'Đó là sách.',
      },
    });
    const collection = await prisma.collection.create({
      data: {
        accountId,
        environmentId: first.body.id,
        name: 'Objects',
        nameKey: 'objects',
      },
    });
    await prisma.collectionMembership.create({
      data: {
        environmentId: first.body.id,
        collectionId: collection.id,
        vocabularyItemId: item.id,
      },
    });
    const day = await prisma.learningDay.create({
      data: {
        accountId,
        ordinal: 1n,
        startsAt: new Date('2026-12-18T00:00:00Z'),
        endsAt: new Date('2026-12-20T00:00:00Z'),
        zoneName: 'UTC',
        calendarLabel: '2026-12-18',
      },
    });
    const environmentDay = await prisma.environmentDay.create({
      data: {
        accountId,
        environmentId: first.body.id,
        learningDayId: day.id,
        goalTarget: 5,
        distinctPracticedCount: 1,
        xpTotal: 5,
      },
    });
    const survivingDay = await prisma.environmentDay.create({
      data: {
        accountId,
        environmentId: second.body.id,
        learningDayId: day.id,
        goalTarget: 10,
        distinctPracticedCount: 0,
        xpTotal: 0,
      },
    });
    const study = await prisma.studySession.create({
      data: {
        accountId,
        environmentId: first.body.id,
        originSessionId: sessionId,
        contextVersion: 1n,
        mode: 'FLASHCARD',
        sourceKind: 'ALL',
        status: 'COMPLETED',
      },
    });
    const question = await prisma.studyQuestion.create({
      data: {
        environmentId: first.body.id,
        sessionId: study.id,
        vocabularyItemId: item.id,
        itemMaterialVersion: 1,
        sequence: 1,
        front: 'cup',
        back: 'cốc',
        status: 'ANSWERED',
      },
    });
    const assessment = await prisma.studyAssessment.create({
      data: {
        questionId: question.id,
        accountId,
        environmentId: first.body.id,
        learningDayId: day.id,
        originalSequence: 1n,
        effectiveKind: 'POSITIVE',
        rating: 'REMEMBERED',
      },
    });
    await prisma.dailyItemCredit.create({
      data: {
        environmentDayId: environmentDay.id,
        environmentId: first.body.id,
        vocabularyItemId: item.id,
        sourceAssessmentId: assessment.id,
        xpAwarded: 5,
      },
    });
    await prisma.vocabularyProgress.create({
      data: {
        vocabularyItemId: item.id,
        environmentId: first.body.id,
        materialVersion: 1,
        status: 'LEARNING',
        lastResultId: assessment.id,
      },
    });
    const removedPost = await prisma.communityPost.create({
      data: {
        authorAccountId: accountId,
        originEnvironmentId: first.body.id,
        languageCode: 'EN',
        visibility: 'PENDING',
      },
    });
    const removedRevision = await prisma.communityContentRevision.create({
      data: {
        authorAccountId: accountId,
        originEnvironmentId: first.body.id,
        postId: removedPost.id,
        revisionNo: 1,
        title: 'Objects',
        body: 'A cup.',
        status: 'ACCEPTED',
      },
    });
    await prisma.communityPost.update({
      where: { id: removedPost.id },
      data: {
        acceptedRevisionId: removedRevision.id,
        title: 'Objects',
        body: 'A cup.',
        visibility: 'VISIBLE',
      },
    });
    const dependentComment = await prisma.communityComment.create({
      data: {
        postId: removedPost.id,
        authorAccountId: accountId,
        originEnvironmentId: second.body.id,
        visibility: 'PENDING',
      },
    });
    await prisma.communityContentRevision.create({
      data: {
        authorAccountId: accountId,
        originEnvironmentId: second.body.id,
        commentId: dependentComment.id,
        revisionNo: 1,
        body: 'Related reply',
        status: 'PENDING',
      },
    });
    const survivingPost = await prisma.communityPost.create({
      data: {
        authorAccountId: accountId,
        originEnvironmentId: second.body.id,
        languageCode: 'ZH',
        visibility: 'PENDING',
      },
    });
    await prisma.moderationCase.create({
      data: {
        caseKind: 'REVIEW',
        subjectAccountId: accountId,
        subjectEnvironmentId: first.body.id,
        targetKind: 'POST',
        targetId: removedPost.id,
        targetRevisionId: removedRevision.id,
        targetVersion: 1,
        reasonCode: 'SCREENING',
        status: 'UNDER_REVIEW',
      },
    });
    const oldDecisionAt = new Date(Date.now() - 100 * 86_400_000);
    const oldCase = await prisma.moderationCase.create({
      data: {
        caseKind: 'REPORT',
        reporterAccountId: accountId,
        subjectAccountId: accountId,
        subjectEnvironmentId: first.body.id,
        targetKind: 'POST',
        targetId: removedPost.id,
        targetRevisionId: removedRevision.id,
        targetVersion: 1,
        submissionKey: randomUUID(),
        reasonCode: 'SPAM',
        status: 'CLOSED',
        closedAt: oldDecisionAt,
      },
    });
    await prisma.moderationDecision.create({
      data: {
        caseId: oldCase.id,
        reviewerRef: 'local-fixture',
        authorityRef: 'local-fixture',
        actionKind: 'HIDE_CONTENT',
        reasonCode: 'SPAM',
        decidedAt: oldDecisionAt,
      },
    });
    await prisma.notificationInbox.create({
      data: {
        recipientAccountId: accountId,
        kind: 'LEARNING',
        sourceEventKey: `TEST_ENV:${first.body.id}`,
        environmentId: first.body.id,
        learningDayId: day.id,
      },
    });
    await prisma.notificationInbox.create({
      data: {
        recipientAccountId: accountId,
        kind: 'COMMUNITY',
        sourceEventKey: `TEST_POST:${removedPost.id}`,
        targetKind: 'POST',
        targetId: removedPost.id,
      },
    });
    const securityNotice = await prisma.notificationInbox.create({
      data: {
        recipientAccountId: accountId,
        kind: 'SECURITY_ACCOUNT',
        sourceEventKey: `TEST_SECURITY:${randomUUID()}`,
      },
    });
    const grant = await request(app.getHttpServer())
      .post('/api/v1/me/reauthentications')
      .set(headers)
      .send({
        password: 'A long safe password 2026!',
        operationScope: 'ENVIRONMENT_DELETE',
      })
      .expect(201);
    const path = `/api/v1/me/environments/${first.body.id}/deletion-confirmations`;
    const requestKey = randomUUID();
    const deletionHeaders = {
      ...headers,
      'Idempotency-Key': requestKey,
      'If-Match': first.body.environmentEtag,
      'X-Environment-Context-Version': '1',
    };
    const body = {
      confirmDeletion: true,
      replacementEnvironmentId: second.body.id,
      reauthenticationGrant: grant.body.grant,
    };
    await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send({ ...body, confirmDeletion: false })
      .expect(400);
    await request(app.getHttpServer())
      .post(path)
      .set(headers)
      .set('Idempotency-Key', requestKey)
      .set('X-Environment-Context-Version', '1')
      .send(body)
      .expect(428);
    await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send({ ...body, replacementEnvironmentId: null })
      .expect(409);
    await request(app.getHttpServer())
      .post(path)
      .set({ ...deletionHeaders, 'If-Match': '"environment-2"' })
      .send(body)
      .expect(412);
    await request(app.getHttpServer())
      .post(path)
      .set({ ...deletionHeaders, 'X-Environment-Context-Version': '2' })
      .send(body)
      .expect(412);
    await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send({ ...body, reauthenticationGrant: 'a'.repeat(64) })
      .expect(403);
    expect(
      await prisma.learningEnvironment.findUnique({
        where: { id: first.body.id },
      }),
    ).not.toBeNull();
    const deleted = await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(200);
    expect(deleted.body).toMatchObject({
      environmentId: first.body.id,
      activeEnvironmentId: second.body.id,
      status: 'COMPLETE_ACTIVE',
    });
    const replay = await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(200);
    expect(replay.body.deletionId).toBe(deleted.body.deletionId);
    await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send({ ...body, replacementEnvironmentId: null })
      .expect(409);
    const active = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    expect(active.body.activeEnvironmentId).toBe(second.body.id);
    const owned = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set(headers)
      .expect(200);
    expect(owned.body.map((row: { id: string }) => row.id)).toEqual([
      second.body.id,
    ]);
    expect(
      await prisma.vocabularyItem.count({
        where: { environmentId: first.body.id },
      }),
    ).toBe(0);
    expect(
      await prisma.collection.count({
        where: { environmentId: first.body.id },
      }),
    ).toBe(0);
    expect(
      await prisma.studyAssessment.count({
        where: { environmentId: first.body.id },
      }),
    ).toBe(0);
    expect(
      await prisma.environmentDay.count({
        where: { environmentId: first.body.id },
      }),
    ).toBe(0);
    expect(
      await prisma.environmentDay.findUnique({
        where: { id: survivingDay.id },
      }),
    ).toMatchObject({ id: survivingDay.id });
    expect(
      await prisma.learningDay.findUnique({ where: { id: day.id } }),
    ).not.toBeNull();
    expect(
      await prisma.dailyItemCredit.count({
        where: { environmentId: first.body.id },
      }),
    ).toBe(0);
    expect(
      await prisma.vocabularyItem.findUnique({
        where: { id: survivingItem.id },
      }),
    ).toMatchObject({ id: survivingItem.id, term: '本' });
    await request(app.getHttpServer())
      .post(`/api/v1/environments/${first.body.id}/study-sessions`)
      .set(headers)
      .set('X-Environment-Context-Version', '1')
      .set('Idempotency-Key', randomUUID())
      .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
      .expect(409);
    await request(app.getHttpServer())
      .get(`/api/v1/vocabulary-items/${item.id}`)
      .set(headers)
      .set('X-Environment-Context-Version', '2')
      .expect(404);
    expect(
      await prisma.communityPost.findUnique({ where: { id: removedPost.id } }),
    ).toBeNull();
    expect(
      await prisma.communityComment.findUnique({
        where: { id: dependentComment.id },
      }),
    ).toBeNull();
    expect(
      await prisma.communityPost.findUnique({
        where: { id: survivingPost.id },
      }),
    ).toMatchObject({ id: survivingPost.id });
    expect(
      await prisma.notificationInbox.count({
        where: {
          OR: [{ environmentId: first.body.id }, { targetId: removedPost.id }],
        },
      }),
    ).toBe(0);
    expect(
      await prisma.notificationInbox.findUnique({
        where: { id: securityNotice.id },
      }),
    ).toMatchObject({ id: securityNotice.id });
    const pendingAudit = await prisma.moderationCase.findFirstOrThrow({
      where: { targetId: removedPost.id, status: 'TARGET_DELETED' },
    });
    expect(pendingAudit).toMatchObject({
      targetRevisionId: null,
      targetDeletedAt: expect.any(Date),
    });
    expect(
      await prisma.moderationCase.findUnique({ where: { id: oldCase.id } }),
    ).toBeNull();
    const deletedAt = pendingAudit.targetDeletedAt!;
    await app
      .get(ModerationService)
      .purgeExpiredDeletedTargets(
        new Date(deletedAt.getTime() + 179 * 86_400_000),
      );
    expect(
      await prisma.moderationCase.findUnique({
        where: { id: pendingAudit.id },
      }),
    ).not.toBeNull();
    await app
      .get(ModerationService)
      .purgeExpiredDeletedTargets(
        new Date(deletedAt.getTime() + 180 * 86_400_000),
      );
    expect(
      await prisma.moderationCase.findUnique({
        where: { id: pendingAudit.id },
      }),
    ).toBeNull();
  });

  it('E05 removes the last Environment, completes private Camera cleanup, and recreates the language with a new identity', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const created = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    const now = new Date();
    deletionNow = now;
    const oldItem = await prisma.vocabularyItem.create({
      data: {
        accountId: session.body.accountId,
        environmentId: created.body.id,
        term: 'old',
        termKey: 'old',
        meaningVi: 'cũ',
        exampleTarget: 'Old.',
        exampleVi: 'Cũ.',
      },
    });
    const capture = await prisma.cameraRequest.create({
      data: {
        accountId: session.body.accountId,
        environmentId: created.body.id,
        originSessionId: session.body.sessionId,
        contextVersion: 1n,
        imageDigest: 'a'.repeat(64),
        width: 1,
        height: 1,
        status: 'FAILED',
        failureCode: 'PROVIDER_UNAVAILABLE',
        receivedAt: now,
        useExpiresAt: new Date(now.getTime() + 3_600_000),
        cleanupDueAt: new Date(now.getTime() + 7_200_000),
      },
    });
    const key = await app
      .get(CameraMediaStore)
      .write(capture.id, Buffer.from('synthetic local test bytes'));
    await prisma.cameraMedia.create({
      data: {
        requestId: capture.id,
        variant: 'ORIENTED',
        privateObjectKey: key,
        deleteDueAt: new Date(now.getTime() + 7_200_000),
      },
    });
    const grant = await request(app.getHttpServer())
      .post('/api/v1/me/reauthentications')
      .set(headers)
      .send({
        password: 'A long safe password 2026!',
        operationScope: 'ENVIRONMENT_DELETE',
      })
      .expect(201);
    const requestKey = randomUUID();
    const body = {
      confirmDeletion: true,
      replacementEnvironmentId: null,
      reauthenticationGrant: grant.body.grant,
    };
    const path = `/api/v1/me/environments/${created.body.id}/deletion-confirmations`;
    const deletionHeaders = {
      ...headers,
      'Idempotency-Key': requestKey,
      'If-Match': created.body.environmentEtag,
      'X-Environment-Context-Version': '1',
    };
    const accepted = await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(200);
    expect(accepted.body).toMatchObject({
      environmentId: created.body.id,
      activeEnvironmentId: null,
      contextVersion: '2',
      status: 'PENDING_ACTIVE_CLEANUP',
    });
    expect(
      (
        await request(app.getHttpServer())
          .get('/api/v1/me/session')
          .set(headers)
          .expect(200)
      ).body.activeEnvironmentId,
    ).toBeNull();
    expect(
      await prisma.cameraRequest.count({
        where: { environmentId: created.body.id },
      }),
    ).toBe(0);
    expect(await app.get(CameraMediaStore).read(key)).toEqual(
      Buffer.from('synthetic local test bytes'),
    );
    const remove = jest
      .spyOn(app.get(CameraMediaStore), 'remove')
      .mockRejectedValueOnce(new Error('synthetic local media failure'));
    try {
      await app.get(EnvironmentDeletionMediaWorker).tick();
      expect(
        (
          await prisma.environmentDeletionReceipt.findUniqueOrThrow({
            where: { id: accepted.body.deletionId },
          })
        ).status,
      ).toBe('PENDING_ACTIVE_CLEANUP');
      expect(await app.get(CameraMediaStore).read(key)).toEqual(
        Buffer.from('synthetic local test bytes'),
      );
      deletionNow = new Date(now.getTime() + 61_000);
      await app.get(EnvironmentDeletionMediaWorker).tick();
    } finally {
      remove.mockRestore();
      deletionNow = null;
    }
    await expect(app.get(CameraMediaStore).read(key)).rejects.toMatchObject({
      code: 'ENOENT',
    });
    const receipt = await prisma.environmentDeletionReceipt.findUniqueOrThrow({
      where: { id: accepted.body.deletionId },
    });
    expect(receipt.status).toBe('COMPLETE_ACTIVE');
    expect(receipt.completedAt).toBeInstanceOf(Date);
    expect(receipt.expiresAt.getTime() - receipt.completedAt!.getTime()).toBe(
      30 * 86_400_000,
    );
    const overdue = await prisma.environmentDeletionReceipt.create({
      data: {
        accountId: session.body.accountId,
        environmentId: randomUUID(),
        activeEnvironmentId: null,
        contextVersionAfter: 2n,
        status: 'PENDING_ACTIVE_CLEANUP',
        acceptedAt: now,
        cleanupDueAt: new Date(now.getTime() + 86_400_000),
        expiresAt: new Date(now.getTime() + 31 * 86_400_000),
      },
    });
    const overdueJob = await prisma.durableJob.create({
      data: {
        jobKind: 'ENVIRONMENT_DELETE_MEDIA',
        sourceKind: 'ENVIRONMENT_DELETION',
        sourceRef: overdue.id,
        dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${overdue.id}`,
        dueAt: now,
        expiresAt: overdue.cleanupDueAt,
        status: 'PENDING',
        payloadMinimal: { keys: [`${randomUUID()}.jpg`] },
      },
    });
    deletionNow = new Date(overdue.cleanupDueAt.getTime() + 1);
    try {
      await app.get(EnvironmentDeletionMediaWorker).tick();
    } finally {
      deletionNow = null;
    }
    expect(
      (
        await prisma.durableJob.findUniqueOrThrow({
          where: { id: overdueJob.id },
        })
      ).status,
    ).toBe('FAILED');
    expect(
      (
        await prisma.environmentDeletionReceipt.findUniqueOrThrow({
          where: { id: overdue.id },
        })
      ).completedAt,
    ).toBeNull();
    const slow = await prisma.environmentDeletionReceipt.create({
      data: {
        accountId: session.body.accountId,
        environmentId: randomUUID(),
        activeEnvironmentId: null,
        contextVersionAfter: 2n,
        status: 'PENDING_ACTIVE_CLEANUP',
        acceptedAt: now,
        cleanupDueAt: new Date(now.getTime() + 86_400_000),
        expiresAt: new Date(now.getTime() + 31 * 86_400_000),
      },
    });
    const slowJob = await prisma.durableJob.create({
      data: {
        jobKind: 'ENVIRONMENT_DELETE_MEDIA',
        sourceKind: 'ENVIRONMENT_DELETION',
        sourceRef: slow.id,
        dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${slow.id}`,
        dueAt: now,
        expiresAt: slow.cleanupDueAt,
        status: 'PENDING',
        payloadMinimal: { keys: [`${randomUUID()}.jpg`] },
      },
    });
    const store = app.get(CameraMediaStore);
    const actualRemove = store.remove.bind(store);
    const slowRemove = jest
      .spyOn(store, 'remove')
      .mockImplementationOnce(async (mediaKey) => {
        await actualRemove(mediaKey);
        deletionNow = new Date(slow.cleanupDueAt.getTime() + 1);
      });
    deletionNow = now;
    try {
      await app.get(EnvironmentDeletionMediaWorker).tick();
    } finally {
      slowRemove.mockRestore();
      deletionNow = null;
    }
    expect(
      (await prisma.durableJob.findUniqueOrThrow({ where: { id: slowJob.id } }))
        .status,
    ).toBe('FAILED');
    expect(
      (
        await prisma.environmentDeletionReceipt.findUniqueOrThrow({
          where: { id: slow.id },
        })
      ).completedAt,
    ).toBeNull();
    const persistent = await prisma.environmentDeletionReceipt.create({
      data: {
        accountId: session.body.accountId,
        environmentId: randomUUID(),
        activeEnvironmentId: null,
        contextVersionAfter: 2n,
        status: 'PENDING_ACTIVE_CLEANUP',
        acceptedAt: now,
        cleanupDueAt: new Date(now.getTime() + 86_400_000),
        expiresAt: new Date(now.getTime() + 31 * 86_400_000),
      },
    });
    const persistentJob = await prisma.durableJob.create({
      data: {
        jobKind: 'ENVIRONMENT_DELETE_MEDIA',
        sourceKind: 'ENVIRONMENT_DELETION',
        sourceRef: persistent.id,
        dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${persistent.id}`,
        dueAt: now,
        expiresAt: persistent.cleanupDueAt,
        status: 'PENDING',
        payloadMinimal: { keys: [`${randomUUID()}.jpg`] },
      },
    });
    const persistentFailure = jest
      .spyOn(store, 'remove')
      .mockRejectedValue(new Error('synthetic persistent failure'));
    try {
      for (const offset of [0, 61_000, 122_000]) {
        deletionNow = new Date(now.getTime() + offset);
        await app.get(EnvironmentDeletionMediaWorker).tick();
      }
    } finally {
      persistentFailure.mockRestore();
      deletionNow = null;
    }
    expect(
      (
        await prisma.durableJob.findUniqueOrThrow({
          where: { id: persistentJob.id },
        })
      ).status,
    ).toBe('FAILED');
    expect(
      (
        await prisma.environmentDeletionReceipt.findUniqueOrThrow({
          where: { id: persistent.id },
        })
      ).completedAt,
    ).toBeNull();
    const recovered = await prisma.environmentDeletionReceipt.create({
      data: {
        accountId: session.body.accountId,
        environmentId: randomUUID(),
        activeEnvironmentId: null,
        contextVersionAfter: 2n,
        status: 'PENDING_ACTIVE_CLEANUP',
        acceptedAt: now,
        cleanupDueAt: new Date(now.getTime() + 86_400_000),
        expiresAt: new Date(now.getTime() + 31 * 86_400_000),
      },
    });
    const recoveredJob = await prisma.durableJob.create({
      data: {
        jobKind: 'ENVIRONMENT_DELETE_MEDIA',
        sourceKind: 'ENVIRONMENT_DELETION',
        sourceRef: recovered.id,
        dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${recovered.id}`,
        dueAt: now,
        expiresAt: recovered.cleanupDueAt,
        status: 'RUNNING',
        attemptCount: 1,
        leaseOwner: 'stale-worker',
        leaseUntil: new Date(now.getTime() - 1),
        payloadMinimal: { keys: [`${randomUUID()}.jpg`] },
      },
    });
    deletionNow = now;
    try {
      await app.get(EnvironmentDeletionMediaWorker).tick();
    } finally {
      deletionNow = null;
    }
    expect(
      await prisma.durableJob.findUnique({ where: { id: recoveredJob.id } }),
    ).toBeNull();
    expect(
      (
        await prisma.environmentDeletionReceipt.findUniqueOrThrow({
          where: { id: recovered.id },
        })
      ).status,
    ).toBe('COMPLETE_ACTIVE');
    const replay = await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(200);
    expect(replay.body).toMatchObject({
      deletionId: accepted.body.deletionId,
      activeEnvironmentId: null,
      status: 'COMPLETE_ACTIVE',
    });
    const recreated = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 10, confirmedLearningZone: 'Asia/Tokyo' })
      .expect(201);
    expect(recreated.body.id).not.toBe(created.body.id);
    expect(
      await prisma.vocabularyItem.findUnique({ where: { id: oldItem.id } }),
    ).toBeNull();
    const owned = await request(app.getHttpServer())
      .get('/api/v1/me/environments')
      .set(headers)
      .expect(200);
    expect(owned.body.map((row: { id: string }) => row.id)).toEqual([
      recreated.body.id,
    ]);
    expect(owned.body[0].progress).toMatchObject({
      xpToday: 0,
      distinctItemsToday: 0,
    });
    const oldReplay = await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(200);
    expect(oldReplay.body.activeEnvironmentId).toBeNull();
    deletionNow = new Date(receipt.expiresAt.getTime() + 1);
    try {
      await app.get(EnvironmentDeletionMediaWorker).tick();
    } finally {
      deletionNow = null;
    }
    expect(
      await prisma.environmentDeletionReceipt.findUnique({
        where: { id: accepted.body.deletionId },
      }),
    ).toBeNull();
    expect(
      await prisma.operationReceipt.findFirst({
        where: {
          operationKind: 'DELETE_ENVIRONMENT',
          outcomeRef: accepted.body.deletionId,
        },
      }),
    ).toBeNull();
    await request(app.getHttpServer())
      .post(path)
      .set(deletionHeaders)
      .send(body)
      .expect(404);
  });

  it('E05 rolls back failed owner cleanup, rejects a foreign owner, and coalesces concurrent replay', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const foreignToken = await registeredSession();
    const foreignHeaders = { Authorization: `Bearer ${foreignToken}` };
    const first = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
      .expect(201);
    const second = await request(app.getHttpServer())
      .post('/api/v1/me/environments')
      .set(headers)
      .set('Idempotency-Key', randomUUID())
      .send({ language: 'JA', goal: 5 })
      .expect(201);
    const foreignGrant = await request(app.getHttpServer())
      .post('/api/v1/me/reauthentications')
      .set(foreignHeaders)
      .send({
        password: 'A long safe password 2026!',
        operationScope: 'ENVIRONMENT_DELETE',
      })
      .expect(201);
    const path = `/api/v1/me/environments/${second.body.id}/deletion-confirmations`;
    const requestKey = randomUUID();
    const body = {
      confirmDeletion: true,
      replacementEnvironmentId: null,
      reauthenticationGrant: foreignGrant.body.grant,
    };
    const deletionHeaders = {
      ...headers,
      'Idempotency-Key': requestKey,
      'If-Match': second.body.environmentEtag,
      'X-Environment-Context-Version': '1',
    };
    await request(app.getHttpServer())
      .post(path)
      .set({ ...deletionHeaders, ...foreignHeaders })
      .send(body)
      .expect(404);
    const grant = await request(app.getHttpServer())
      .post('/api/v1/me/reauthentications')
      .set(headers)
      .send({
        password: 'A long safe password 2026!',
        operationScope: 'ENVIRONMENT_DELETE',
      })
      .expect(201);
    body.reauthenticationGrant = grant.body.grant;
    const failure = jest
      .spyOn(app.get(CommunityContentService), 'removeEnvironmentInTransaction')
      .mockRejectedValueOnce(new Error('synthetic cleanup failure'));
    try {
      await request(app.getHttpServer())
        .post(path)
        .set(deletionHeaders)
        .send(body)
        .expect(500);
    } finally {
      failure.mockRestore();
    }
    expect(
      await prisma.learningEnvironment.findUnique({
        where: { id: second.body.id },
      }),
    ).not.toBeNull();
    expect(
      (
        await request(app.getHttpServer())
          .get('/api/v1/me/session')
          .set(headers)
          .expect(200)
      ).body.activeEnvironmentId,
    ).toBe(first.body.id);
    expect(
      await prisma.operationReceipt.count({
        where: {
          scopeKind: 'ACCOUNT',
          operationKind: 'DELETE_ENVIRONMENT',
          requestKey,
        },
      }),
    ).toBe(0);
    const [one, two] = await Promise.all([
      request(app.getHttpServer()).post(path).set(deletionHeaders).send(body),
      request(app.getHttpServer()).post(path).set(deletionHeaders).send(body),
    ]);
    expect([one.status, two.status]).toEqual([200, 200]);
    expect(one.body.deletionId).toBe(two.body.deletionId);
    expect(
      await prisma.learningEnvironment.findUnique({
        where: { id: second.body.id },
      }),
    ).toBeNull();
    expect(
      (
        await request(app.getHttpServer())
          .get('/api/v1/me/session')
          .set(headers)
          .expect(200)
      ).body.activeEnvironmentId,
    ).toBe(first.body.id);
  });

  it('keeps Profile revision and age declaration private without granting Community access', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    const session = await request(app.getHttpServer())
      .get('/api/v1/me/session')
      .set(headers)
      .expect(200);
    expect(
      await prisma.profile.count({
        where: { accountId: session.body.accountId },
      }),
    ).toBe(1);
    const initial = await request(app.getHttpServer())
      .get('/api/v1/me/profile')
      .set(headers)
      .expect(200);
    expect(initial.body).toMatchObject({
      displayName: 'Learner',
      ageEligibility: 'UNKNOWN',
      communityEligible: false,
      totalXp: 0,
      totalSavedWords: 0,
    });
    const missingVersion = await request(app.getHttpServer())
      .post('/api/v1/me/profile/name-revisions')
      .set(headers)
      .send({ name: 'No version' })
      .expect(428);
    expect(missingVersion.body).toMatchObject({
      code: 'VERSION_REQUIRED',
      title: 'Precondition Required',
    });
    await request(app.getHttpServer())
      .post('/api/v1/me/profile/name-revisions')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ name: '\u200b' })
      .expect(400);
    const revision = await request(app.getHttpServer())
      .post('/api/v1/me/profile/name-revisions')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ name: 'New Learner' })
      .expect(202);
    expect(revision.body).toMatchObject({
      proposedName: 'New Learner',
      status: 'PENDING',
      profileVersion: 2,
    });
    const afterName = await request(app.getHttpServer())
      .get('/api/v1/me/profile')
      .set(headers)
      .expect(200);
    expect(afterName.body).toMatchObject({
      displayName: 'Learner',
      pendingNameRevision: { proposedName: 'New Learner' },
    });
    const staleVersion = await request(app.getHttpServer())
      .post('/api/v1/me/profile/name-revisions')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ name: 'Stale' })
      .expect(412);
    expect(staleVersion.body).toMatchObject({
      code: 'VERSION_CONFLICT',
      title: 'Precondition Failed',
    });
    const age = await request(app.getHttpServer())
      .post('/api/v1/me/age-declarations')
      .set(headers)
      .set('If-Match', afterName.headers.etag)
      .send({ declaration: 'UNDER_18' })
      .expect(200);
    expect(age.body).toMatchObject({
      ageEligibility: 'UNDER_18',
      communityEligible: false,
      version: 3,
    });
    await request(app.getHttpServer())
      .post('/api/v1/me/age-declarations')
      .set(headers)
      .set('If-Match', afterName.headers.etag)
      .send({ declaration: 'UNDER_18' })
      .expect(412);
    await request(app.getHttpServer())
      .post('/api/v1/me/age-declarations')
      .set(headers)
      .set('If-Match', '"profile-3"')
      .send({ declaration: 'DECLARED_ADULT' })
      .expect(409);
    await request(app.getHttpServer())
      .get(`/api/v1/community/profiles/${session.body.accountId}`)
      .set(headers)
      .expect(404);
    await request(app.getHttpServer()).get('/api/v1/me/profile').expect(401);
  });

  it('reads and updates account-wide optional notification preferences with a strong version', async () => {
    const token = await registeredSession();
    const headers = { Authorization: `Bearer ${token}` };
    await request(app.getHttpServer())
      .get('/api/v1/me/notification-preferences')
      .expect(401);
    const initial = await request(app.getHttpServer())
      .get('/api/v1/me/notification-preferences')
      .set(headers)
      .expect(200);
    expect(initial.body).toEqual({
      learningEnabled: false,
      communityEnabled: false,
      version: 0,
    });
    await request(app.getHttpServer())
      .patch('/api/v1/me/notification-preferences')
      .set(headers)
      .send({ learningEnabled: true })
      .expect(428);
    await request(app.getHttpServer())
      .patch('/api/v1/me/notification-preferences')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ securityEnabled: false })
      .expect(400);
    const changed = await request(app.getHttpServer())
      .patch('/api/v1/me/notification-preferences')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ learningEnabled: true })
      .expect(200);
    expect(changed.body).toEqual({
      learningEnabled: true,
      communityEnabled: false,
      version: 1,
    });
    await request(app.getHttpServer())
      .patch('/api/v1/me/notification-preferences')
      .set(headers)
      .set('If-Match', initial.headers.etag)
      .send({ communityEnabled: true })
      .expect(412);
    const finalState = await request(app.getHttpServer())
      .get('/api/v1/me/notification-preferences')
      .set(headers)
      .expect(200);
    expect(finalState.body).toEqual(changed.body);
    await request(app.getHttpServer())
      .get('/api/v1/me/notifications')
      .set(headers)
      .expect(404);
    await request(app.getHttpServer())
      .get('/api/v1/me/notifications/unread-count')
      .set(headers)
      .expect(404);
    await request(app.getHttpServer())
      .put(`/api/v1/me/notifications/${randomUUID()}/read`)
      .set(headers)
      .expect(404);
    await request(app.getHttpServer())
      .post('/api/v1/me/notifications/read-all')
      .set(headers)
      .send({})
      .expect(404);
    const deviceId = randomUUID();
    await request(app.getHttpServer())
      .get(`/api/v1/me/devices/${deviceId}/push-binding`)
      .set(headers)
      .expect(404);
    await request(app.getHttpServer())
      .put(`/api/v1/me/devices/${deviceId}/push-binding`)
      .set(headers)
      .send({ token: 'fixture-only' })
      .expect(404);
    await request(app.getHttpServer())
      .delete(`/api/v1/me/devices/${deviceId}/push-binding`)
      .set(headers)
      .expect(404);
  });

  it('manages account-wide blocks with the real session and relation version while UGC stays closed', async () => {
    const firstToken = await registeredSession();
    const secondToken = await registeredSession();
    const first = { Authorization: `Bearer ${firstToken}` },
      second = { Authorization: `Bearer ${secondToken}` };
    const firstId = (
      await request(app.getHttpServer())
        .get('/api/v1/me/session')
        .set(first)
        .expect(200)
    ).body.accountId as string;
    const secondId = (
      await request(app.getHttpServer())
        .get('/api/v1/me/session')
        .set(second)
        .expect(200)
    ).body.accountId as string;
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .expect(428);
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .set('If-Match', '"block-0"')
      .send({ hidden: true })
      .expect(400);
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${firstId}`)
      .set(first)
      .set('If-Match', '"block-0"')
      .expect(400);
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${firstId.toUpperCase()}`)
      .set(first)
      .set('If-Match', '"block-0"')
      .expect(400);
    const blocked = await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .set('If-Match', '"block-0"')
      .expect(200);
    expect(blocked.body).toMatchObject({
      accountId: secondId,
      active: true,
      version: 1,
    });
    const own = await request(app.getHttpServer())
      .get(`/api/v1/me/blocked-accounts?accountId=${secondId}`)
      .set(first)
      .expect(200);
    expect(own.body.items).toMatchObject([
      { accountId: secondId, active: true, version: 1 },
    ]);
    await request(app.getHttpServer())
      .get(
        `/api/v1/me/blocked-accounts?accountId=${secondId}&cursor=${firstId}`,
      )
      .set(first)
      .expect(400);
    const other = await request(app.getHttpServer())
      .get(`/api/v1/me/blocked-accounts?accountId=${firstId}`)
      .set(second)
      .expect(200);
    expect(other.body.items).toEqual([
      { accountId: firstId, active: false, version: 0 },
    ]);
    await request(app.getHttpServer())
      .delete(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .set('If-Match', '"block-0"')
      .expect(412);
    await request(app.getHttpServer())
      .delete(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .set('If-Match', '"block-1"')
      .expect(204);
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${secondId}`)
      .set(first)
      .set('If-Match', '"block-1"')
      .expect(412);
    await request(app.getHttpServer())
      .get(
        '/api/v1/environments/00000000-0000-4000-8000-000000000001/community/feed',
      )
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .get('/api/v1/community/posts/00000000-0000-4000-8000-000000000001')
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .get(
        '/api/v1/community/posts/00000000-0000-4000-8000-000000000001/comments',
      )
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .put('/api/v1/community/posts/00000000-0000-4000-8000-000000000001/like')
      .set(first)
      .send({})
      .expect(404);
    await request(app.getHttpServer())
      .delete(
        '/api/v1/community/posts/00000000-0000-4000-8000-000000000001/like',
      )
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .put(
        '/api/v1/community/posts/00000000-0000-4000-8000-000000000001/bookmark',
      )
      .set(first)
      .send({})
      .expect(404);
    await request(app.getHttpServer())
      .delete(
        '/api/v1/community/posts/00000000-0000-4000-8000-000000000001/bookmark',
      )
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .post('/api/v1/community/reports')
      .set(first)
      .send({})
      .expect(404);
    await request(app.getHttpServer())
      .get('/api/v1/me/moderation-cases')
      .set(first)
      .expect(404);
    await request(app.getHttpServer())
      .post(
        '/api/v1/moderation-cases/00000000-0000-4000-8000-000000000001/decisions',
      )
      .set(first)
      .send({})
      .expect(404);
    await request(app.getHttpServer())
      .get('/api/v1/me/blocked-accounts')
      .expect(401);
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
    const image = await sharp(
      Buffer.from(
        '<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/><rect x="60" y="5" width="20" height="35" fill="red"/></svg>',
      ),
    )
      .png()
      .toBuffer();
    const upload = (bearer: string, bytes: Buffer, choice = 'true') =>
      request(app.getHttpServer())
        .post(path)
        .set('Authorization', `Bearer ${bearer}`)
        .set('X-Environment-Context-Version', '1')
        .set('Idempotency-Key', randomUUID())
        .field('cloudPurposeAccepted', choice)
        .attach('image', bytes, {
          filename: 'capture.png',
          contentType: 'image/png',
        });
    await upload(token, image, 'false').expect(400);
    await upload(token, Buffer.from('malformed')).expect(400);
    const oversized = await upload(
      token,
      Buffer.alloc(8 * 1024 * 1024 + 1),
    ).expect(413);
    expect(oversized.body.code).toBe('PAYLOAD_TOO_LARGE');
    await upload(otherToken, image).expect(409);
    const accepted = await upload(token, image).expect(202);
    expect(accepted.headers.location).toBe(
      `/api/v1/camera-requests/${accepted.body.requestId}`,
    );
    expect(accepted.body).toMatchObject({
      status: 'PENDING',
      width: 100,
      height: 50,
    });
    expect(accepted.body).not.toHaveProperty('imageKey');
    expect(accepted.body).not.toHaveProperty('accountId');
    await request(app.getHttpServer())
      .get(accepted.headers.location)
      .expect(401);
    await request(app.getHttpServer())
      .get(accepted.headers.location)
      .set('Authorization', `Bearer ${otherToken}`)
      .set('X-Environment-Context-Version', '1')
      .expect(404);
    await app.get(CameraWorker).tick();
    const detected = await request(app.getHttpServer())
      .get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    expect(detected.body.candidates).toHaveLength(2);
    const selected = await request(app.getHttpServer())
      .post(`/api/v1/camera-requests/${accepted.body.requestId}/selections`)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .send({
        candidateId: detected.body.candidates[1].candidateId,
        expectedVersion: detected.body.version,
      })
      .expect(201);
    expect(selected.body.candidateId).toBe(
      detected.body.candidates[1].candidateId,
    );
    const selectedState = await request(app.getHttpServer())
      .get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    await request(app.getHttpServer())
      .delete(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .send({ expectedVersion: selectedState.body.version })
      .expect(204);
    await app.get(CameraWorker).cleanup();
    await request(app.getHttpServer())
      .delete('/api/v1/me/session')
      .set('Authorization', `Bearer ${token}`)
      .expect(204);
    await request(app.getHttpServer())
      .get(accepted.headers.location)
      .set('Authorization', `Bearer ${token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(401);
  });

  describe('Camera to Vocabulary, Library, Study and Progress fixture flow', () => {
    let base: {
      token: string;
      env: request.Response;
      headers: Record<string, string>;
      candidateId: string;
      saved: request.Response;
      detail: request.Response;
      collection: request.Response;
      itemPath: string;
    };
    let reviewed: {
      availableAudio: request.Response;
      studied: request.Response;
      acceptedQuestion: string;
      acceptedAssessment: request.Response;
      pendingStudy: request.Response;
      creditBeforeEdit: { distinctItemsToday: number; xpToday: number };
      revised: request.Response;
    };

    it('creates a draft from an owned Camera candidate and saves it atomically to Library', async () => {
      const token = await registeredSession();
      const env = await request(app.getHttpServer())
        .post('/api/v1/me/environments')
        .set('Authorization', `Bearer ${token}`)
        .set('Idempotency-Key', randomUUID())
        .send({ language: 'EN', goal: 5, confirmedLearningZone: 'UTC' })
        .expect(201);
      expectLocalResponse('E02', 201, env.body);
      const headers = {
        Authorization: `Bearer ${token}`,
        'X-Environment-Context-Version': '1',
      };
      const image = await sharp(
        Buffer.from(
          '<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/></svg>',
        ),
      )
        .png()
        .toBuffer();
      const capture = await request(app.getHttpServer())
        .post(`/api/v1/environments/${env.body.id}/camera-requests`)
        .set(headers)
        .set('Idempotency-Key', randomUUID())
        .field('cloudPurposeAccepted', 'true')
        .attach('image', image, {
          filename: 'capture.png',
          contentType: 'image/png',
        })
        .expect(202);
      await app.get(CameraWorker).tick();
      const detected = await request(app.getHttpServer())
        .get(`/api/v1/camera-requests/${capture.body.requestId}`)
        .set(headers)
        .expect(200);
      const candidateId = detected.body.candidates[0].candidateId as string;
      await request(app.getHttpServer())
        .post(`/api/v1/camera-requests/${capture.body.requestId}/selections`)
        .set(headers)
        .send({ candidateId, expectedVersion: detected.body.version })
        .expect(201);
      vocabularyFixtures.set(`EN:${candidateId}`, {
        term: 'cup',
        meaningVi: 'cốc',
        exampleTarget: 'This is a cup.',
        exampleVi: 'Đây là một cái cốc.',
        contentVersion: 1,
      });
      const draftPath = `/api/v1/camera-requests/${capture.body.requestId}/candidates/${candidateId}/drafts`;
      await request(app.getHttpServer()).post(draftPath).expect(401);
      await request(app.getHttpServer())
        .post(
          `/api/v1/camera-requests/${capture.body.requestId}/candidates/${randomUUID()}/drafts`,
        )
        .set(headers)
        .expect(400);
      const created = await request(app.getHttpServer())
        .post(draftPath)
        .set(headers)
        .expect(202);
      await app.get(VocabularyWorker).tick();
      const path = `/api/v1/vocabulary-drafts/${created.body.draftId}`;
      const ready = await request(app.getHttpServer())
        .get(path)
        .set(headers)
        .expect(200);
      expect(ready.body).toMatchObject({
        status: 'READY',
        sourceCandidateId: candidateId,
        content: { term: 'cup' },
        duplicateCandidates: [],
      });
      const edited = await request(app.getHttpServer())
        .patch(path)
        .set(headers)
        .send({ expectedVersion: ready.body.version, meaningVi: 'cái cốc' })
        .expect(200);
      const draftAudio = {
        draftId: ready.body.draftId,
        contentVersion: edited.body.content.contentVersion,
      };
      await request(app.getHttpServer())
        .get('/api/v1/pronunciations')
        .set(headers)
        .query(draftAudio)
        .expect(200, {
          status: 'UNAVAILABLE',
          contentVersion: draftAudio.contentVersion,
          playbackUrl: null,
          failureCode: null,
        });
      const requestedAudio = await request(app.getHttpServer())
        .post('/api/v1/pronunciation-requests')
        .set(headers)
        .send(draftAudio)
        .expect(202);
      expect(requestedAudio.headers.location).toContain(
        '/api/v1/pronunciations?',
      );
      await app.get(PronunciationWorker).tick();
      expect(
        (
          await request(app.getHttpServer())
            .get('/api/v1/pronunciations')
            .set(headers)
            .query(draftAudio)
            .expect(200)
        ).body.status,
      ).toBe('FAILED');
      const collection = await request(app.getHttpServer())
        .post(`/api/v1/environments/${env.body.id}/collections`)
        .set(headers)
        .send({ name: 'Objects' })
        .expect(201);
      const intent = {
        expectedVersion: edited.body.version,
        sourceRequestId: capture.body.requestId,
        sourceCandidateId: candidateId,
        duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] },
        collectionIds: [collection.body.id],
      };
      const key = randomUUID();
      const saved = await request(app.getHttpServer())
        .post(`${path}/save`)
        .set(headers)
        .set('Idempotency-Key', key)
        .send(intent)
        .expect(201);
      expect(saved.body).toMatchObject({
        replayed: false,
        term: 'cup',
        meaningVi: 'cái cốc',
        environmentId: env.body.id,
      });
      const replay = await request(app.getHttpServer())
        .post(`${path}/save`)
        .set(headers)
        .set('Idempotency-Key', key)
        .send(intent)
        .expect(200);
      expect(replay.body.itemId).toBe(saved.body.itemId);
      const library = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/vocabulary`)
        .set(headers)
        .expect(200);
      expectLocalResponse('L01', 200, library.body);
      expect(
        library.body.items.some(
          (item: { id: string }) => item.id === saved.body.itemId,
        ),
      ).toBe(true);
      const itemPath = `/api/v1/vocabulary-items/${saved.body.itemId}`;
      const detail = await request(app.getHttpServer())
        .get(itemPath)
        .set(headers)
        .expect(200);
      expectLocalResponse('V06', 200, detail.body);
      expect(detail.body).toMatchObject({
        term: 'cup',
        status: 'NOT_STUDIED',
        contentVersion: 2,
      });
      base = {
        token,
        env,
        headers,
        candidateId,
        saved,
        detail,
        collection,
        itemPath,
      };
    });

    it('serves audio and Flashcard credit, then invalidates stale study material on edit', async () => {
      const { token, env, headers, saved, detail, itemPath } = base;
      const itemAudio = { itemId: saved.body.itemId, contentVersion: 2 };
      const wav = Buffer.from(
        '524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000',
        'hex',
      );
      ttsFixtures.set(
        JSON.stringify([
          'VOCABULARY_ITEM',
          saved.body.itemId,
          'EN',
          'cup',
          null,
          2,
        ]),
        wav,
      );
      await request(app.getHttpServer())
        .post('/api/v1/pronunciation-requests')
        .set(headers)
        .send(itemAudio)
        .expect(202);
      await app.get(PronunciationWorker).tick();
      let availableAudio = await request(app.getHttpServer())
        .get('/api/v1/pronunciations')
        .set(headers)
        .query(itemAudio)
        .expect(200);
      const audioDeadline = Date.now() + 3_000;
      while (
        availableAudio.body.status === 'PROCESSING' &&
        Date.now() < audioDeadline
      ) {
        await new Promise((resolve) => setTimeout(resolve, 50));
        availableAudio = await request(app.getHttpServer())
          .get('/api/v1/pronunciations')
          .set(headers)
          .query(itemAudio)
          .expect(200);
      }
      expect(availableAudio.body.status).toBe('AVAILABLE');
      await request(app.getHttpServer())
        .get(availableAudio.body.playbackUrl)
        .expect(401);
      const playback = await request(app.getHttpServer())
        .get(availableAudio.body.playbackUrl)
        .set(headers)
        .expect(200);
      expect(playback.headers['content-type']).toContain('audio/wav');
      expect(playback.body).toEqual(wav);
      const studyPath = `/api/v1/environments/${env.body.id}/study-sessions`;
      const studied = await request(app.getHttpServer())
        .post(studyPath)
        .set(headers)
        .set('Idempotency-Key', randomUUID())
        .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
        .expect(201);
      expectLocalResponse('S01', 201, studied.body);
      const acceptedQuestion = studied.body.questions[0].id as string;
      await request(app.getHttpServer())
        .post(
          `/api/v1/study-sessions/${studied.body.id}/questions/${acceptedQuestion}/reveal`,
        )
        .set(headers)
        .send({ expectedVersion: 1 })
        .expect(200);
      const acceptedAssessment = await request(app.getHttpServer())
        .put(
          `/api/v1/study-sessions/${studied.body.id}/questions/${acceptedQuestion}/assessment`,
        )
        .set(headers)
        .send({ rating: 'REMEMBERED', expectedVersion: 1 })
        .expect(200);
      expectLocalResponse('S03', 200, acceptedAssessment.body);
      const overview = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/progress/overview`)
        .set(headers)
        .expect(200);
      expectLocalResponse('P01', 200, overview.body);
      expect(overview.body.xpToday).toBe(
        acceptedAssessment.body.progress.xpToday,
      );
      const statistics = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/progress/statistics`)
        .set(headers)
        .expect(200);
      expectLocalResponse('P02', 200, statistics.body);
      const pendingStudy = await request(app.getHttpServer())
        .post(studyPath)
        .set(headers)
        .set('Idempotency-Key', randomUUID())
        .send({ mode: 'FLASHCARD', sourceKind: 'ALL' })
        .expect(201);
      const creditBeforeEdit = (
        await request(app.getHttpServer())
          .get('/api/v1/me/environments')
          .set('Authorization', `Bearer ${token}`)
          .expect(200)
      ).body[0].progress;
      const revised = await request(app.getHttpServer())
        .patch(itemPath)
        .set(headers)
        .set('If-Match', detail.headers.etag)
        .send({
          term: 'mug',
          duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] },
        })
        .expect(200);
      expectLocalResponse('V07', 200, revised.body);
      expect(revised.body).toMatchObject({
        term: 'mug',
        materialVersion: 2,
        status: 'NEEDS_REVIEW',
      });
      const invalidatedStudy = await request(app.getHttpServer())
        .get(`/api/v1/study-sessions/${pendingStudy.body.id}`)
        .set(headers)
        .expect(200);
      expect(invalidatedStudy.body.questions[0].status).toBe('INVALID');
      const historyAfterEdit = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/practice-history`)
        .set(headers)
        .expect(200);
      expectLocalResponse('S07', 200, historyAfterEdit.body);
      expect(historyAfterEdit.body.items).toHaveLength(1);
      expect(historyAfterEdit.body.items[0].assessmentId).toBe(
        acceptedAssessment.body.assessmentId,
      );
      const creditAfterEdit = (
        await request(app.getHttpServer())
          .get('/api/v1/me/environments')
          .set('Authorization', `Bearer ${token}`)
          .expect(200)
      ).body[0].progress;
      expect(creditAfterEdit).toMatchObject({
        distinctItemsToday: creditBeforeEdit.distinctItemsToday,
        xpToday: creditBeforeEdit.xpToday,
      });
      reviewed = {
        availableAudio,
        studied,
        acceptedQuestion,
        acceptedAssessment,
        pendingStudy,
        creditBeforeEdit,
        revised,
      };
    });

    it('redacts deleted content and rejects stale context after an Environment switch', async () => {
      const {
        token,
        env,
        headers,
        candidateId,
        saved,
        detail,
        collection,
        itemPath,
      } = base;
      const {
        availableAudio,
        studied,
        acceptedQuestion,
        acceptedAssessment,
        pendingStudy,
        creditBeforeEdit,
        revised,
      } = reviewed;
      const privateProfile = await request(app.getHttpServer())
        .get('/api/v1/me/profile')
        .set(headers)
        .expect(200);
      expect(privateProfile.body).toMatchObject({
        totalXp: 5,
        totalSavedWords: 1,
        environments: [
          { id: env.body.id, language: 'EN', xp: 5, savedWords: 1 },
        ],
      });
      await request(app.getHttpServer())
        .get('/api/v1/pronunciations')
        .set(headers)
        .query({ itemId: saved.body.itemId, contentVersion: 2 })
        .expect(409);
      await request(app.getHttpServer())
        .get(availableAudio.body.playbackUrl)
        .set(headers)
        .expect(409);
      await request(app.getHttpServer())
        .patch(itemPath)
        .set(headers)
        .send({ term: 'wrong' })
        .expect(428);
      await request(app.getHttpServer())
        .patch(itemPath)
        .set(headers)
        .set('If-Match', detail.headers.etag)
        .send({
          term: 'bowl',
          duplicateReview: { decision: 'CREATE_NEW', reviewedCandidates: [] },
        })
        .expect(412);
      await request(app.getHttpServer())
        .post(`${itemPath}/deletion-confirmations`)
        .set(headers)
        .set('If-Match', detail.headers.etag)
        .send({ confirmDeletion: true })
        .expect(412);
      await request(app.getHttpServer())
        .post(`${itemPath}/deletion-confirmations`)
        .set(headers)
        .set('If-Match', revised.headers.etag)
        .send({ confirmDeletion: true })
        .expect(204);
      await request(app.getHttpServer()).get(itemPath).set(headers).expect(404);
      const redactedHistory = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/practice-history`)
        .set(headers)
        .expect(200);
      expect(redactedHistory.body.items[0]).toMatchObject({
        assessmentId: acceptedAssessment.body.assessmentId,
        itemId: null,
        redacted: true,
      });
      const redactedStudy = await request(app.getHttpServer())
        .get(`/api/v1/study-sessions/${studied.body.id}`)
        .set(headers)
        .expect(200);
      expect(redactedStudy.body.questions[0]).toMatchObject({
        front: '',
        status: 'ANSWERED',
      });
      expect(redactedStudy.body.questions[0]).not.toHaveProperty('itemId');
      await request(app.getHttpServer())
        .post(
          `/api/v1/study-sessions/${pendingStudy.body.id}/questions/${pendingStudy.body.questions[0].id}/reveal`,
        )
        .set(headers)
        .send({ expectedVersion: 1 })
        .expect(409);
      await request(app.getHttpServer())
        .put(
          `/api/v1/study-sessions/${studied.body.id}/questions/${acceptedQuestion}/assessment`,
        )
        .set(headers)
        .send({ rating: 'NOT_REMEMBERED', expectedVersion: 1 })
        .expect(409);
      await request(app.getHttpServer())
        .get(availableAudio.body.playbackUrl)
        .set(headers)
        .expect(404);
      expect(
        (
          await request(app.getHttpServer())
            .get(`/api/v1/environments/${env.body.id}/collections`)
            .set(headers)
            .expect(200)
        ).body.items,
      ).toEqual(
        expect.arrayContaining([
          expect.objectContaining({ id: collection.body.id, itemCount: 0 }),
        ]),
      );
      expect(
        (
          await request(app.getHttpServer())
            .get('/api/v1/me/environments')
            .set('Authorization', `Bearer ${token}`)
            .expect(200)
        ).body[0].progress,
      ).toMatchObject({
        distinctItemsToday: creditBeforeEdit.distinctItemsToday,
        xpToday: creditBeforeEdit.xpToday,
      });
      const secondEnvironment = await request(app.getHttpServer())
        .post('/api/v1/me/environments')
        .set('Authorization', `Bearer ${token}`)
        .set('Idempotency-Key', randomUUID())
        .send({ language: 'JA', goal: 10 })
        .expect(201);
      const switched = await request(app.getHttpServer())
        .put('/api/v1/me/active-environment')
        .set('Authorization', `Bearer ${token}`)
        .send({
          environmentId: secondEnvironment.body.id,
          expectedContextVersion: '1',
        })
        .expect(200);
      expectLocalResponse('E03', 200, switched.body);
      await request(app.getHttpServer())
        .post(`/api/v1/environments/${env.body.id}/collections`)
        .set(headers)
        .send({ name: 'Stale context write' })
        .expect(409);
      const switchedBack = await request(app.getHttpServer())
        .put('/api/v1/me/active-environment')
        .set('Authorization', `Bearer ${token}`)
        .send({
          environmentId: env.body.id,
          expectedContextVersion: switched.body.contextVersion,
        })
        .expect(200);
      const restoredCollections = await request(app.getHttpServer())
        .get(`/api/v1/environments/${env.body.id}/collections`)
        .set('Authorization', `Bearer ${token}`)
        .set('X-Environment-Context-Version', switchedBack.body.contextVersion)
        .expect(200);
      expectLocalResponse('L02', 200, restoredCollections.body);
      expect(
        restoredCollections.body.items.map(
          (item: { name: string }) => item.name,
        ),
      ).not.toContain('Stale context write');
      vocabularyFixtures.delete(`EN:${candidateId}`);
      ttsFixtures.delete(
        JSON.stringify([
          'VOCABULARY_ITEM',
          saved.body.itemId,
          'EN',
          'cup',
          null,
          2,
        ]),
      );
    });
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
    expectLocalResponse('I11', 200, session.body);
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
    await request(app.getHttpServer())
      .post(`/api/v1/collections/${collectionId}/deletion-confirmations`)
      .set(headers)
      .set('If-Match', '"collection-3"')
      .send({ confirmDeletion: true })
      .expect(412);
    await request(app.getHttpServer())
      .post(`/api/v1/collections/${collectionId}/deletion-confirmations`)
      .set(headers)
      .set('If-Match', '"collection-4"')
      .send({ confirmDeletion: true })
      .expect(204);
    expect(
      (
        await request(app.getHttpServer())
          .get(`/api/v1/environments/${environmentId}/collections`)
          .set(headers)
          .expect(200)
      ).body.items,
    ).not.toEqual(
      expect.arrayContaining([expect.objectContaining({ id: collectionId })]),
    );
    expect(
      await prisma.vocabularyItem.count({ where: { id: items[1].id } }),
    ).toBe(1);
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
      status: 'ACTIVE',
      absoluteExpiresAt: login.body.absoluteExpiresAt,
      idleExpiresAt: expect.any(String),
    });
    expect(
      new Date(session.body.idleExpiresAt as string).getTime(),
    ).toBeGreaterThan(Date.now());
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
