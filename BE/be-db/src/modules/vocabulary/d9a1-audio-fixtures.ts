import { createHash } from 'node:crypto';
import { readFile, realpath } from 'node:fs/promises';
import { isAbsolute, relative, resolve, sep } from 'node:path';
import { ttsFixtureKey, type TtsInput } from './tts.port';

const voices = { EN: 'en-us', ZH: 'cmn', JA: 'ja', KO: 'ko' } as const;
type Language = keyof typeof voices;

function within(root: string, path: string): boolean {
  const subpath = relative(root, path);
  return subpath !== '..' && !subpath.startsWith(`..${sep}`) && !isAbsolute(subpath);
}

function validPcmWav(bytes: Buffer): boolean {
  if (bytes.length < 46 || bytes.length > 1_000_000 ||
    bytes.toString('ascii', 0, 4) !== 'RIFF' ||
    bytes.toString('ascii', 8, 12) !== 'WAVE' ||
    bytes.readUInt32LE(4) + 8 !== bytes.length) return false;
  let offset = 12;
  let format = false;
  let audio = false;
  while (offset + 8 <= bytes.length) {
    const name = bytes.toString('ascii', offset, offset + 4);
    const size = bytes.readUInt32LE(offset + 4);
    const start = offset + 8;
    if (start + size > bytes.length) return false;
    if (name === 'fmt ' && size >= 16) {
      const channels = bytes.readUInt16LE(start + 2);
      const rate = bytes.readUInt32LE(start + 4);
      const bits = bytes.readUInt16LE(start + 14);
      format = bytes.readUInt16LE(start) === 1 && channels === 1 &&
        rate >= 8_000 && rate <= 48_000 && bits === 16;
    }
    if (name === 'data') audio = size >= 2 && size % 2 === 0;
    offset = start + size + (size % 2);
  }
  return format && audio && offset === bytes.length;
}

/** Explicit, owner-reviewed fixture manifest; never invokes a TTS engine. */
export async function loadD9A1AudioFixtures(
  manifestPath: string,
  allowedRoot = resolve(process.cwd(), '.temp', 'd9a1-audio'),
): Promise<ReadonlyMap<string, Buffer>> {
  let root: string;
  let actualManifest: string;
  let document: unknown;
  try {
    root = await realpath(allowedRoot);
    actualManifest = await realpath(manifestPath);
    if (!within(root, actualManifest)) throw new Error();
    document = JSON.parse(await readFile(actualManifest, 'utf8')) as unknown;
  } catch {
    throw new Error('D9A1_FIXTURE_INVALID');
  }
  if (!document || typeof document !== 'object' || Array.isArray(document))
    throw new Error('D9A1_FIXTURE_INVALID');
  const manifest = document as Record<string, unknown>;
  if (manifest.version !== 1 || manifest.source !== 'espeak-ng-1.52.0' ||
    !Array.isArray(manifest.fixtures) || manifest.fixtures.length < 1 || manifest.fixtures.length > 8)
    throw new Error('D9A1_FIXTURE_INVALID');
  const fixtures = new Map<string, Buffer>();
  for (const entry of manifest.fixtures) {
    if (!entry || typeof entry !== 'object' || Array.isArray(entry))
      throw new Error('D9A1_FIXTURE_INVALID');
    const row = entry as Record<string, unknown>;
    if (typeof row.language !== 'string' || !(row.language in voices) ||
      row.sourceKind !== 'VOCABULARY_ITEM' || typeof row.sourceRef !== 'string' ||
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/u.test(row.sourceRef) ||
      row.voice !== voices[row.language as Language] ||
      typeof row.term !== 'string' || row.term.length < 1 || row.term.length > 100 || row.term.trim() !== row.term ||
      !(row.readingText === null || typeof row.readingText === 'string' && row.readingText.length <= 160) ||
      !Number.isSafeInteger(row.contentVersion) || (row.contentVersion as number) < 1 ||
      typeof row.synthesisText !== 'string' || row.synthesisText.length < 1 || row.synthesisText.length > 160 ||
      typeof row.audioFile !== 'string' || !/^[a-z0-9][a-z0-9._-]*\.wav$/u.test(row.audioFile) ||
      typeof row.sha256 !== 'string' || !/^[a-f0-9]{64}$/u.test(row.sha256))
      throw new Error('D9A1_FIXTURE_INVALID');
    if (row.rightsScope !== 'INTERNAL_TEST_ONLY' || row.pronunciationReviewed !== true)
      throw new Error('D9A1_FIXTURE_NOT_APPROVED');
    const input: TtsInput = { sourceKind: 'VOCABULARY_ITEM', sourceRef: row.sourceRef as string,
      language: row.language as Language, term: row.term,
      readingText: row.readingText as string | null, contentVersion: row.contentVersion as number };
    const key = ttsFixtureKey(input);
    if (fixtures.has(key)) throw new Error('D9A1_FIXTURE_DUPLICATE');
    let bytes: Buffer;
    try {
      const file = await realpath(resolve(root, row.audioFile));
      if (!within(root, file)) throw new Error();
      bytes = await readFile(file);
    } catch {
      throw new Error('D9A1_FIXTURE_INVALID');
    }
    if (createHash('sha256').update(bytes).digest('hex') !== row.sha256)
      throw new Error('D9A1_FIXTURE_MISMATCH');
    if (!validPcmWav(bytes)) throw new Error('D9A1_FIXTURE_INVALID');
    fixtures.set(key, bytes);
  }
  return fixtures;
}
