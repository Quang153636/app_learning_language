// Internal six-image harness. It is never imported by the Nest application or test suites.
const { readFile, writeFile, stat } = require('node:fs/promises');
const { createHash, randomUUID } = require('node:crypto');
const { join } = require('node:path');
const dotenv = require('dotenv');

const root = join(__dirname, '..');
const pilotRoot = join(root, '.temp', 'gemini-smoke');
const manifestPath = join(pilotRoot, 'manifest.json');
const resultPath = join(pilotRoot, 'results.json');
const safeFailureCodes = new Set(['AI_QUOTA_EXHAUSTED', 'OUTCOME_UNKNOWN', 'AI_UNAVAILABLE', 'PILOT_REQUEST_LIMIT', 'REQUEST_INVALIDATED', 'DETECTION_INVALID']);

function positive(name) {
  const value = Number(process.env[name]);
  if (!Number.isSafeInteger(value) || value < 1) throw new Error(`${name}_REQUIRED`);
  return value;
}

function assertManifest(manifest) {
  if (!manifest || !Array.isArray(manifest.images) || manifest.images.length !== 6) throw new Error('SIX_IMAGE_MANIFEST_REQUIRED');
  const ids = new Set();
  for (const item of manifest.images) {
    if (!item || typeof item !== 'object' || typeof item.imageId !== 'string' || !/^[a-z0-9_-]{1,40}$/u.test(item.imageId) || ids.has(item.imageId)) throw new Error('IMAGE_ID_INVALID');
    ids.add(item.imageId);
    if (typeof item.fileName !== 'string' || !/^[a-z0-9_-]+\.(jpg|jpeg|png)$/iu.test(item.fileName)) throw new Error('IMAGE_FILENAME_INVALID');
    if (typeof item.sha256 !== 'string' || !/^[a-f0-9]{64}$/iu.test(item.sha256)) throw new Error('IMAGE_DIGEST_INVALID');
    if (!['synthetic', 'self-owned'].includes(item.sourceKind) || !item.creatorOrGenerator || !item.rightsEvidence || item.evaluationUseAllowed !== true || item.adultOperatorConfirmed !== true || item.noPersonalDataConfirmed !== true || item.noPeopleOrSensitiveAttributesConfirmed !== true) throw new Error('IMAGE_RIGHTS_NOT_VERIFIED');
    if (!Number.isSafeInteger(item.orientedWidth) || item.orientedWidth < 1 || !Number.isSafeInteger(item.orientedHeight) || item.orientedHeight < 1 || !Array.isArray(item.conditionTags) || !Array.isArray(item.annotations)) throw new Error('GROUND_TRUTH_INVALID');
    const instanceIds = new Set();
    for (const annotation of item.annotations) {
      if (!annotation || typeof annotation.instanceId !== 'string' || !annotation.instanceId || instanceIds.has(annotation.instanceId) || typeof annotation.label !== 'string' || !annotation.label || typeof annotation.eligible !== 'boolean' || !Array.isArray(annotation.xywh) || annotation.xywh.length !== 4 || !annotation.xywh.every((n) => Number.isFinite(n) && n >= 0) || annotation.xywh[2] <= 0 || annotation.xywh[3] <= 0 || annotation.xywh[0] + annotation.xywh[2] > item.orientedWidth || annotation.xywh[1] + annotation.xywh[3] > item.orientedHeight) throw new Error('GROUND_TRUTH_INVALID');
      instanceIds.add(annotation.instanceId);
    }
  }
}

async function main() {
  if (process.argv[2] !== '--owner-approved-smoke' || process.argv.length !== 3) throw new Error('OWNER_APPROVED_SMOKE_FLAG_REQUIRED');
  dotenv.config({ path: join(root, '.env'), quiet: true });
  const rpm = positive('GEMINI_PILOT_RPM');
  const tpmRemaining = positive('GEMINI_PILOT_INPUT_TPM_REMAINING');
  const rpdRemaining = positive('GEMINI_PILOT_RPD_REMAINING');
  const tokensPerImage = positive('GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_UPPER_BOUND');
  if (rpdRemaining < 6 || tpmRemaining < 6 * tokensPerImage) throw new Error('PILOT_QUOTA_BUDGET_INSUFFICIENT');
  const { createGeminiPilotAdapter } = require('../dist/modules/camera/gemini-pilot.factory.js');
  const { normalizeCameraImage } = require('../dist/modules/camera/domain/camera-image.js');
  const detector = createGeminiPilotAdapter(process.env);
  const manifest = JSON.parse(await readFile(manifestPath, 'utf8'));
  assertManifest(manifest);
  try { await stat(resultPath); throw new Error('PILOT_RESULTS_ALREADY_EXIST'); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  const images = [];
  for (const item of manifest.images) {
    const raw = await readFile(join(pilotRoot, item.fileName));
    if (createHash('sha256').update(raw).digest('hex') !== item.sha256.toLowerCase()) throw new Error('IMAGE_DIGEST_MISMATCH');
    const type = item.fileName.toLowerCase().endsWith('.png') ? 'image/png' : 'image/jpeg';
    const oriented = await normalizeCameraImage(raw, type);
    if (oriented.width !== item.orientedWidth || oriented.height !== item.orientedHeight) throw new Error('IMAGE_ORIENTATION_MISMATCH');
    images.push({ imageId: item.imageId, oriented });
  }
  const results = { model: 'gemini-3.8-flash', startedAt: new Date().toISOString(), attempts: [] };
  await writeFile(resultPath, JSON.stringify(results, null, 2), { flag: 'wx', mode: 0o600 });
  for (const image of images) {
    const started = performance.now();
    try {
      const candidates = await detector.detect({ requestId: randomUUID(), generation: 1, orientedJpeg: image.oriented.bytes, width: image.oriented.width, height: image.oriented.height });
      results.attempts.push({ imageId: image.imageId, status: candidates.length ? 'DETECTED' : 'NO_RESULT', latencyMs: Math.round(performance.now() - started), candidates });
    } catch (error) {
      const status = error && safeFailureCodes.has(error.message) ? error.message : 'OUTCOME_UNKNOWN';
      results.attempts.push({ imageId: image.imageId, status, latencyMs: Math.round(performance.now() - started) });
      await writeFile(resultPath, JSON.stringify(results, null, 2), { mode: 0o600 });
      throw new Error('PILOT_STOPPED_AFTER_FAILURE');
    }
    await writeFile(resultPath, JSON.stringify(results, null, 2), { mode: 0o600 });
    if (results.attempts.length < 6) await new Promise((resolve) => setTimeout(resolve, Math.ceil(60_000 / rpm)));
  }
  process.stdout.write('Six-image smoke complete; inspect protected local results.json.\n');
}

main().catch((error) => {
  const code = error && typeof error.message === 'string' && /^[A-Z0-9_]{3,60}$/u.test(error.message) ? error.message : 'PILOT_PREFLIGHT_FAILED';
  process.stderr.write(`Gemini smoke stopped: ${code}\n`);
  process.exitCode = 1;
});
