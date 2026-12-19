import type { LearningLanguage } from '../../learning-environment/environment.service';

export interface VocabularyContent {
  term: string;
  meaningVi: string;
  exampleTarget: string;
  exampleVi: string;
  readingText?: string;
  readingKind?: 'IPA' | 'PINYIN' | 'KANA' | 'HANGUL_AID';
  partOfSpeech?: string;
  partOfSpeechGrounded?: boolean;
  contentVersion: number;
  audioContentVersion?: number;
}

export function validateVocabularyContent(
  language: LearningLanguage,
  content: VocabularyContent,
): string[] {
  const errors: string[] = [];
  const required: Array<[keyof VocabularyContent, string]> = [
    ['term', 'TERM_REQUIRED'],
    ['meaningVi', 'MEANING_VI_REQUIRED'],
    ['exampleTarget', 'EXAMPLE_TARGET_REQUIRED'],
    ['exampleVi', 'EXAMPLE_VI_REQUIRED'],
  ];
  for (const [field, error] of required) {
    const text = content[field];
    if (typeof text !== 'string' || !text.trim()) errors.push(error);
  }
  const script: Record<LearningLanguage, RegExp> = {
    EN: /\p{Script=Latin}/u,
    ZH: /\p{Script=Han}/u,
    JA: /[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]/u,
    KO: /\p{Script=Hangul}/u,
  };
  if (
    typeof content.term === 'string' &&
    content.term.trim() &&
    !script[language]?.test(content.term)
  ) {
    errors.push('TERM_SCRIPT');
  }
  if (
    typeof content.exampleTarget === 'string' &&
    content.exampleTarget.trim() &&
    !script[language]?.test(content.exampleTarget)
  ) {
    errors.push('EXAMPLE_TARGET_SCRIPT');
  }
  const kinds = {
    EN: 'IPA',
    ZH: 'PINYIN',
    JA: 'KANA',
    KO: 'HANGUL_AID',
  } as const;
  const hasReading =
    typeof content.readingText === 'string' && !!content.readingText.trim();
  if (language === 'ZH' && !hasReading) errors.push('PINYIN_REQUIRED');
  if (
    (hasReading && content.readingKind !== kinds[language]) ||
    (!hasReading && content.readingKind)
  ) {
    errors.push('READING_INVALID');
  }
  if (
    language === 'ZH' &&
    hasReading &&
    !/\p{Script=Latin}/u.test(content.readingText!)
  )
    errors.push('READING_INVALID');
  if (
    language === 'ZH' &&
    hasReading &&
    !/[\u0300\u0301\u0304\u030c1-5]/u.test(content.readingText!.normalize('NFD'))
  )
    errors.push('READING_TONE_REQUIRED');
  if (
    language === 'JA' &&
    hasReading &&
    !/[\p{Script=Hiragana}\p{Script=Katakana}]/u.test(content.readingText!)
  )
    errors.push('READING_INVALID');
  if (content.partOfSpeech && !content.partOfSpeechGrounded)
    errors.push('PART_OF_SPEECH_UNGROUNDED');
  if (
    !Number.isSafeInteger(content.contentVersion) ||
    content.contentVersion < 1
  )
    errors.push('CONTENT_VERSION_INVALID');
  if (
    content.audioContentVersion !== undefined &&
    content.audioContentVersion !== content.contentVersion
  )
    errors.push('AUDIO_STALE');
  return [...new Set(errors)];
}
