// Dedicated test process. No AppModule, staff providers, content routes or .env overrides.
const fs = require('node:fs');
const path = require('node:path');
const { spawnSync } = require('node:child_process');
const { createHash, randomBytes } = require('node:crypto');
const root = path.resolve(__dirname, '..');
function policies() {
  function quoted(name, index, sha, version) {
    const doc = fs.readFileSync(
      path.resolve(root, '../../FE/docs', 'PHASE_D11_LOCAL_' + name + '.md'),
      'utf8',
    );
    const text = doc
      .split(/^## /mu)
      [index].split(/\r?\n/u)
      .filter((line) => line.startsWith('>'))
      .map((line) => line.replace(/^> ?/u, ''))
      .join('\n');
    if (
      !text.includes(version) ||
      createHash('sha256').update(text).digest('hex') !== sha
    )
      throw Error('Policy mismatch');
    return { version, text };
  }
  return {
    terms: quoted(
      'TERMS_PRIVACY_PROPOSAL',
      1,
      '0647faf98a8aa6ee987e20b48f228e9a5a67dcd24cd637b2b7310f7eeb751e21',
      'local-test-terms-2026-12-22-v3',
    ),
    privacy: quoted(
      'TERMS_PRIVACY_PROPOSAL',
      2,
      '216fc8eb694e95971beb80bd89b2e7ed2418f14710723f847d74900731c50cee',
      'local-test-privacy-2026-12-22-v3',
    ),
    communityRules: quoted(
      'COMMUNITY_RULES_DRAFT',
      1,
      'a288892b360eb0c8c064875b67665fbc0bd69c763bc56348b2113c36993eb325',
      'local-test-community-rules-2026-12-22-v1',
    ),
  };
}
function isolated(password, key) {
  if (
    ![password, key].every((v) => /^[a-f0-9]{64}$/.test(v)) ||
    password === key
  )
    throw Error('Invalid isolated keys');
  const docs = policies();
  const url =
    'postgresql://d11_user:' + password + '@127.0.0.1:55434/lingolens_d11_test';
  return {
    APP_ENV: 'test',
    PORT: '3011',
    DATABASE_URL: url,
    TEST_DATABASE_URL: url,
    AUTH_TERMS_VERSION: docs.terms.version,
    AUTH_PRIVACY_VERSION: docs.privacy.version,
    AUTH_HMAC_KEY: key,
    AUTH_SMTP_HOST: '127.0.0.1',
    AUTH_SMTP_PORT: '1026',
    GEMINI_PILOT_MODE: 'off',
    GEMINI_PILOT_OWNER_APPROVED: 'false',
    D7_LOCAL_AI_FIXTURE_MANIFEST: '',
    D9A1_LOCAL_TTS_FIXTURE_MANIFEST: '',
  };
}
function allowed(method, route, body) {
  if (method === 'GET')
    return [
      '/api/v1/health/live',
      '/api/v1/health/ready',
      '/api/v1/policies/current',
      '/api/v1/me/profile',
      '/api/v1/me/session',
      '/api/v1/me/environments',
    ].includes(route);
  if (method === 'DELETE') return route === '/api/v1/me/session';
  if (method === 'PUT') return route === '/api/v1/me/active-environment';
  if (method !== 'POST') return false;
  if (route === '/api/v1/me/environments') return true;
  if (['/api/v1/registrations/email', '/api/v1/sessions'].includes(route)) {
    const match = /^d11-([a-f])@example\.test$/.exec(body?.email);
    return (
      !!match &&
      (route.endsWith('sessions') ||
        body.displayName === 'D11 ' + match[1].toUpperCase())
    );
  }
  return (
    [
      '/api/v1/me/community-rule-acceptances',
      '/api/v1/me/age-declarations',
    ].includes(route) ||
    /^\/api\/v1\/registrations\/[a-f0-9-]{36}\/(verification-requests|email-verifications|completion)$/.test(
      route,
    )
  );
}
function configure() {
  const dir = path.resolve(root, '.temp/d11');
  fs.mkdirSync(dir, { recursive: true });
  function secret(name) {
    const file = path.join(dir, name);
    if (!fs.existsSync(file))
      fs.writeFileSync(file, randomBytes(32).toString('hex'), {
        flag: 'wx',
        mode: 0o600,
      });
    return fs.readFileSync(file, 'utf8');
  }
  const dev = require('dotenv').parse(
    fs.readFileSync(path.join(root, '.env')),
  ).DEV_DATABASE_URL;
  Object.assign(process.env, isolated(secret('db-key'), secret('auth-key')), {
    DEV_DATABASE_URL: dev,
    PRISMA_HIDE_UPDATE_MESSAGE: '1',
  });
  require('../dist/platform/config/app-config').loadAppConfig(process.env);
}
async function start() {
  const { Test } = require('@nestjs/testing');
  const { AppConfigModule } = require('../dist/platform/config/config.module');
  const {
    PersistenceModule,
  } = require('../dist/platform/persistence/persistence.module');
  const {
    PrismaService,
  } = require('../dist/platform/persistence/prisma.service');
  const { HealthModule } = require('../dist/platform/health/health.module');
  const {
    IdentityAccessModule,
    AUTH_MAIL,
    AUTH_SCREEN,
  } = require('../dist/modules/identity-access/identity-access.module');
  const {
    AuthService,
  } = require('../dist/modules/identity-access/auth.service');
  const { ProfileModule } = require('../dist/modules/profile/profile.module');
  const {
    EnvironmentLifecycleModule,
  } = require('../dist/flows/environment-lifecycle/environment-lifecycle.module');
  const {
    CommunityPolicyService,
    POLICY_PUBLICATION,
  } = require('../dist/modules/profile/community-policy.service');
  const {
    CommunityPolicyController,
    CommunityAcceptanceController,
  } = require('../dist/modules/profile/community-policy.controller');
  const docs = policies();
  const module = await Test.createTestingModule({
    imports: [
      AppConfigModule,
      PersistenceModule,
      HealthModule,
      IdentityAccessModule,
      ProfileModule,
      EnvironmentLifecycleModule,
    ],
    controllers: [CommunityPolicyController, CommunityAcceptanceController],
    providers: [
      CommunityPolicyService,
      {
        provide: POLICY_PUBLICATION,
        inject: [AuthService],
        useFactory: (auth) => ({
          current: () => docs,
          hasRegistrationEvidence: (id, t, p, tx) =>
            auth.hasRegistrationEvidence(tx, id, t, p),
        }),
      },
    ],
  })
    .overrideProvider(AuthService)
    .useFactory({
      inject: [PrismaService, AUTH_MAIL, AUTH_SCREEN],
      factory: (db, mail, screen) =>
        new AuthService(db, mail, screen, {
          hmacKey: Buffer.from(process.env.AUTH_HMAC_KEY, 'hex'),
          termsVersion: docs.terms.version,
          privacyVersion: docs.privacy.version,
          bindRegistrationEvidence: true,
        }),
    })
    .compile();
  const app = module.createNestApplication({
    bodyParser: false,
    logger: false,
  });
  const { configureHttp } = require('../dist/platform/http/configure-http');
  configureHttp(app);
  app.use(require('express').json({ limit: '8kb' }));
  app.use((req, res, next) => {
    if (
      req.headers.host !== '127.0.0.1:3011' ||
      req.headers.origin ||
      req.url.includes('?') ||
      !allowed(req.method, req.path, req.body)
    )
      return res.sendStatus(404);
    next();
  });
  await app.listen(3011, '127.0.0.1');
  console.log('D11 onboarding only - http://127.0.0.1:3011/api/v1');
}
function prisma(...args) {
  if (
    spawnSync(
      process.execPath,
      ['node_modules/prisma/build/index.js', ...args],
      { stdio: 'inherit' },
    ).status !== 0
  )
    throw Error();
}
async function deploy() {
  // Historical C6.3 sorts before its C6.1 prerequisite. Bootstrap empty D11 databases in two passes.
  const db = new (require('pg').Client)({
    connectionString: process.env.DATABASE_URL,
  });
  await db.connect();
  try {
    const fresh = (
      await db.query(
        "select to_regclass('public._prisma_migrations') is null as fresh",
      )
    ).rows[0].fresh;
    if (fresh) {
      const dir = fs.mkdtempSync(path.join(root, '.temp/d11/bootstrap-'));
      fs.copyFileSync('prisma/schema.prisma', path.join(dir, 'schema.prisma'));
      fs.cpSync('prisma/migrations', path.join(dir, 'migrations'), {
        recursive: true,
        filter: (p) => !p.includes('20261219104624_c63_notification_delivery'),
      });
      fs.writeFileSync(
        path.join(dir, 'prisma.config.ts'),
        "export default {schema:'schema.prisma', migrations:{path:'migrations'}, datasource:{url:process.env.DATABASE_URL}};",
      );
      prisma(
        'migrate',
        'deploy',
        '--config',
        path.join(dir, 'prisma.config.ts'),
      );
    }
  } finally {
    await db.end();
  }
  prisma('migrate', 'deploy');
  prisma('migrate', 'status');
  prisma(
    'migrate',
    'diff',
    '--from-config-datasource',
    '--to-schema',
    'prisma/schema.prisma',
    '--exit-code',
  );
}
async function main() {
  process.chdir(root);
  configure();
  const mode = process.argv[2];
  if (mode === 'setup') {
    if (
      spawnSync(
        'docker',
        [
          'compose',
          '-f',
          'compose.d11.yaml',
          'up',
          '-d',
          '--wait',
          '--pull',
          'never',
        ],
        { stdio: 'inherit' },
      ).status !== 0
    )
      throw Error();
    await deploy();
  } else if (mode === 'serve') await start();
  else throw Error();
}
module.exports = { policies, allowed, isolated };
if (require.main === module)
  main().catch(() => {
    console.error(
      'D11 sandbox failed closed. Check local build, Docker, isolated keys and loopback ports.',
    );
    process.exit(1);
  });
