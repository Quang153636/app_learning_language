import { createHash } from 'node:crypto';
import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { loadD9A1AudioFixtures } from './d9a1-audio-fixtures';

const wav = Buffer.from('524946462600000057415645666d742010000000010001002256000044ac00000200100064617461020000000100', 'hex');
const sha256 = createHash('sha256').update(wav).digest('hex');

describe('reviewed D9A.1 local WAV manifest', () => {
  let root: string;
  beforeEach(async () => { root = await mkdtemp(join(tmpdir(), 'd9a1-audio-test-')); });
  afterEach(async () => { await rm(root, { recursive: true, force: true }); });

  const row = { sourceKind: 'VOCABULARY_ITEM', sourceRef: '11111111-1111-4111-8111-111111111111', language: 'EN', term: 'apple', readingText: null, contentVersion: 1,
    synthesisText: 'apple', voice: 'en-us', audioFile: 'en-apple-v1.wav', sha256,
    rightsScope: 'INTERNAL_TEST_ONLY', pronunciationReviewed: true };

  async function manifest(entries: unknown[]): Promise<string> {
    const path = join(root, 'manifest.json');
    await writeFile(join(root, 'en-apple-v1.wav'), wav);
    await writeFile(path, JSON.stringify({ version: 1, source: 'espeak-ng-1.52.0', fixtures: entries }));
    return path;
  }

  it('loads only an exact approved language, term, reading and version', async () => {
    const path = await manifest([row]);
    const fixtures = await loadD9A1AudioFixtures(path, root);
    expect(fixtures.get(JSON.stringify(['VOCABULARY_ITEM', row.sourceRef, 'EN', 'apple', null, 1]))).toEqual(wav);
    expect(fixtures.has(JSON.stringify(['VOCABULARY_ITEM', row.sourceRef, 'EN', 'apple', null, 2]))).toBe(false);
  });

  it('refuses a clip that has not been reviewed or has an altered checksum', async () => {
    await expect(loadD9A1AudioFixtures(await manifest([{ ...row, pronunciationReviewed: false }]), root))
      .rejects.toThrow('D9A1_FIXTURE_NOT_APPROVED');
    await expect(loadD9A1AudioFixtures(await manifest([{ ...row, sha256: '0'.repeat(64) }]), root))
      .rejects.toThrow('D9A1_FIXTURE_MISMATCH');
  });

  it('rejects traversal and duplicate fixture identities', async () => {
    await expect(loadD9A1AudioFixtures(await manifest([{ ...row, audioFile: '../elsewhere.wav' }]), root))
      .rejects.toThrow('D9A1_FIXTURE_INVALID');
    await expect(loadD9A1AudioFixtures(await manifest([row, row]), root))
      .rejects.toThrow('D9A1_FIXTURE_DUPLICATE');
  });
});
