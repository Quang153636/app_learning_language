import { ModerationService } from '../src/modules/moderation/moderation.service';
import { ModerationRetentionWorker } from '../src/modules/moderation/moderation-retention.worker';
import { D11SafetyController } from './d11-safety.controller';
import { D11InteractionController } from './d11-interaction.controller';
import { D11ContentController } from './d11-content.controller';
import { CommunityDeletionModule } from '../src/flows/community-deletion/community-deletion.module';
import { ModerationSafetyService } from '../src/modules/moderation/moderation-safety.service';
import { ModerationModule } from '../src/modules/moderation/moderation.module';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import { CommunityAccessService } from '../src/modules/community/community-access.service';
import { CommunityContentService } from '../src/modules/community/community-content.service';
import type { Prisma } from '../src/platform/persistence/generated/client';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';
import { Test } from '@nestjs/testing';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { AppModule } from '../src/app.module';
import { configureHttp } from '../src/platform/http/configure-http';
import { PersistenceModule } from '../src/platform/persistence/persistence.module';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { IdentityAccessModule } from '../src/modules/identity-access/identity-access.module';
import { CommunityModule } from '../src/modules/community/community.module';
import { LearningEnvironmentModule } from '../src/modules/learning-environment/learning-environment.module';
import {
  CommunityPolicyService,
  POLICY_PUBLICATION,
  eligibleRulesVersion,
  type PolicyBundle,
  type PolicyPublication,
} from '../src/modules/profile/community-policy.service';
import {
  CommunityPolicyController,
  CommunityAcceptanceController,
} from '../src/modules/profile/community-policy.controller';
import {
  CommunityFeedController,
  CommunityPostReadController,
} from '../src/modules/community/community-read.controller';
import { COMMUNITY_RULES } from '../src/modules/community/community-access.service';

describe('D11 isolated HTTP harness (not runtime registration)', () => {
  let app: INestApplication;
  let db: PrismaService;
  let bundle: PolicyBundle | null;
  const ids: string[] = [];
  async function actor(age = 'DECLARED_ADULT', role?: 'D' | 'E' | 'F') {
    const id = randomUUID();
    ids.push(id);
    const now = new Date();
    const token = randomBytes(32).toString('hex');
    await db.account.create({
      data: {
        id,
        contactEmail: `${id}@example.test`,
        contactEmailVerifiedAt: now,
        displayName: role ? `D11 ${role}` : 'Synthetic',
        status: 'ACTIVE',
      },
    });
    await db.profile.create({
      data: {
        accountId: id,
        displayName: role ? `D11 ${role}` : 'Synthetic',
        ageEligibility: age,
        ageDeclaredAt: now,
      },
    });
    await db.authSession.create({
      data: {
        accountId: id,
        secretDigest: createHash('sha256').update(token).digest('hex'),
        issuedAt: now,
        lastUserActivityAt: now,
        absoluteExpiresAt: new Date(now.getTime() + 7 * 86400000),
        idleSeconds: 86400,
        rememberMe: false,
      },
    });
    const env = await db.learningEnvironment.create({
      data: { accountId: id, languageCode: 'EN' },
    });
    await db.environmentGoal.create({
      data: { environmentId: env.id, currentGoal: 10 },
    });
    await db.activeEnvironment.create({
      data: {
        accountId: id,
        environmentId: env.id,
        contextVersion: 1n,
        selectedAt: now,
      },
    });
    return { id, token, env: env.id };
  }
  beforeAll(async () => {
    const publication: PolicyPublication = {
      current: () => bundle,
      // Synthetic test versions only. No registered v3 Account or real consent in this harness.
      hasRegistrationEvidence: async (id, terms, privacy) =>
        ids.includes(id) &&
        terms === 'test-terms' &&
        privacy === 'test-privacy',
    };
    const module = await Test.createTestingModule({
      imports: [
        AppModule,
        ModerationModule,
        PersistenceModule,
        IdentityAccessModule,
        CommunityModule,
        CommunityDeletionModule,
        LearningEnvironmentModule,
      ],
      controllers: [
        D11SafetyController,
        D11InteractionController,
        D11ContentController,
        CommunityPolicyController,
        CommunityAcceptanceController,
        CommunityFeedController,
        CommunityPostReadController,
      ],
      providers: [
        {
          provide: ModerationSafetyService,
          inject: [
            PrismaService,
            CommunityContentService,
            CommunityAccessService,
            AccountAccessService,
          ],
          useFactory: (
            db: PrismaService,
            content: CommunityContentService,
            access: CommunityAccessService,
            accounts: AccountAccessService,
          ) => new ModerationSafetyService(db, content, access, accounts),
        },
        CommunityPolicyService,
        { provide: POLICY_PUBLICATION, useValue: publication },
      ],
    })
      .overrideProvider(ModerationRetentionWorker)
      .useFactory({
        inject: [ModerationService],
        factory: (service: ModerationService) =>
          new ModerationRetentionWorker(service, () =>
            app.get(ModerationSafetyService).purgeExpired(),
          ),
      })
      .overrideProvider(COMMUNITY_RULES)
      .useValue({
        currentVersion: (id: string, tx: Prisma.TransactionClient) =>
          eligibleRulesVersion(publication, id, tx),
      })
      .compile();
    app = module.createNestApplication();
    configureHttp(app);
    await app.init();
    db = app.get(PrismaService);
  });
  beforeEach(() => {
    bundle = {
      terms: { version: 'test-terms', text: 'Test terms' },
      privacy: { version: 'test-privacy', text: 'Test privacy' },
      communityRules: { version: 'test-rules', text: 'Test Rules' },
    };
  });
  afterAll(async () => {
    if (db) {
      await db.operationReceipt.deleteMany({ where: { scopeId: { in: ids } } });
      await db.moderationCase.deleteMany({
        where: { reporterAccountId: { in: ids } },
      });
      await db.communityInteraction.deleteMany({
        where: { actorAccountId: { in: ids } },
      });
      await db.communityPost.updateMany({
        where: { authorAccountId: { in: ids } },
        data: { acceptedRevisionId: null },
      });
      await db.communityComment.updateMany({
        where: { authorAccountId: { in: ids } },
        data: { acceptedRevisionId: null },
      });
      await db.communityContentRevision.deleteMany({
        where: { authorAccountId: { in: ids } },
      });
      await db.communityComment.deleteMany({
        where: { authorAccountId: { in: ids } },
      });
      await db.communityPost.deleteMany({
        where: { authorAccountId: { in: ids } },
      });
      await db.accountBlock.deleteMany({
        where: { blockerAccountId: { in: ids } },
      });
      await db.profilePolicyAction.deleteMany({
        where: { accountId: { in: ids } },
      });
      await db.activeEnvironment.deleteMany({
        where: { accountId: { in: ids } },
      });
      await db.environmentGoal.deleteMany({
        where: { environment: { accountId: { in: ids } } },
      });
      await db.learningEnvironment.deleteMany({
        where: { accountId: { in: ids } },
      });
      await db.authSession.deleteMany({ where: { accountId: { in: ids } } });
      await db.profile.deleteMany({ where: { accountId: { in: ids } } });
      await db.account.deleteMany({ where: { id: { in: ids } } });
    }
    await app?.close();
  });
  it('requires a real session and explicit current Rules before feed access', async () => {
    const a = await actor();
    const b = await actor();
    const auth = `Bearer ${a.token}`;
    const read = () =>
      request(app.getHttpServer())
        .get(`/api/v1/environments/${a.env}/community/feed`)
        .set('Authorization', auth)
        .set('X-Environment-Context-Version', '1');
    await request(app.getHttpServer())
      .get('/api/v1/policies/current')
      .expect(200);
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .send({ rulesVersion: 'test-rules' })
      .expect(401);
    await read().expect(403);
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .set('Authorization', auth)
      .send({ rulesVersion: 'old' })
      .expect(409);
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .set('Authorization', auth)
      .send({ rulesVersion: 'test-rules' })
      .expect(201);
    expect((await read().expect(200)).body.items).toEqual([]);
    await request(app.getHttpServer())
      .get(`/api/v1/environments/${b.env}/community/feed`)
      .set('Authorization', auth)
      .set('X-Environment-Context-Version', '1')
      .expect(409);
    bundle = null;
    await read().expect(403);
    await request(app.getHttpServer())
      .get('/api/v1/policies/current')
      .expect(503);
  });
  it('reads the exact isolated v3 texts but cannot turn earlier consent into access or a Rules action', async () => {
    const a = await actor();
    const auth = `Bearer ${a.token}`;
    const accept = (rulesVersion: string) =>
      request(app.getHttpServer())
        .post('/api/v1/me/community-rule-acceptances')
        .set('Authorization', auth)
        .send({ rulesVersion });
    await accept('test-rules').expect(201);
    const quoted = (name: string, index: number, sha: string) => {
      const doc = readFileSync(
        resolve(__dirname, '../../../FE/docs', `PHASE_D11_LOCAL_${name}.md`),
        'utf8',
      );
      const text = doc
        .split(/^## /mu)
        [index].split(/\r?\n/u)
        .filter((line) => line.startsWith('>'))
        .map((line) => line.replace(/^> ?/u, ''))
        .join('\n');
      expect(createHash('sha256').update(text).digest('hex')).toBe(sha);
      return text;
    };
    bundle = {
      terms: {
        version: 'local-test-terms-2026-12-22-v3',
        text: quoted(
          'TERMS_PRIVACY_PROPOSAL',
          1,
          '0647faf98a8aa6ee987e20b48f228e9a5a67dcd24cd637b2b7310f7eeb751e21',
        ),
      },
      privacy: {
        version: 'local-test-privacy-2026-12-22-v3',
        text: quoted(
          'TERMS_PRIVACY_PROPOSAL',
          2,
          '216fc8eb694e95971beb80bd89b2e7ed2418f14710723f847d74900731c50cee',
        ),
      },
      communityRules: {
        version: 'local-test-community-rules-2026-12-22-v1',
        text: quoted(
          'COMMUNITY_RULES_DRAFT',
          1,
          'a288892b360eb0c8c064875b67665fbc0bd69c763bc56348b2113c36993eb325',
        ),
      },
    };
    expect(
      (
        await request(app.getHttpServer())
          .get('/api/v1/policies/current')
          .expect(200)
      ).body,
    ).toEqual(bundle);
    // Keep the earlier synthetic Rules version while changing Terms/Privacy to exercise the independent gate.
    bundle.communityRules = { version: 'test-rules', text: 'Test Rules' };
    await request(app.getHttpServer())
      .get(`/api/v1/environments/${a.env}/community/feed`)
      .set('Authorization', auth)
      .set('X-Environment-Context-Version', '1')
      .expect(403);
    await accept('test-rules').expect(403);
    expect(
      await db.profilePolicyAction.count({ where: { accountId: a.id } }),
    ).toBe(1);
  });
  it('does not grant access to minors, missing context, or hidden detail/comments', async () => {
    const a = await actor('UNDER_18');
    const auth = `Bearer ${a.token}`;
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .set('Authorization', auth)
      .send({ rulesVersion: 'test-rules' })
      .expect(201);
    await request(app.getHttpServer())
      .get(`/api/v1/environments/${a.env}/community/feed`)
      .set('Authorization', auth)
      .set('X-Environment-Context-Version', '1')
      .expect(403);
    await request(app.getHttpServer())
      .put(`/api/v1/community/posts/${randomUUID()}/like`)
      .set('Authorization', auth)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-0"')
      .send({})
      .expect(403);
    await request(app.getHttpServer())
      .get(`/api/v1/environments/${a.env}/community/feed`)
      .set('Authorization', auth)
      .expect(428);
    await request(app.getHttpServer())
      .get('/api/v1/environments/not-a-uuid/community/feed')
      .set('Authorization', auth)
      .set('X-Environment-Context-Version', '1')
      .expect(400);
    const b = await actor();
    const bearer = `Bearer ${b.token}`;
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .set('Authorization', bearer)
      .send({ rulesVersion: 'test-rules' })
      .expect(201);
    for (const suffix of ['', '/comments'])
      await request(app.getHttpServer())
        .get(`/api/v1/community/posts/${randomUUID()}${suffix}`)
        .set('Authorization', bearer)
        .set('X-Environment-Context-Version', '1')
        .expect(404);
  });
  it('C14 issues before block and accepts one private receipt with strict scope and expiration', async () => {
    const [a, b, c] = await Promise.all([actor(), actor(), actor()]);
    const http = app.getHttpServer();
    const send = (who: typeof a, path: string, body: object, version = '1') =>
      request(http)
        .post('/api/v1/community/' + path)
        .set('Authorization', 'Bearer ' + who.token)
        .set('X-Environment-Context-Version', version)
        .send(body);
    const post = await db.communityPost.create({
      data: {
        authorAccountId: a.id,
        originEnvironmentId: a.env,
        languageCode: 'EN',
        visibility: 'PENDING',
      },
    });
    const rev = await db.communityContentRevision.create({
      data: {
        postId: post.id,
        authorAccountId: a.id,
        originEnvironmentId: a.env,
        revisionNo: 1,
        title: 'Class',
        body: 'No disclosure',
        status: 'ACCEPTED',
        decidedAt: new Date(),
      },
    });
    await db.communityPost.update({
      where: { id: post.id },
      data: {
        acceptedRevisionId: rev.id,
        visibility: 'VISIBLE',
        title: rev.title,
        body: rev.body,
      },
    });
    const body = {
      targetKind: 'POST',
      targetId: post.id,
      targetVersion: post.version,
      acceptedRevisionId: rev.id,
    };
    await request(http)
      .post('/api/v1/community/report-references')
      .send(body)
      .expect(401);
    await send(b, 'report-references', body).expect(403);
    for (const who of [a, b, c])
      await request(http)
        .post('/api/v1/me/community-rule-acceptances')
        .set('Authorization', 'Bearer ' + who.token)
        .send({ rulesVersion: 'test-rules' })
        .expect(201);
    await send(b, 'report-references', body, '2').expect(409);
    await send(b, 'report-references', { ...body, email: 'invalid' }).expect(
      400,
    );
    await send(a, 'report-references', body).expect(404);
    const issued = await send(b, 'report-references', body).expect(201);
    expect(issued.headers['cache-control']).toBe('no-store');
    expect(Object.keys(issued.body).sort()).toEqual(['expiresAt', 'reference']);
    const intent = {
      targetKind: 'ACCOUNT',
      targetAccountId: a.id,
      reference: issued.body.reference,
      submissionKey: randomUUID(),
      reasonCode: 'SPAM',
    };
    await send(c, 'reports', intent).expect(404);
    await request(http)
      .put('/api/v1/me/blocked-accounts/' + a.id)
      .set('Authorization', 'Bearer ' + b.token)
      .set('If-Match', '"block-0"')
      .send({})
      .expect(200);
    await send(b, 'report-references', body).expect(404);
    const [one, two] = await Promise.all([
      send(b, 'reports', intent).expect(202),
      send(b, 'reports', intent).expect(202),
    ]);
    expect(one.body).toEqual(two.body);
    expect(Object.keys(one.body).sort()).toEqual(['id', 'status']);
    await send(b, 'reports', { ...intent, reasonCode: 'OTHER' }).expect(409);
    const direct = {
      targetKind: 'POST',
      targetId: post.id,
      targetRevisionId: rev.id,
      targetVersion: post.version,
      submissionKey: randomUUID(),
      reasonCode: 'SPAM',
    };
    await send(c, 'reports', direct).expect(202);
    await send(c, 'reports', {
      ...direct,
      reasonCode: 'PRIVACY',
      submissionKey: randomUUID(),
    }).expect(202);
    const inbox = (who: typeof a, cursor?: string) =>
      request(http)
        .get('/api/v1/me/moderation-cases')
        .set('Authorization', 'Bearer ' + who.token)
        .query({ limit: 1, cursor });
    await request(http).get('/api/v1/me/moderation-cases').expect(401);
    expect((await inbox(a).expect(200)).body).toEqual({
      items: [],
      nextCursor: null,
    });
    expect((await inbox(b).expect(200)).body.items).toEqual([
      { ...one.body, kind: 'REPORT' },
    ]);
    const page = (await inbox(c).expect(200)).body;
    expect(page.items).toHaveLength(1);
    expect(page.nextCursor).toEqual(expect.any(String));
    const end = (await inbox(c, page.nextCursor).expect(200)).body;
    expect(end.nextCursor).toBeNull();
    expect(end.items).toHaveLength(1);
    expect(end.items[0].id).not.toEqual(page.items[0].id);
    await inbox(b, page.nextCursor).expect(400);
    await inbox(c, page.nextCursor + 'x').expect(400);
    await request(http)
      .get('/api/v1/me/moderation-cases?limit=51')
      .set('Authorization', 'Bearer ' + b.token)
      .expect(400);
    await send(c, 'reports', { ...direct, reference: intent.reference }).expect(
      400,
    );
    await db.moderationReportReference.updateMany({
      where: { reporterAccountId: b.id },
      data: { createdAt: new Date(0), expiresAt: new Date(86400000) },
    });
    await send(b, 'reports', intent).expect(404);
    const retention = app.get(ModerationRetentionWorker);
    await Promise.all([retention.tick(), retention.tick()]);
    expect(
      await db.moderationReportReference.count({
        where: { reporterAccountId: b.id },
      }),
    ).toBe(0);
    expect(
      await db.moderationCase.count({ where: { reporterAccountId: b.id } }),
    ).toBe(1);
  });
  it('C14 bounds U16 attempts by account and emits Retry-After without punishing another account', async () => {
    const a = await actor(),
      b = await actor();
    const mine = (user: typeof a) =>
      request(app.getHttpServer())
        .get('/api/v1/me/moderation-cases')
        .set('Authorization', 'Bearer ' + user.token);
    for (let i = 0; i < 12; i++) await mine(a).expect(200);
    const refused = await mine(a).expect(429);
    expect(Number(refused.headers['retry-after'])).toBeGreaterThan(0);
    expect(refused.body.code).toBe('RATE_LIMITED');
    await mine(b).expect(200);
  });
  it('returns accepted author attribution only and isolates reciprocal block from a third Account', async () => {
    const textFixture = JSON.parse(readFileSync(resolve(__dirname, 'fixtures/d11-community-text.json'), 'utf8')) as {
      authorRole: string; commenterRole: string; languageCode: string;
      post: { title: string; body: string }; comment: { body: string };
    };
    expect(textFixture).toMatchObject({ authorRole: 'D', commenterRole: 'E', languageCode: 'EN' });
    const [a, b, c] = await Promise.all([actor('DECLARED_ADULT', 'D'), actor('DECLARED_ADULT', 'E'), actor('DECLARED_ADULT', 'F')]);
    for (const user of [a, b, c])
      await request(app.getHttpServer())
        .post('/api/v1/me/community-rule-acceptances')
        .set('Authorization', `Bearer ${user.token}`)
        .send({ rulesVersion: 'test-rules' })
        .expect(201);
    const postKey = randomUUID();
    const submitPost = (body: string) => request(app.getHttpServer())
      .post(`/api/v1/environments/${a.env}/community/posts`)
      .set('Authorization', `Bearer ${a.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('Idempotency-Key', postKey)
      .send({ title: 'New synthetic lesson', body });
    const [firstPost, replayPost] = await Promise.all([submitPost('Pending text').expect(201), submitPost('Pending text').expect(201)]);
    expect(replayPost.body.id).toBe(firstPost.body.id);
    expect(firstPost.body.visibility).toBe('PENDING');
    await submitPost('Changed intent').expect(409);
    await request(app.getHttpServer())
      .post(`/api/v1/community/posts/${firstPost.body.id}/deletion-confirmations`)
      .set('Authorization', `Bearer ${a.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"post-1"')
      .send({ confirmed: true })
      .expect(204);
    expect(await db.communityPost.findUnique({ where: { id: firstPost.body.id } })).toBeNull();
    const post = await db.communityPost.create({
      data: {
        authorAccountId: a.id,
        originEnvironmentId: a.env,
        languageCode: 'EN',
        visibility: 'PENDING',
      },
    });
    const revision = await db.communityContentRevision.create({
      data: {
        postId: post.id,
        authorAccountId: a.id,
        originEnvironmentId: a.env,
        revisionNo: 1,
        title: textFixture.post.title,
        body: textFixture.post.body,
        status: 'ACCEPTED',
        decidedAt: new Date(),
      },
    });
    await db.communityPost.update({
      where: { id: post.id },
      data: {
        acceptedRevisionId: revision.id,
        visibility: 'VISIBLE',
        title: textFixture.post.title,
        body: textFixture.post.body,
      },
    });
    const rejected = await db.communityPost.create({ data: {
      authorAccountId: a.id, originEnvironmentId: a.env, languageCode: 'EN', visibility: 'PENDING',
    } });
    await db.communityContentRevision.create({ data: {
      postId: rejected.id, authorAccountId: a.id, originEnvironmentId: a.env,
      revisionNo: 1, title: 'Rejected synthetic', body: 'Invisible rejected body', status: 'REJECTED', decidedAt: new Date(),
    } });
    const hidden = await db.communityPost.create({ data: {
      authorAccountId: a.id, originEnvironmentId: a.env, languageCode: 'EN', visibility: 'HIDDEN',
    } });
    const hiddenRevision = await db.communityContentRevision.create({ data: {
      postId: hidden.id, authorAccountId: a.id, originEnvironmentId: a.env,
      revisionNo: 1, title: 'Hidden synthetic', body: 'Invisible hidden body', status: 'ACCEPTED', decidedAt: new Date(),
    } });
    await db.communityPost.update({ where: { id: hidden.id }, data: { acceptedRevisionId: hiddenRevision.id } });
    const feed = await request(app.getHttpServer())
      .get(`/api/v1/environments/${b.env}/community/feed`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    expect(feed.body.items.map((item: { id: string }) => item.id)).toContain(post.id);
    expect(feed.body.items.map((item: { id: string }) => item.id)).not.toContain(rejected.id);
    expect(feed.body.items.map((item: { id: string }) => item.id)).not.toContain(hidden.id);
    for (const excluded of [rejected.id, hidden.id]) await request(app.getHttpServer())
      .get(`/api/v1/community/posts/${excluded}`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(404);
    const commentKey = randomUUID();
    const submitComment = (body: string) => request(app.getHttpServer())
      .post(`/api/v1/community/posts/${post.id}/comments`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('Idempotency-Key', commentKey)
      .send({ body });
    const firstComment = await submitComment('Pending comment').expect(201);
    expect((await submitComment('Pending comment').expect(201)).body.id).toBe(firstComment.body.id);
    await submitComment('Another comment').expect(409);
    await request(app.getHttpServer())
      .delete(`/api/v1/community/comments/${firstComment.body.id}`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"comment-1"')
      .expect(204);
    expect(await db.communityComment.findUnique({ where: { id: firstComment.body.id } })).toBeNull();
    const detail = (user: typeof a) =>
      request(app.getHttpServer())
        .get(`/api/v1/community/posts/${post.id}`)
        .set('Authorization', `Bearer ${user.token}`)
        .set('X-Environment-Context-Version', '1');
    const response = await detail(b).expect(200);
    expect(response.body.acceptedRevisionId).toBe(revision.id);
    expect(response.body.author).toEqual({
      accountId: a.id,
      displayName: 'D11 D',
      avatar: null,
    });
    expect(JSON.stringify(response.body)).not.toContain('@example.test');
    const edited = await request(app.getHttpServer())
      .patch(`/api/v1/community/posts/${post.id}`)
      .set('Authorization', `Bearer ${a.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"post-1"')
      .send({ title: 'Updated synthetic lesson', body: 'Pending revision text' })
      .expect(202);
    expect(edited.body).toMatchObject({ status: 'PENDING', revisionNo: 2, version: 2 });
    expect((await detail(b).expect(200)).body.body).toBe(textFixture.post.body);
    const comment = await db.communityComment.create({ data: {
      postId: post.id, authorAccountId: b.id, originEnvironmentId: b.env,
      visibility: 'PENDING',
    } });
    const commentRevision = await db.communityContentRevision.create({ data: {
      commentId: comment.id, authorAccountId: b.id, originEnvironmentId: b.env,
      revisionNo: 1, body: textFixture.comment.body, status: 'ACCEPTED', decidedAt: new Date(),
    } });
    await db.communityComment.update({ where: { id: comment.id }, data: {
      acceptedRevisionId: commentRevision.id, body: textFixture.comment.body, visibility: 'VISIBLE',
    } });
    const commentEdit = await request(app.getHttpServer())
      .patch(`/api/v1/community/comments/${comment.id}`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"comment-1"')
      .send({ body: 'Pending comment edit' })
      .expect(202);
    expect(commentEdit.body).toMatchObject({ status: 'PENDING', revisionNo: 2, version: 2 });
    const visibleComments = await request(app.getHttpServer())
      .get(`/api/v1/community/posts/${post.id}/comments`)
      .set('Authorization', `Bearer ${c.token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    expect(visibleComments.body.items[0].body).toBe(textFixture.comment.body);
    const like = await request(app.getHttpServer())
      .put(`/api/v1/community/posts/${post.id}/like`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-0"')
      .send({})
      .expect(200);
    expect(like.body).toMatchObject({ postId: post.id, kind: 'LIKE', active: true, version: 1 });
    await request(app.getHttpServer())
      .delete(`/api/v1/community/posts/${post.id}/like`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-1"')
      .expect(204);
    await request(app.getHttpServer())
      .put(`/api/v1/community/posts/${post.id}/like`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-0"')
      .send({})
      .expect(412);
    const bookmark = await request(app.getHttpServer())
      .put(`/api/v1/community/posts/${post.id}/bookmark`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-0"')
      .send({})
      .expect(200);
    expect(bookmark.body).toMatchObject({ kind: 'BOOKMARK', active: true, version: 1 });
    await request(app.getHttpServer())
      .delete(`/api/v1/community/posts/${post.id}/bookmark`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('If-Match', '"interaction-1"')
      .expect(204);
    await request(app.getHttpServer())
      .get(`/api/v1/community/posts/${post.id}/comments`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .expect(200);
    await request(app.getHttpServer())
      .put(`/api/v1/me/blocked-accounts/${a.id}`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('If-Match', '"block-0"')
      .send({})
      .expect(200);
    await detail(b).expect(404);
    await detail(c).expect(200);
    await request(app.getHttpServer())
      .get(`/api/v1/environments/${b.env}/community/feed`)
      .set('Authorization', `Bearer ${b.token}`)
      .set('X-Environment-Context-Version', '1')
      .query({ hasImage: 'yes' })
      .expect(400);
  });
  it('bounds synthetic Post submissions per authenticated Account', async () => {
    const a = await actor('DECLARED_ADULT', 'D');
    await request(app.getHttpServer())
      .post('/api/v1/me/community-rule-acceptances')
      .set('Authorization', `Bearer ${a.token}`)
      .send({ rulesVersion: 'test-rules' })
      .expect(201);
    const submit = () => request(app.getHttpServer())
      .post(`/api/v1/environments/${a.env}/community/posts`)
      .set('Authorization', `Bearer ${a.token}`)
      .set('X-Environment-Context-Version', '1')
      .set('Idempotency-Key', randomUUID())
      .send({ title: 'Synthetic bounded post', body: 'Local text only' });
    for (let i = 0; i < 8; i++) await submit().expect(201);
    const limited = await submit().expect(429);
    expect(limited.body.code).toBe('RATE_LIMITED');
    expect(Number(limited.headers['retry-after'])).toBeGreaterThan(0);
  });
});
