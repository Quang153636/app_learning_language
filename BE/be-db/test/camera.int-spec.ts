import { createHash, randomUUID } from 'node:crypto';
import sharp from 'sharp';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { CameraMediaStore } from '../src/modules/camera/camera-media.store';
import { CameraService } from '../src/modules/camera/camera.service';
import { CameraWorker } from '../src/modules/camera/camera.worker';
import { FixtureObjectDetectionAdapter, type ObjectDetectionPort } from '../src/modules/camera/ai-ports';
import { DetectionProviderError } from '../src/modules/camera/detection-provider.error';

describe('C4 Camera with real PostgreSQL', () => {
  let prisma: PrismaService;
  let access: AccountAccessService;
  let environments: EnvironmentService;
  let media: CameraMediaStore;
  let now: Date;
  let detector: ObjectDetectionPort;
  let camera: CameraService;
  let worker: CameraWorker;
  const accounts: string[] = [];
  const image = sharp(Buffer.from('<svg width="100" height="50"><rect width="100" height="50" fill="white"/><rect x="10" y="5" width="20" height="35" fill="red"/><rect x="60" y="5" width="20" height="35" fill="red"/></svg>')).png().toBuffer();

  const boxes = [
    { instanceId: 'block-1', label: 'red block', box: { x1: 0.1, y1: 0.1, x2: 0.3, y2: 0.8 }, uncertainty: 'LOW' as const },
    { instanceId: 'block-2', label: 'red block', box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.8 }, uncertainty: 'MEDIUM' as const },
  ];

  function setup(value: ObjectDetectionPort) {
    detector = value;
    camera = new CameraService(prisma, environments, media, () => now);
    worker = new CameraWorker(prisma, access, environments, media, detector, () => now);
  }

  async function fixture() {
    const accountId = randomUUID();
    accounts.push(accountId);
    const issuedAt = now;
    await prisma.account.create({ data: { id: accountId, contactEmail: `${accountId}@example.test`, contactEmailVerifiedAt: issuedAt, status: 'ACTIVE' } });
    const session = await prisma.authSession.create({ data: { accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt, lastUserActivityAt: issuedAt, absoluteExpiresAt: new Date(issuedAt.getTime() + 7 * 86400_000), idleSeconds: 86400, rememberMe: false } });
    const environment = await prisma.learningEnvironment.create({ data: { accountId, languageCode: 'EN' } });
    await prisma.activeEnvironment.create({ data: { accountId, environmentId: environment.id, contextVersion: 1n, selectedAt: issuedAt } });
    return { actor: { accountId, sessionId: session.id } as AuthorizedAccountActor, environmentId: environment.id, sessionId: session.id };
  }

  async function submit(owner: Awaited<ReturnType<typeof fixture>>, requestKey = randomUUID()) {
    return camera.submit(owner.actor, owner.environmentId, 1n, requestKey, true, { buffer: await image, mimetype: 'image/png' });
  }

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
    access = new AccountAccessService();
    environments = new EnvironmentService(prisma, access);
    media = new CameraMediaStore(loadAppConfig(process.env));
  });
  beforeEach(() => { now = new Date(); setup({ detect: async () => boxes }); });
  afterAll(async () => {
    for (const accountId of accounts) {
      const requests = await prisma.cameraRequest.findMany({ where: { accountId } });
      const assets = await prisma.cameraMedia.findMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      for (const asset of assets) await media.remove(asset.privateObjectKey);
      await prisma.durableJob.deleteMany({ where: { sourceRef: { in: requests.map((r) => r.id) } } });
      await prisma.detectionCandidate.deleteMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      await prisma.cameraMedia.deleteMany({ where: { requestId: { in: requests.map((r) => r.id) } } });
      await prisma.cameraRequest.deleteMany({ where: { accountId } });
      await prisma.operationReceipt.deleteMany({ where: { scopeId: accountId } });
      await prisma.activeEnvironment.deleteMany({ where: { accountId } });
      await prisma.learningEnvironment.deleteMany({ where: { accountId } });
      await prisma.authSession.deleteMany({ where: { accountId } });
      await prisma.account.deleteMany({ where: { id: accountId } });
    }
    await prisma.$disconnect();
  });

  it('creates one receipt and keeps two distinct same-class instances selectable', async () => {
    const owner = await fixture();
    const key = randomUUID();
    const first = await submit(owner, key);
    const replay = await submit(owner, key);
    expect(replay.requestId).toBe(first.requestId);
    expect(replay.useExpiresAt).toBe(first.useExpiresAt);
    await worker.tick();
    const result = await camera.read(owner.actor, first.requestId, 1n);
    expect(result.status).toBe('DETECTED');
    expect(result.candidates).toHaveLength(2);
    expect(result.candidates[0].candidateId).not.toBe(result.candidates[1].candidateId);
    expect(result.candidates.map((c) => c.label)).toEqual(['red block', 'red block']);
    expect(await camera.select(owner.actor, first.requestId, 1n, result.version, result.candidates[1].candidateId)).toMatchObject({ label: 'red block', candidateId: result.candidates[1].candidateId });
    const selected = await camera.read(owner.actor, first.requestId, 1n);
    expect(await camera.select(owner.actor, first.requestId, 1n, selected.version, result.candidates[0].candidateId)).toMatchObject({ candidateId: result.candidates[0].candidateId });
    await expect(camera.submit(owner.actor, owner.environmentId, 1n, key, true, { buffer: Buffer.from('bad'), mimetype: 'image/png' })).rejects.toMatchObject({ code: 'IMAGE_INVALID' });
  });

  it('waits for an in-flight detection when an explicit tick overlaps another tick', async () => {
    const owner = await fixture();
    const capture = await submit(owner);
    let releaseDetection!: () => void;
    let detectionStarted!: () => void;
    const started = new Promise<void>((resolve) => { detectionStarted = resolve; });
    const held = new Promise<void>((resolve) => { releaseDetection = resolve; });
    setup({ detect: async () => {
      detectionStarted();
      await held;
      return boxes;
    } });
    const first = worker.tick();
    await started;
    const overlapping = worker.tick();
    let overlappingSettled = false;
    void overlapping.then(() => { overlappingSettled = true; });
    try {
      await new Promise<void>((resolve) => setImmediate(resolve));
      expect(overlappingSettled).toBe(false);
    } finally {
      releaseDetection();
      await Promise.all([first, overlapping]);
    }
    const result = await camera.read(owner.actor, capture.requestId, 1n);
    expect(result.status).toBe('DETECTED');
    expect(result.candidates).toHaveLength(2);
  });

  it('rejects revoked origin session and late result after a context switch', async () => {
    const owner = await fixture();
    const capture = await submit(owner);
    let resolve!: (value: unknown) => void;
    setup({ detect: async () => new Promise((done) => { resolve = done; }) });
    const processing = worker.processPending();
    for (let i = 0; i < 50 && !resolve; i++) await new Promise((done) => setTimeout(done, 10));
    expect(resolve).toBeDefined();
    const second = await prisma.learningEnvironment.create({ data: { accountId: owner.actor.accountId, languageCode: 'JA' } });
    await environments.switchActive(owner.actor, second.id, 1n);
    resolve(boxes);
    await processing;
    expect((await prisma.cameraRequest.findUniqueOrThrow({ where: { id: capture.requestId } })).status).toBe('INVALIDATED');
    await expect(camera.read(owner.actor, capture.requestId, 1n)).rejects.toThrow();
    const owner2 = await fixture();
    const capture2 = await submit(owner2);
    await prisma.authSession.update({ where: { id: owner2.sessionId }, data: { revokedAt: now } });
    await worker.tick();
    expect((await prisma.cameraRequest.findUniqueOrThrow({ where: { id: capture2.requestId } })).status).toBe('INVALIDATED');
  });

  it('expires image use at minute 60 and removes active copy without extending on retry', async () => {
    const owner = await fixture();
    const capture = await submit(owner);
    const row = await prisma.cameraRequest.findUniqueOrThrow({ where: { id: capture.requestId } });
    const asset = await prisma.cameraMedia.findUniqueOrThrow({ where: { requestId_variant: { requestId: capture.requestId, variant: 'ORIENTED' } } });
    expect((await media.read(asset.privateObjectKey)).length).toBeGreaterThan(0);
    now = new Date(row.receivedAt.getTime() + 60 * 60 * 1000);
    await worker.cleanup();
    const cleaned = await prisma.cameraRequest.findUniqueOrThrow({ where: { id: capture.requestId } });
    expect(cleaned.status).toBe('EXPIRED');
    expect((await prisma.cameraMedia.findUniqueOrThrow({ where: { id: asset.id } })).deletedAt).not.toBeNull();
    await expect(camera.retry(owner.actor, capture.requestId, 1n, capture.version)).rejects.toThrow();
  });

  it('reports malformed provider output separately and retries only after a known failure', async () => {
    const owner = await fixture();
    setup({ detect: async () => [{ instanceId: 'bad', label: 'cup', box: { x1: -1, y1: 0, x2: 1, y2: 1 }, uncertainty: 'LOW' }] });
    const capture = await submit(owner);
    await worker.tick();
    const failed = await camera.read(owner.actor, capture.requestId, 1n);
    expect(failed).toMatchObject({ status: 'FAILED', failureCode: 'DETECTION_INVALID' });
    setup({ detect: async () => boxes });
    await camera.retry(owner.actor, capture.requestId, 1n, failed.version);
    await worker.tick();
    expect((await camera.read(owner.actor, capture.requestId, 1n)).status).toBe('DETECTED');
  });

  it('reports an unregistered local image as fixture unavailable without candidates', async () => {
    const owner = await fixture();
    setup(new FixtureObjectDetectionAdapter());
    const capture = await submit(owner);
    await worker.tick();
    expect(await camera.read(owner.actor, capture.requestId, 1n)).toMatchObject({
      status: 'FAILED',
      failureCode: 'DEVELOPMENT_FIXTURE_UNAVAILABLE',
      candidates: [],
    });
  });

  it('reports quota separately and blocks retry after an unknown provider outcome', async () => {
    const owner = await fixture();
    setup({ detect: async () => { throw new DetectionProviderError('AI_QUOTA_EXHAUSTED'); } });
    const quotaCapture = await submit(owner);
    await worker.tick();
    expect(await camera.read(owner.actor, quotaCapture.requestId, 1n)).toMatchObject({ status: 'FAILED', failureCode: 'AI_QUOTA_EXHAUSTED' });

    setup({ detect: async () => { throw new DetectionProviderError('OUTCOME_UNKNOWN'); } });
    const unknownCapture = await submit(owner);
    await worker.tick();
    const unknown = await camera.read(owner.actor, unknownCapture.requestId, 1n);
    expect(unknown).toMatchObject({ status: 'FAILED', failureCode: 'OUTCOME_UNKNOWN' });
    await expect(camera.retry(owner.actor, unknownCapture.requestId, 1n, unknown.version)).rejects.toMatchObject({ code: 'OUTCOME_NOT_RECONCILED' });
  });

  it('serializes concurrent identical submissions and rejects a changed image under the same key', async () => {
    const owner = await fixture();
    const key = randomUUID();
    const [first, second] = await Promise.all([submit(owner, key), submit(owner, key)]);
    expect(first.requestId).toBe(second.requestId);
    expect(await prisma.cameraRequest.count({ where: { accountId: owner.actor.accountId } })).toBe(1);
    const different = await sharp({ create: { width: 24, height: 12, channels: 3, background: '#000' } }).png().toBuffer();
    await expect(camera.submit(owner.actor, owner.environmentId, 1n, key, true, { buffer: different, mimetype: 'image/png' }))
      .rejects.toMatchObject({ code: 'IDEMPOTENCY_KEY_REUSE' });
  });

  it('marks a stalled job as unknown rather than automatically repeating inference', async () => {
    const owner = await fixture();
    const capture = await submit(owner);
    await prisma.cameraRequest.update({ where: { id: capture.requestId }, data: { status: 'PROCESSING', processingStartedAt: new Date(now.getTime() - 3 * 60_000) } });
    await prisma.durableJob.updateMany({ where: { sourceRef: capture.requestId }, data: { status: 'RUNNING' } });
    await worker.tick();
    const failed = await camera.read(owner.actor, capture.requestId, 1n);
    expect(failed).toMatchObject({ status: 'FAILED', failureCode: 'OUTCOME_UNKNOWN' });
    await expect(camera.retry(owner.actor, capture.requestId, 1n, failed.version)).rejects.toMatchObject({ code: 'OUTCOME_NOT_RECONCILED' });
  });

  it('keeps no-result separate from provider failure and cleans a canceled capture', async () => {
    const owner = await fixture();
    setup({ detect: async () => [] });
    const empty = await submit(owner);
    await worker.tick();
    expect((await camera.read(owner.actor, empty.requestId, 1n)).status).toBe('NO_RESULT');
    const another = await submit(owner);
    await camera.cancel(owner.actor, another.requestId, 1n, another.version);
    await worker.cleanup();
    const asset = await prisma.cameraMedia.findUniqueOrThrow({ where: { requestId_variant: { requestId: another.requestId, variant: 'ORIENTED' } } });
    expect(asset.deletedAt).not.toBeNull();
    await expect(media.read(asset.privateObjectKey)).rejects.toMatchObject({ code: 'ENOENT' });
    expect((await camera.read(owner.actor, another.requestId, 1n)).candidates).toEqual([]);
  });

  it('invalidates an already detected result after switching away, without moving candidates', async () => {
    const owner = await fixture();
    const capture = await submit(owner);
    await worker.tick();
    expect((await camera.read(owner.actor, capture.requestId, 1n)).status).toBe('DETECTED');
    const another = await prisma.learningEnvironment.create({ data: { accountId: owner.actor.accountId, languageCode: 'KO' } });
    await environments.switchActive(owner.actor, another.id, 1n);
    setup({ detect: async () => boxes });
    await worker.tick();
    const row = await prisma.cameraRequest.findUniqueOrThrow({ where: { id: capture.requestId } });
    expect(row.status).toBe('INVALIDATED');
    expect(await prisma.detectionCandidate.count({ where: { requestId: row.id } })).toBe(0);
    expect((await prisma.cameraMedia.findUniqueOrThrow({ where: { requestId_variant: { requestId: row.id, variant: 'ORIENTED' } } })).deletedAt).not.toBeNull();
  });
});
