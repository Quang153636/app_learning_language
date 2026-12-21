import type { LearningLanguage } from '../learning-environment/environment.service';

export const TTS_PORT = Symbol('TTS_PORT');
export interface TtsInput { sourceKind: 'VOCABULARY_ITEM' | 'VOCABULARY_DRAFT'; sourceRef: string; language: LearningLanguage; term: string; readingText: string | null; contentVersion: number }
export interface TtsPort { synthesize(input: TtsInput): Promise<Buffer> }

export function ttsFixtureKey(input: TtsInput): string {
  return JSON.stringify([input.sourceKind, input.sourceRef, input.language, input.term, input.readingText, input.contentVersion]);
}

// Explicit local fixture: no generated voice is invented for undeclared text.
export class FixtureTtsAdapter implements TtsPort {
  constructor(private readonly fixtures: ReadonlyMap<string, Buffer> = new Map()) {}
  async synthesize(input: TtsInput): Promise<Buffer> {
    const bytes = this.fixtures.get(ttsFixtureKey(input));
    if (!bytes) throw new Error('TTS_FIXTURE_UNAVAILABLE');
    return Buffer.from(bytes);
  }
}
