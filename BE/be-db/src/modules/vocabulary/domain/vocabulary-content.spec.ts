import {
  validateVocabularyContent,
  type VocabularyContent,
} from './vocabulary-content';

const base: VocabularyContent = {
  term: 'cup',
  meaningVi: 'cái cốc',
  exampleTarget: 'This is a cup.',
  exampleVi: 'Đây là một cái cốc.',
  contentVersion: 1,
};

describe('four-language saved vocabulary content', () => {
  it('accepts supported scripts and grounded reading shapes', () => {
    expect(
      validateVocabularyContent('EN', {
        ...base,
        readingText: '/kʌp/',
        readingKind: 'IPA',
      }),
    ).toEqual([]);
    expect(
      validateVocabularyContent('ZH', {
        ...base,
        term: '杯子',
        exampleTarget: '这是一个杯子。',
        readingText: 'bēizi',
        readingKind: 'PINYIN',
      }),
    ).toEqual([]);
    expect(
      validateVocabularyContent('JA', {
        ...base,
        term: 'コップ',
        exampleTarget: 'これはコップです。',
        readingText: 'こっぷ',
        readingKind: 'KANA',
      }),
    ).toEqual([]);
    expect(
      validateVocabularyContent('KO', {
        ...base,
        term: '컵',
        exampleTarget: '이것은 컵입니다.',
      }),
    ).toEqual([]);
  });

  it('rejects incomplete, wrong-script, mismatched reading and stale audio', () => {
    expect(validateVocabularyContent('ZH', {
      ...base, term: '杯子', exampleTarget: '这是杯子。', readingText: 'beizi', readingKind: 'PINYIN',
    })).toContain('READING_TONE_REQUIRED');
    expect(
      validateVocabularyContent('ZH', {
        ...base,
        term: 'cup',
        meaningVi: '',
        exampleVi: ' ',
      }),
    ).toEqual(
      expect.arrayContaining([
        'TERM_SCRIPT',
        'MEANING_VI_REQUIRED',
        'EXAMPLE_VI_REQUIRED',
        'PINYIN_REQUIRED',
      ]),
    );
    expect(
      validateVocabularyContent('JA', {
        ...base,
        term: '杯',
        exampleTarget: 'これは杯です。',
        readingText: 'bei',
        readingKind: 'KANA',
      }),
    ).toEqual(expect.arrayContaining(['READING_INVALID']));
    expect(
      validateVocabularyContent('EN', {
        ...base,
        readingText: 'cup',
        readingKind: 'PINYIN',
        audioContentVersion: 0,
        partOfSpeech: 'noun',
      }),
    ).toEqual(
      expect.arrayContaining([
        'READING_INVALID',
        'AUDIO_STALE',
        'PART_OF_SPEECH_UNGROUNDED',
      ]),
    );
  });
});
