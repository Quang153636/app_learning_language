import { mkdtemp, rm, writeFile } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { loadD7Fixtures } from './d7-fixtures';

const image = Buffer.from(
  'iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAACXBIWXMAAAPoAAAD6AG1e1JrAAAAEElEQVQImWMQMQqAIwbiOADwNAlhhV7eAwAAAABJRU5ErkJggg==',
  'base64',
);
const sourceSha256 =
  '1052f7447b9967f59b59fd90981f52d5552dba42ca38506736251bcec5430867';
const orientedSha256 =
  'affe59126b5b9d5300baa110b9409595820cebba75c7c2d88382b5cbb0511196';

describe('D7 local AI fixture manifest', () => {
  let dir: string;
  beforeEach(async () => {
    dir = await mkdtemp(join(tmpdir(), 'd7-fixture-'));
  });
  afterEach(async () => {
    await rm(dir, { recursive: true, force: true });
  });

  it('loads only a declared oriented image and all four language contents', async () => {
    const imagePath = join(dir, 'sample.png');
    const manifestPath = join(dir, 'manifest.json');
    await writeFile(imagePath, image);
    await writeFile(
      manifestPath,
      JSON.stringify({
        version: 1,
        images: [
          {
            imageFile: 'sample.png',
            sourceSha256,
            orientedSha256,
            candidates: [
              {
                instanceId: 'sample-1',
                label: 'sample patch',
                box: { x1: 0.1, y1: 0.1, x2: 0.9, y2: 0.9 },
                uncertainty: 'HIGH',
              },
            ],
            vocabulary: {
              EN: {
                'sample-1': {
                  term: 'sample',
                  meaningVi: 'mẫu',
                  exampleTarget: 'A sample.',
                  exampleVi: 'Một mẫu.',
                  contentVersion: 1,
                },
              },
              ZH: {
                'sample-1': {
                  term: '样本',
                  meaningVi: 'mẫu',
                  exampleTarget: '这是样本。',
                  exampleVi: 'Đây là mẫu.',
                  readingText: 'yàngběn',
                  readingKind: 'PINYIN',
                  contentVersion: 1,
                },
              },
              JA: {
                'sample-1': {
                  term: 'サンプル',
                  meaningVi: 'mẫu',
                  exampleTarget: 'これはサンプルです。',
                  exampleVi: 'Đây là mẫu.',
                  contentVersion: 1,
                },
              },
              KO: {
                'sample-1': {
                  term: '샘플',
                  meaningVi: 'mẫu',
                  exampleTarget: '이것은 샘플입니다.',
                  exampleVi: 'Đây là mẫu.',
                  contentVersion: 1,
                },
              },
            },
          },
        ],
      }),
    );
    const fixtures = await loadD7Fixtures(manifestPath);
    expect(fixtures.detection.get(orientedSha256)?.[0]?.instanceId).toBe(
      'sample-1',
    );
    expect(fixtures.vocabulary.size).toBe(4);
    expect(fixtures.detection.has('0'.repeat(64))).toBe(false);
  });

  it('rejects a stale or mismatched image hash before enabling a fixture', async () => {
    const imagePath = join(dir, 'sample.png');
    const manifestPath = join(dir, 'manifest.json');
    await writeFile(imagePath, image);
    await writeFile(
      manifestPath,
      JSON.stringify({
        version: 1,
        images: [
          {
            imageFile: 'sample.png',
            sourceSha256,
            orientedSha256: '0'.repeat(64),
            candidates: [],
            vocabulary: {},
          },
        ],
      }),
    );
    await expect(loadD7Fixtures(manifestPath)).rejects.toThrow(
      'D7_FIXTURE_IMAGE_MISMATCH',
    );
  });
});
