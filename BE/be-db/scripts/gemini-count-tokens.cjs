// Count-only internal pilot. The Nest application and automated suites never invoke main().
const { readFile, writeFile, stat } = require('node:fs/promises');
const { createHash } = require('node:crypto');
const { join } = require('node:path');
const dotenv = require('dotenv');

const root = join(__dirname, '..');
const pilotRoot = join(root, '.temp', 'gemini-smoke');
const expectedNames = [
  '01_single.jpg', '02_multi.jpg', '03_repeated.jpg',
  '04_occlusion.jpg', '05_viewpoint.jpg', '06_none.jpg',
];
const endpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.8-flash:countTokens';

function positive(value) {
  const n = Number(value);
  return Number.isSafeInteger(n) && n > 0;
}

function assertCountOnlyGate(settings) {
  if (
    settings.APP_ENV !== 'development' ||
    settings.GEMINI_PILOT_MODE !== 'off' ||
    settings.GEMINI_PILOT_OWNER_APPROVED !== 'false' ||
    settings.GEMINI_FREE_TIER_VERIFIED !== 'true' ||
    settings.GEMINI_BILLING_DISABLED_VERIFIED !== 'true' ||
    settings.GEMINI_MODEL_QUOTA_VERIFIED !== 'true' ||
    settings.GEMINI_PILOT_RPM !== '2' ||
    !positive(settings.GEMINI_PILOT_INPUT_TPM_REMAINING) ||
    !positive(settings.GEMINI_PILOT_RPD_REMAINING) ||
    Number(settings.GEMINI_PILOT_RPD_REMAINING) < 6 ||
    typeof settings.GEMINI_API_KEY !== 'string' ||
    !settings.GEMINI_API_KEY.trim() ||
    /\s/u.test(settings.GEMINI_API_KEY)
  ) throw new Error('COUNT_GATE_CLOSED');
}

function assertManifest(manifest) {
  if (!manifest || !Array.isArray(manifest.images) || manifest.images.length !== 6)
    throw new Error('COUNT_MANIFEST_INVALID');
  const ids = new Set();
  for (let i = 0; i < 6; i++) {
    const item = manifest.images[i];
    if (
      !item || item.fileName !== expectedNames[i] ||
      typeof item.imageId !== 'string' || !/^[a-z0-9_-]{1,40}$/u.test(item.imageId) || ids.has(item.imageId) ||
      typeof item.sha256 !== 'string' || !/^[a-f0-9]{64}$/u.test(item.sha256) ||
      !positive(item.orientedWidth) || !positive(item.orientedHeight) ||
      item.sourceKind !== 'synthetic' ||
      typeof item.creatorOrGenerator !== 'string' || !item.creatorOrGenerator.trim() ||
      typeof item.rightsEvidence !== 'string' || !item.rightsEvidence.trim() ||
      item.evaluationUseAllowed !== true ||
      item.adultOperatorConfirmed !== true ||
      item.noPersonalDataConfirmed !== true ||
      item.noPeopleOrSensitiveAttributesConfirmed !== true
    ) throw new Error('COUNT_MANIFEST_INVALID');
    ids.add(item.imageId);
  }
}

async function runCountOnly({
  settings, manifest, readImage, normalize, buildRequest,
  fetchImpl, writeProgress, sleep,
}) {
  assertCountOnlyGate(settings);
  assertManifest(manifest);
  const images = [];
  for (const item of manifest.images) {
    const raw = await readImage(item.fileName);
    if (createHash('sha256').update(raw).digest('hex') !== item.sha256)
      throw new Error('COUNT_IMAGE_DIGEST_MISMATCH');
    const oriented = await normalize(raw);
    if (oriented.width !== item.orientedWidth || oriented.height !== item.orientedHeight)
      throw new Error('COUNT_IMAGE_ORIENTATION_MISMATCH');
    images.push({ item, oriented });
  }

  const result = { model: 'gemini-3.8-flash', startedAt: new Date().toISOString(), attempts: [] };
  await writeProgress(result);
  for (const { item, oriented } of images) {
    const record = {
      imageId: item.imageId,
      sha256: item.sha256,
      orientedWidth: oriented.width,
      orientedHeight: oriented.height,
    };
    let response;
    try {
      response = await fetchImpl(endpoint, {
        method: 'POST',
        redirect: 'error',
        headers: {
          'Content-Type': 'application/json',
          'x-goog-api-key': settings.GEMINI_API_KEY,
        },
        body: JSON.stringify(buildRequest(oriented.bytes)),
        signal: AbortSignal.timeout(45_000),
      });
    } catch {
      result.attempts.push({ ...record, status: 'COUNT_OUTCOME_UNKNOWN' });
      await writeProgress(result);
      throw new Error('COUNT_OUTCOME_UNKNOWN');
    }
    if (!response.ok) {
      const status = response.status === 429 ? 'COUNT_QUOTA_EXHAUSTED'
        : [401, 403].includes(response.status) ? 'COUNT_ACCESS_DENIED'
          : 'COUNT_REQUEST_FAILED';
      result.attempts.push({ ...record, status });
      await writeProgress(result);
      throw new Error(status);
    }
    let totalTokens;
    try {
      const body = await response.json();
      totalTokens = body.totalTokens;
    } catch {
      totalTokens = undefined;
    }
    if (typeof totalTokens !== 'number' || !Number.isSafeInteger(totalTokens) || totalTokens < 1) {
      result.attempts.push({ ...record, status: 'COUNT_RESPONSE_INVALID' });
      await writeProgress(result);
      throw new Error('COUNT_RESPONSE_INVALID');
    }
    result.attempts.push({ ...record, status: 'COUNTED', totalTokens });
    await writeProgress(result);
    if (result.attempts.length < 6) await sleep(30_000);
  }
  return result;
}

async function main() {
  if (process.argv.length !== 3 || process.argv[2] !== '--owner-approved-count-only')
    throw new Error('COUNT_APPROVAL_FLAG_REQUIRED');
  const settings = dotenv.parse(await readFile(join(root, '.env')));
  assertCountOnlyGate(settings);
  const manifest = JSON.parse(await readFile(join(pilotRoot, 'manifest.json'), 'utf8'));
  assertManifest(manifest);
  try { await stat(join(pilotRoot, 'token-counts.json')); throw new Error('COUNT_RESULTS_ALREADY_EXIST'); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  const { normalizeCameraImage } = require('../dist/modules/camera/domain/camera-image.js');
  const { buildGeminiCountTokensRequest } = require('../dist/modules/camera/gemini-object-detection.adapter.js');
  let firstWrite = true;
  const result = await runCountOnly({
    settings, manifest,
    readImage: (fileName) => readFile(join(pilotRoot, fileName)),
    normalize: (raw) => normalizeCameraImage(raw, 'image/jpeg'),
    buildRequest: buildGeminiCountTokensRequest,
    fetchImpl: fetch,
    writeProgress: async (value) => {
      await writeFile(join(pilotRoot, 'token-counts.json'), JSON.stringify(value, null, 2),
        firstWrite ? { flag: 'wx', mode: 0o600 } : { mode: 0o600 });
      firstWrite = false;
    },
    sleep: (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
  });
  process.stdout.write(`Count-only completed: ${result.attempts.length} attempts.\n`);
}

module.exports = { runCountOnly };
if (require.main === module) main().catch((error) => {
  const code = error && typeof error.message === 'string' && /^COUNT_[A-Z0-9_]{3,60}$/u.test(error.message)
    ? error.message : 'COUNT_PREFLIGHT_FAILED';
  process.stderr.write(`Count-only stopped: ${code}\n`);
  process.exitCode = 1;
});
