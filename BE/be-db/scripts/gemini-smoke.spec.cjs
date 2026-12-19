const { test } = require('node:test');
const assert = require('node:assert/strict');
const { validateTokenEvidence, runSmoke } = require('./gemini-smoke.cjs');

const digest = (digit) => digit.repeat(64);
const manifest = { images: Array.from({ length: 6 }, (_, i) => ({
  imageId: `smoke-0${i + 1}`, fileName: `0${i + 1}.jpg`, sha256: digest(String(i + 1)),
  orientedWidth: 100, orientedHeight: 80,
})) };
const counts = { model: 'gemini-3.8-flash', startedAt: '2026-12-17T15:32:49.437Z',
  attempts: manifest.images.map((item) => ({ imageId: item.imageId, sha256: item.sha256,
    orientedWidth: 100, orientedHeight: 80, totalTokens: 1193, status: 'COUNTED' })),
};
const evidence = { version: 1, model: 'gemini-3.8-flash', countStartedAt: counts.startedAt,
  manifestSha256: digest('a'), countArtifactSha256: digest('b'), requestConfigSha256: digest('c'),
  images: manifest.images.map((item) => ({ imageId: item.imageId, orientedSha256: digest('d') })),
};
const images = manifest.images.map((item) => ({ imageId: item.imageId,
  oriented: { bytes: Buffer.from([0xff, 0xd8, 0xff]), width: 100, height: 80 },
  orientedSha256: digest('d'),
}));
const config = { reservation: 3000, rpm: 2, inputTpmRemaining: 18000, rpdRemaining: 6 };

test('accepts only matching count evidence for the approved six images and request', () => {
  const check = { manifest, counts, evidence, images,
    manifestSha256: digest('a'), countArtifactSha256: digest('b'), requestConfigSha256: digest('c'),
    reservation: 3000 };
  assert.doesNotThrow(() => validateTokenEvidence(check));
  assert.throws(() => validateTokenEvidence({ ...check, requestConfigSha256: digest('e') }), /PILOT_TOKEN_EVIDENCE_STALE/);
  assert.throws(() => validateTokenEvidence({ ...check, images: images.map((x, i) => i ? x : {
    ...x, orientedSha256: digest('e'),
  }) }), /PILOT_TOKEN_EVIDENCE_STALE/);
  assert.throws(() => validateTokenEvidence({ ...check, counts: { ...counts, model: 'other' } }), /PILOT_TOKEN_EVIDENCE_STALE/);
});

test('refuses insufficient quota before constructing a detector', async () => {
  let made = 0;
  await assert.rejects(runSmoke({ images, config: { ...config, inputTpmRemaining: 17999 },
    createDetector: () => { made++; return {}; }, writeResult: async () => {}, sleep: async () => {},
  }), /PILOT_QUOTA_BUDGET_INSUFFICIENT/);
  assert.equal(made, 0);
});

test('hard stops after missing usage or usage above reservation', async () => {
  for (const actual of [undefined, 3001]) {
    let sends = 0;
    const records = [];
    const createDetector = (onUsage) => ({ detect: async () => {
      sends++;
      if (actual !== undefined) onUsage(actual);
      return [];
    } });
    await assert.rejects(runSmoke({ images, config, createDetector,
      writeResult: async (r) => { records.push(structuredClone(r)); }, sleep: async () => {},
    }), /PILOT_STOPPED_AFTER_FAILURE/);
    assert.equal(sends, 1);
    assert.equal(records.at(-1).attempts.length, 1);
    assert.equal(records.at(-1).attempts[0].status,
      actual === undefined ? 'AI_USAGE_MISSING' : 'AI_RESERVATION_EXCEEDED');
  }
});

test('hard stops without a second send after quota or unknown outcome', async () => {
  for (const failure of ['AI_QUOTA_EXHAUSTED', 'OUTCOME_UNKNOWN']) {
    let sends = 0;
    const records = [];
    await assert.rejects(runSmoke({ images, config,
      createDetector: () => ({ detect: async () => { sends++; throw new Error(failure); } }),
      writeResult: async (r) => { records.push(structuredClone(r)); },
      sleep: async () => { throw new Error('SHOULD_NOT_RETRY'); },
    }), /PILOT_STOPPED_AFTER_FAILURE/);
    assert.equal(sends, 1);
    assert.equal(records.at(-1).attempts[0].status, failure);
  }
});

test('records only a whitelisted transport category for an unknown outcome', async () => {
  for (const [category, expected] of [
    ['HTTP_5XX', 'HTTP_5XX'],
    ['private-provider-message', undefined],
  ]) {
    const records = [];
    await assert.rejects(runSmoke({ images, config,
      createDetector: () => ({ detect: async () => {
        const error = new Error('OUTCOME_UNKNOWN');
        error.transportCategory = category;
        throw error;
      } }),
      writeResult: async (r) => { records.push(structuredClone(r)); }, sleep: async () => {},
    }), /PILOT_STOPPED_AFTER_FAILURE/);
    assert.equal(records.at(-1).attempts[0].transportCategory, expected);
    assert.equal(records.at(-1).attempts.length, 1);
  }
});

test('runs at most six sequential attempts at two RPM with usage recorded', async () => {
  let sends = 0;
  const waits = [];
  const result = await runSmoke({ images, config,
    createDetector: (onUsage) => ({ detect: async () => { sends++; onUsage(1193); return []; } }),
    writeResult: async () => {}, sleep: async (ms) => { waits.push(ms); },
  });
  assert.equal(sends, 6);
  assert.deepEqual(waits, [30000, 30000, 30000, 30000, 30000]);
  assert.equal(result.attempts.length, 6);
  assert.ok(result.attempts.every((x) => x.inputTokens === 1193));
});
