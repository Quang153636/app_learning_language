import { FixtureVocabularyGenerationAdapter } from './generation.port';
import type { VocabularyContent } from './domain/vocabulary-content';

describe('Vocabulary generation fixture boundary', () => {
  const entries: Array<[string, VocabularyContent]> = [
    [
      'EN:fixture',
      {
        term: 'cup',
        meaningVi: 'cốc',
        exampleTarget: 'A cup.',
        exampleVi: 'Một cái cốc.',
        readingText: '/kʌp/',
        readingKind: 'IPA',
        contentVersion: 1,
      },
    ],
    [
      'ZH:fixture',
      {
        term: '杯子',
        meaningVi: 'cốc',
        exampleTarget: '这是杯子。',
        exampleVi: 'Đây là cái cốc.',
        readingText: 'bēizi',
        readingKind: 'PINYIN',
        contentVersion: 1,
      },
    ],
    [
      'JA:fixture',
      {
        term: 'コップ',
        meaningVi: 'cốc',
        exampleTarget: 'これはコップです。',
        exampleVi: 'Đây là cái cốc.',
        readingText: 'こっぷ',
        readingKind: 'KANA',
        contentVersion: 1,
      },
    ],
    [
      'KO:fixture',
      {
        term: '컵',
        meaningVi: 'cốc',
        exampleTarget: '이것은 컵입니다.',
        exampleVi: 'Đây là cái cốc.',
        readingText: '컵',
        readingKind: 'HANGUL_AID',
        contentVersion: 1,
      },
    ],
  ];
  it.each(['EN', 'ZH', 'JA', 'KO'] as const)(
    'returns only a declared %s fixture',
    async (language) => {
      const adapter = new FixtureVocabularyGenerationAdapter(new Map(entries));
      const base = {
        accountId: 'test-account',
        environmentId: 'test-environment',
        requestId: 'test-request',
        originSessionId: 'test-session',
        contextVersion: 1n,
        language,
        sourceLabel: 'cup',
        sourceBox: { x1: 0, y1: 0, x2: 1, y2: 1 },
        orientedJpeg: Buffer.from('fixture'),
      };
      const content = await adapter.generate({
        ...base,
        candidateId: 'fixture',
      });
      expect(content.term).toBeTruthy();
      await expect(
        adapter.generate({ ...base, candidateId: 'other' }),
      ).rejects.toThrow('DEVELOPMENT_FIXTURE_UNAVAILABLE');
    },
  );

  it('uses oriented image and stable instance after Camera validates the selected candidate ID', async () => {
    const content = entries[0][1];
    const digest =
      'f16d05ec6b29248d2c61adb1e9263f78e4f7bace1b955014a2d17872cfe4064d';
    const adapter = new FixtureVocabularyGenerationAdapter(
      new Map([[`EN:${digest}:mug-1`, content]]),
    );
    const input = {
      accountId: 'a',
      environmentId: 'e',
      requestId: 'r',
      originSessionId: 's',
      contextVersion: 1n,
      language: 'EN' as const,
      candidateId: 'new-uuid-per-request',
      sourceInstanceKey: 'mug-1',
      sourceLabel: 'mug',
      sourceBox: { x1: 0, y1: 0, x2: 1, y2: 1 },
      orientedJpeg: Buffer.from('fixture'),
    };
    await expect(adapter.generate(input)).resolves.toMatchObject({
      term: 'cup',
    });
    await expect(
      adapter.generate({ ...input, orientedJpeg: Buffer.from('different') }),
    ).rejects.toThrow('DEVELOPMENT_FIXTURE_UNAVAILABLE');
  });
});
