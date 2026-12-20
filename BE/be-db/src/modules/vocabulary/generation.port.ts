import { createHash } from 'node:crypto';
import type { LearningLanguage } from '../learning-environment/environment.service';
import {
  validateVocabularyContent,
  type VocabularyContent,
} from './domain/vocabulary-content';

export const VOCABULARY_GENERATION_PORT = Symbol('VOCABULARY_GENERATION_PORT');

export interface VocabularyGenerationInput {
  accountId: string;
  environmentId: string;
  requestId: string;
  originSessionId: string;
  contextVersion: bigint;
  language: LearningLanguage;
  candidateId: string;
  sourceInstanceKey?: string;
  sourceLabel: string;
  sourceBox: { x1: number; y1: number; x2: number; y2: number };
  orientedJpeg: Buffer;
}

export interface VocabularyGenerationPort {
  generate(input: VocabularyGenerationInput): Promise<VocabularyContent>;
}

// Explicit development/test seam only; the default map is empty and never
// invents text for an arbitrary camera image or object.
export class FixtureVocabularyGenerationAdapter implements VocabularyGenerationPort {
  constructor(
    private readonly fixtures: ReadonlyMap<
      string,
      VocabularyContent
    > = new Map(),
  ) {}

  async generate(input: VocabularyGenerationInput): Promise<VocabularyContent> {
    const imageSha256 = createHash('sha256')
      .update(input.orientedJpeg)
      .digest('hex');
    const item =
      (input.sourceInstanceKey
        ? this.fixtures.get(
            `${input.language}:${imageSha256}:${input.sourceInstanceKey}`,
          )
        : undefined) ??
      this.fixtures.get(`${input.language}:${input.candidateId}`);
    if (!item) throw new Error('DEVELOPMENT_FIXTURE_UNAVAILABLE');
    if (validateVocabularyContent(input.language, item).length)
      throw new Error('GENERATION_FIXTURE_INVALID');
    return { ...item };
  }
}
