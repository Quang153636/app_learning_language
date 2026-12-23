const test = require('node:test');
const assert = require('node:assert/strict');
const { isolated, allowed, policies } = require('./d11-sandbox.cjs');
test('dedicated v3 loopback sandbox and no accidental dev/test reuse', () => {
  const config = isolated('a'.repeat(64), 'b'.repeat(64));
  assert.equal(new URL(config.DATABASE_URL).host, '127.0.0.1:55434');
  assert.equal(new URL(config.DATABASE_URL).pathname, '/lingolens_d11_test');
  assert.equal(config.AUTH_TERMS_VERSION, 'local-test-terms-2026-12-22-v3');
  assert.equal(config.AUTH_PRIVACY_VERSION, 'local-test-privacy-2026-12-22-v3');
  assert.equal(config.AUTH_SMTP_PORT, '1026');
  assert.throws(() => isolated('', ''));
  assert.equal(
    policies().communityRules.version,
    'local-test-community-rules-2026-12-22-v1',
  );
});
test('only onboarding, synthetic identities and explicit local actions', () => {
  assert(
    allowed('POST', '/api/v1/registrations/email', {
      email: 'd11-a@example.test',
      displayName: 'D11 A',
    }),
  );
  assert(
    !allowed('POST', '/api/v1/registrations/email', {
      email: 'd9-delete-sandbox-01@example.test',
    }),
  );
  assert(!allowed('POST', '/api/v1/community/reports', {}));
  assert(!allowed('POST', '/api/v1/moderation-cases/a/decisions', {}));
  assert(!allowed('GET', '/api/v1/environments/a/community/feed', {}));
  assert(allowed('POST', '/api/v1/me/community-rule-acceptances', {}));
  for (const alias of ['d', 'e', 'f']) {
    assert(allowed('POST', '/api/v1/registrations/email', {
      email: `d11-${alias}@example.test`, displayName: `D11 ${alias.toUpperCase()}`,
    }));
    assert(allowed('POST', '/api/v1/sessions', { email: `d11-${alias}@example.test` }));
  }
  assert(!allowed('POST', '/api/v1/registrations/email', {
    email: 'd11-g@example.test', displayName: 'D11 G',
  }));
});

test('R5 permits only guarded Identity and Environment bootstrap paths', () => {
  assert(allowed('POST', '/api/v1/sessions', { email: 'd11-d@example.test' }));
  assert(allowed('GET', '/api/v1/me/session', {}));
  assert(allowed('GET', '/api/v1/me/environments', {}));
  assert(allowed('POST', '/api/v1/me/environments', { language: 'EN' }));
  assert(allowed('PUT', '/api/v1/me/active-environment', { environmentId: 'test' }));
  for (const [method, route] of [
    ['PATCH', '/api/v1/me/environments/x/goal'],
    ['POST', '/api/v1/me/environments/x/deletion-confirmations'],
    ['GET', '/api/v1/environments/x/community/feed'],
    ['POST', '/api/v1/environments/x/community/posts'],
    ['PUT', '/api/v1/community/posts/x/like'],
  ]) assert(!allowed(method, route, {}));
});
