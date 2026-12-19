const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { runCountOnly } = require('./gemini-count-tokens.cjs');
const { buildGeminiCountTokensRequest } = require('../dist/modules/camera/gemini-object-detection.adapter.js');

const names = [
  '01_single.jpg', '02_multi.jpg', '03_repeated.jpg',
  '04_occlusion.jpg', '05_viewpoint.jpg', '06_none.jpg',
];

function fixture(overrides = {}) {
  const manifest = {
    images: names.map((fileName, index) => {
      const raw = Buffer.from(`synthetic-${index}`);
      return {
        imageId: `smoke-0${index + 1}`,
        fileName,
        sha256: createHash('sha256').update(raw).digest('hex'),
        sourceKind: 'synthetic',
        creatorOrGenerator: 'test generator',
        rightsEvidence: 'test rights attestation',
        orientedWidth: 1,
        orientedHeight: 1,
        evaluationUseAllowed: true,
        adultOperatorConfirmed: true,
        noPersonalDataConfirmed: true,
        noPeopleOrSensitiveAttributesConfirmed: true,
      };
    }),
  };
  const settings = {
    APP_ENV: 'development',
    GEMINI_API_KEY: 'fake-test-key',
    GEMINI_PILOT_MODE: 'off',
    GEMINI_PILOT_OWNER_APPROVED: 'false',
    GEMINI_FREE_TIER_VERIFIED: 'true',
    GEMINI_BILLING_DISABLED_VERIFIED: 'true',
    GEMINI_MODEL_QUOTA_VERIFIED: 'true',
    GEMINI_PILOT_RPM: '2',
    GEMINI_PILOT_INPUT_TPM_REMAINING: '250000',
    GEMINI_PILOT_RPD_REMAINING: '20',
  };
  return {
    settings,
    manifest,
    readImage: async (fileName) => Buffer.from(`synthetic-${names.indexOf(fileName)}`),
    normalize: async (raw) => ({ bytes: raw, width: 1, height: 1 }),
    buildRequest: buildGeminiCountTokensRequest,
    writeProgress: async () => {},
    sleep: async () => {},
    ...overrides,
  };
}

test('counts only six approved images, sequentially, with the generation prompt and schema', async () => {
  const calls = [];
  const waits = [];
  const options = fixture({
    fetchImpl: async (url, init) => {
      calls.push({ url, init });
      return { ok: true, status: 200, json: async () => ({ totalTokens: 1200 + calls.length }) };
    },
    sleep: async (ms) => { waits.push(ms); },
  });
  const result = await runCountOnly(options);
  assert.equal(result.attempts.length, 6);
  assert.deepEqual(result.attempts.map((a) => a.totalTokens), [1201, 1202, 1203, 1204, 1205, 1206]);
  assert.deepEqual(waits, [30000, 30000, 30000, 30000, 30000]);
  assert.equal(calls.length, 6);
  const saved = JSON.stringify(result);
  assert.ok(!saved.includes('fake-test-key'));
  assert.ok(!saved.includes('inlineData'));
  assert.ok(!saved.includes('synthetic-'));
  for (const call of calls) {
    assert.match(call.url, /^https:\/\/generativelanguage\.googleapis\.com\/v1beta\/models\/gemini-3\.8-flash:countTokens$/);
    assert.equal(call.init.method, 'POST');
    assert.equal(call.init.redirect, 'error');
    assert.equal(call.init.headers['x-goog-api-key'], 'fake-test-key');
    const body = JSON.parse(call.init.body);
    assert.equal(body.generateContentRequest.model, 'models/gemini-3.8-flash');
    assert.equal(body.generateContentRequest.generationConfig.responseMimeType, 'application/json');
    assert.ok(body.generateContentRequest.generationConfig.responseJsonSchema);
    assert.equal(body.generateContentRequest.contents.length, 1);
    assert.equal(body.generateContentRequest.contents[0].parts.length, 2);
  }
});

test('stops on quota failure without retry or a second image', async () => {
  let calls = 0;
  const progress = [];
  const options = fixture({
    fetchImpl: async () => { calls++; return { ok: false, status: 429 }; },
    writeProgress: async (value) => { progress.push(structuredClone(value)); },
  });
  await assert.rejects(runCountOnly(options), /COUNT_QUOTA_EXHAUSTED/);
  assert.equal(calls, 1);
  assert.equal(progress.at(-1).attempts.length, 1);
  assert.equal(progress.at(-1).attempts[0].status, 'COUNT_QUOTA_EXHAUSTED');
});

test('rejects a nonnumeric token count without counting another image', async () => {
  let calls = 0;
  const options = fixture({
    fetchImpl: async () => {
      calls++;
      return { ok: true, status: 200, json: async () => ({ totalTokens: '1200' }) };
    },
  });
  await assert.rejects(runCountOnly(options), /COUNT_RESPONSE_INVALID/);
  assert.equal(calls, 1);
});

test('requires disabled inference flags before any image read or request', async () => {
  let reads = 0;
  let calls = 0;
  const options = fixture({
    readImage: async () => { reads++; return Buffer.alloc(1); },
    fetchImpl: async () => { calls++; throw new Error('unexpected'); },
  });
  options.settings.GEMINI_PILOT_MODE = 'smoke';
  await assert.rejects(runCountOnly(options), /COUNT_GATE_CLOSED/);
  assert.equal(reads, 0);
  assert.equal(calls, 0);
});
