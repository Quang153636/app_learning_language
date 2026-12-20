import { createHash } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import { dirname, extname, resolve } from 'node:path';
import { normalizeCameraImage } from './domain/camera-image';
import {
  validateDetection,
  type DetectionCandidate,
} from './domain/detection-contract';

export interface D7Fixtures {
  detection: ReadonlyMap<string, DetectionCandidate[]>;
  vocabulary: ReadonlyMap<string, unknown>;
}

const languages = ['EN', 'ZH', 'JA', 'KO'] as const;
const digest = (value: Buffer): string =>
  createHash('sha256').update(value).digest('hex');

export async function loadD7Fixtures(
  manifestPath: string,
): Promise<D7Fixtures> {
  let document: unknown;
  try {
    document = JSON.parse(await readFile(manifestPath, 'utf8')) as unknown;
  } catch {
    throw new Error('D7_FIXTURE_MANIFEST_INVALID');
  }
  if (!document || typeof document !== 'object')
    throw new Error('D7_FIXTURE_MANIFEST_INVALID');
  const manifest = document as { version?: unknown; images?: unknown };
  if (
    manifest.version !== 1 ||
    !Array.isArray(manifest.images) ||
    manifest.images.length < 1 ||
    manifest.images.length > 6
  )
    throw new Error('D7_FIXTURE_MANIFEST_INVALID');
  const detection = new Map<string, DetectionCandidate[]>();
  const vocabulary = new Map<string, unknown>();
  for (const value of manifest.images) {
    if (!value || typeof value !== 'object')
      throw new Error('D7_FIXTURE_MANIFEST_INVALID');
    const image = value as {
      imageFile?: unknown;
      sourceSha256?: unknown;
      orientedSha256?: unknown;
      candidates?: unknown;
      vocabulary?: unknown;
    };
    if (
      typeof image.imageFile !== 'string' ||
      !image.imageFile ||
      typeof image.sourceSha256 !== 'string' ||
      !/^[a-f0-9]{64}$/u.test(image.sourceSha256) ||
      typeof image.orientedSha256 !== 'string' ||
      !/^[a-f0-9]{64}$/u.test(image.orientedSha256) ||
      !image.vocabulary ||
      typeof image.vocabulary !== 'object'
    )
      throw new Error('D7_FIXTURE_MANIFEST_INVALID');
    const filePath = resolve(dirname(manifestPath), image.imageFile);
    const extension = extname(filePath).toLowerCase();
    const mime =
      extension === '.png'
        ? 'image/png'
        : ['.jpg', '.jpeg'].includes(extension)
          ? 'image/jpeg'
          : null;
    if (!mime) throw new Error('D7_FIXTURE_MANIFEST_INVALID');
    let raw: Buffer;
    try {
      raw = await readFile(filePath);
    } catch {
      throw new Error('D7_FIXTURE_IMAGE_MISSING');
    }
    if (digest(raw) !== image.sourceSha256)
      throw new Error('D7_FIXTURE_IMAGE_MISMATCH');
    let oriented: Buffer;
    try {
      oriented = (await normalizeCameraImage(raw, mime)).bytes;
    } catch {
      throw new Error('D7_FIXTURE_IMAGE_INVALID');
    }
    if (
      digest(oriented) !== image.orientedSha256 ||
      detection.has(image.orientedSha256)
    )
      throw new Error('D7_FIXTURE_IMAGE_MISMATCH');
    let candidates: DetectionCandidate[];
    try {
      candidates = validateDetection(image.candidates);
    } catch {
      throw new Error('D7_FIXTURE_CANDIDATES_INVALID');
    }
    const byLanguage = image.vocabulary as Record<string, unknown>;
    for (const language of languages) {
      const entries = byLanguage[language];
      if (!entries || typeof entries !== 'object')
        throw new Error('D7_FIXTURE_VOCABULARY_INVALID');
      const byInstance = entries as Record<string, unknown>;
      for (const candidate of candidates) {
        const content = byInstance[candidate.instanceId];
        if (!content || typeof content !== 'object')
          throw new Error('D7_FIXTURE_VOCABULARY_INVALID');
        vocabulary.set(
          `${language}:${image.orientedSha256}:${candidate.instanceId}`,
          content,
        );
      }
    }
    detection.set(image.orientedSha256, candidates);
  }
  return { detection, vocabulary };
}
