// Internal six-image harness. It is never imported by the Nest application.
const { readFile, writeFile, stat } = require('node:fs/promises');
const { createHash, randomUUID } = require('node:crypto');
const { join } = require('node:path');
const dotenv = require('dotenv');

const root = join(__dirname, '..');
const pilotRoot = join(root, '.temp', 'gemini-smoke');
const expectedNames = [
  '01_single.jpg', '02_multi.jpg', '03_repeated.jpg',
  '04_occlusion.jpg', '05_viewpoint.jpg', '06_none.jpg',
];
const safeFailureCodes = new Set([
  'AI_QUOTA_EXHAUSTED', 'OUTCOME_UNKNOWN', 'AI_UNAVAILABLE',
  'PILOT_REQUEST_LIMIT', 'PILOT_HALTED', 'REQUEST_INVALIDATED',
  'DETECTION_INVALID', 'AI_USAGE_MISSING', 'AI_RESERVATION_EXCEEDED',
  'PILOT_QUOTA_BUDGET_INSUFFICIENT',
]);
const safeTransportCategories = new Set([
  'CLIENT_ABORT_OR_TIMEOUT', 'HTTP_5XX', 'HTTP_OTHER',
  'NETWORK_OR_TLS', 'OTHER_TRANSPORT',
]);

function sha256(bytes) {
  return createHash('sha256').update(bytes).digest('hex');
}

function assertManifest(manifest) {
  if (!manifest || !Array.isArray(manifest.images) || manifest.images.length !== 6 ||
    manifest.reviewStatus !== 'OWNER_ACCEPTED_FOR_SMOKE_2026-12-17')
    throw new Error('SIX_IMAGE_MANIFEST_REQUIRED');
  const ids = new Set();
  for (let i = 0; i < 6; i++) {
    const item = manifest.images[i];
    if (!item || typeof item !== 'object' || typeof item.imageId !== 'string' ||
      !/^[a-z0-9_-]{1,40}$/u.test(item.imageId) || ids.has(item.imageId) ||
      item.fileName !== expectedNames[i] ||
      typeof item.sha256 !== 'string' || !/^[a-f0-9]{64}$/u.test(item.sha256))
      throw new Error('IMAGE_ID_INVALID');
    ids.add(item.imageId);
    if (item.sourceKind !== 'synthetic' || !item.creatorOrGenerator || !item.rightsEvidence ||
      item.evaluationUseAllowed !== true || item.adultOperatorConfirmed !== true ||
      item.noPersonalDataConfirmed !== true || item.noPeopleOrSensitiveAttributesConfirmed !== true ||
      item.groundTruthReviewStatus !== 'OWNER_ACCEPTED_FOR_SMOKE_2026-12-17')
      throw new Error('IMAGE_RIGHTS_NOT_VERIFIED');
    if (!Number.isSafeInteger(item.orientedWidth) || item.orientedWidth < 1 ||
      !Number.isSafeInteger(item.orientedHeight) || item.orientedHeight < 1 ||
      !Array.isArray(item.conditionTags) || !Array.isArray(item.annotations))
      throw new Error('GROUND_TRUTH_INVALID');
    const instanceIds = new Set();
    for (const annotation of item.annotations) {
      if (!annotation || typeof annotation.instanceId !== 'string' || !annotation.instanceId ||
        instanceIds.has(annotation.instanceId) || typeof annotation.label !== 'string' ||
        !annotation.label || annotation.eligible !== true || !Array.isArray(annotation.xywh) ||
        annotation.xywh.length !== 4 || !annotation.xywh.every((n) => Number.isFinite(n) && n >= 0) ||
        annotation.xywh[2] <= 0 || annotation.xywh[3] <= 0 ||
        annotation.xywh[0] + annotation.xywh[2] > item.orientedWidth ||
        annotation.xywh[1] + annotation.xywh[3] > item.orientedHeight)
        throw new Error('GROUND_TRUTH_INVALID');
      instanceIds.add(annotation.instanceId);
    }
  }
}

function validateTokenEvidence({ manifest, counts, evidence, images,
  manifestSha256, countArtifactSha256, requestConfigSha256, reservation }) {
  const stale = () => { throw new Error('PILOT_TOKEN_EVIDENCE_STALE'); };
  const hex = (value) => typeof value === 'string' && /^[a-f0-9]{64}$/u.test(value);
  if (!manifest || !Array.isArray(manifest.images) || manifest.images.length !== 6 ||
    !counts || counts.model !== 'gemini-3.8-flash' ||
    !Array.isArray(counts.attempts) || counts.attempts.length !== 6 ||
    !evidence || evidence.version !== 1 || evidence.model !== 'gemini-3.8-flash' ||
    evidence.countStartedAt !== counts.startedAt ||
    !hex(manifestSha256) || !hex(countArtifactSha256) || !hex(requestConfigSha256) ||
    evidence.manifestSha256 !== manifestSha256 ||
    evidence.countArtifactSha256 !== countArtifactSha256 ||
    evidence.requestConfigSha256 !== requestConfigSha256 ||
    !Array.isArray(evidence.images) || evidence.images.length !== 6 ||
    !Array.isArray(images) || images.length !== 6 || reservation !== 3000)
    stale();
  for (let i = 0; i < 6; i++) {
    const item = manifest.images[i];
    const counted = counts.attempts[i];
    const pinned = evidence.images[i];
    const image = images[i];
    if (!item || !counted || !pinned || !image ||
      counted.status !== 'COUNTED' ||
      !Number.isSafeInteger(counted.totalTokens) || counted.totalTokens < 1 ||
      counted.totalTokens > reservation ||
      counted.imageId !== item.imageId || counted.sha256 !== item.sha256 ||
      counted.orientedWidth !== item.orientedWidth || counted.orientedHeight !== item.orientedHeight ||
      pinned.imageId !== item.imageId || !hex(pinned.orientedSha256) ||
      image.imageId !== item.imageId || image.orientedSha256 !== pinned.orientedSha256 ||
      image.oriented.width !== item.orientedWidth || image.oriented.height !== item.orientedHeight)
      stale();
  }
}

async function runSmoke({ images, config, createDetector, writeResult, sleep }) {
  if (!Array.isArray(images) || images.length !== 6 || config?.reservation !== 3000 ||
    config.rpm !== 2 || !Number.isSafeInteger(config.inputTpmRemaining) ||
    !Number.isSafeInteger(config.rpdRemaining) || config.inputTpmRemaining < 18000 ||
    config.rpdRemaining < 6)
    throw new Error('PILOT_QUOTA_BUDGET_INSUFFICIENT');
  let actualUsage;
  const detector = createDetector((tokens) => { actualUsage = tokens; });
  let remainingTpm = config.inputTpmRemaining;
  let remainingRpd = config.rpdRemaining;
  const results = { model: 'gemini-3.8-flash', startedAt: new Date().toISOString(), attempts: [] };
  await writeResult(results);
  for (const image of images) {
    actualUsage = undefined;
    const started = performance.now();
    try {
      const candidates = await detector.detect({ requestId: randomUUID(), generation: 1,
        orientedJpeg: image.oriented.bytes, width: image.oriented.width, height: image.oriented.height });
      if (!Number.isSafeInteger(actualUsage) || actualUsage < 1)
        throw new Error('AI_USAGE_MISSING');
      if (actualUsage > config.reservation)
        throw new Error('AI_RESERVATION_EXCEEDED');
      remainingTpm -= actualUsage;
      remainingRpd--;
      const remainingAttempts = 6 - results.attempts.length - 1;
      if (remainingTpm < remainingAttempts * config.reservation || remainingRpd < remainingAttempts)
        throw new Error('PILOT_QUOTA_BUDGET_INSUFFICIENT');
      results.attempts.push({ imageId: image.imageId,
        status: candidates.length ? 'DETECTED' : 'NO_RESULT',
        inputTokens: actualUsage, latencyMs: Math.round(performance.now() - started), candidates });
    } catch (error) {
      const status = error && safeFailureCodes.has(error.message) ? error.message : 'OUTCOME_UNKNOWN';
      const transportCategory = status === 'OUTCOME_UNKNOWN' &&
        error && safeTransportCategories.has(error.transportCategory)
        ? error.transportCategory : undefined;
      results.attempts.push({ imageId: image.imageId, status,
        ...(transportCategory ? { transportCategory } : {}),
        ...(Number.isSafeInteger(actualUsage) && actualUsage > 0 ? { inputTokens: actualUsage } : {}),
        latencyMs: Math.round(performance.now() - started) });
      await writeResult(results);
      throw new Error('PILOT_STOPPED_AFTER_FAILURE');
    }
    await writeResult(results);
    if (results.attempts.length < 6) await sleep(30_000);
  }
  return results;
}

async function main() {
  if (process.argv.length !== 3 || process.argv[2] !== '--owner-approved-smoke')
    throw new Error('OWNER_APPROVED_SMOKE_FLAG_REQUIRED');
  const settings = dotenv.parse(await readFile(join(root, '.env')));
  const { parseGeminiPilotConfig, createGeminiPilotAdapter } = require('../dist/modules/camera/gemini-pilot.factory.js');
  const { normalizeCameraImage } = require('../dist/modules/camera/domain/camera-image.js');
  const { buildGeminiCountTokensRequest } = require('../dist/modules/camera/gemini-object-detection.adapter.js');
  const config = parseGeminiPilotConfig(settings);
  const manifestBytes = await readFile(join(pilotRoot, 'manifest.json'));
  const countBytes = await readFile(join(pilotRoot, 'token-counts.json'));
  const evidenceBytes = await readFile(join(pilotRoot, 'token-reservation-evidence.json'));
  const manifest = JSON.parse(manifestBytes.toString('utf8'));
  const counts = JSON.parse(countBytes.toString('utf8'));
  const evidence = JSON.parse(evidenceBytes.toString('utf8'));
  assertManifest(manifest);
  try { await stat(join(pilotRoot, 'results.json')); throw new Error('PILOT_RESULTS_ALREADY_EXIST'); }
  catch (error) { if (error.code !== 'ENOENT') throw error; }
  const images = [];
  for (const item of manifest.images) {
    const raw = await readFile(join(pilotRoot, item.fileName));
    if (sha256(raw) !== item.sha256) throw new Error('IMAGE_DIGEST_MISMATCH');
    const oriented = await normalizeCameraImage(raw, 'image/jpeg');
    if (oriented.width !== item.orientedWidth || oriented.height !== item.orientedHeight)
      throw new Error('IMAGE_ORIENTATION_MISMATCH');
    images.push({ imageId: item.imageId, oriented, orientedSha256: sha256(oriented.bytes) });
  }
  validateTokenEvidence({ manifest, counts, evidence, images,
    manifestSha256: sha256(manifestBytes), countArtifactSha256: sha256(countBytes),
    requestConfigSha256: sha256(JSON.stringify(buildGeminiCountTokensRequest(Buffer.alloc(0)))),
    reservation: config.reservation });
  let firstWrite = true;
  const result = await runSmoke({ images, config,
    createDetector: (onUsage) => createGeminiPilotAdapter(settings, undefined, onUsage),
    writeResult: async (value) => {
      await writeFile(join(pilotRoot, 'results.json'), JSON.stringify(value, null, 2),
        firstWrite ? { flag: 'wx', mode: 0o600 } : { mode: 0o600 });
      firstWrite = false;
    },
    sleep: (ms) => new Promise((resolve) => setTimeout(resolve, ms)),
  });
  process.stdout.write(`Six-image smoke complete: ${result.attempts.length} attempts.\n`);
}

module.exports = { validateTokenEvidence, runSmoke };
if (require.main === module) main().catch((error) => {
  const code = error && typeof error.message === 'string' && /^[A-Z0-9_]{3,60}$/u.test(error.message)
    ? error.message : 'PILOT_PREFLIGHT_FAILED';
  process.stderr.write(`Gemini smoke stopped: ${code}\n`);
  process.exitCode = 1;
});
