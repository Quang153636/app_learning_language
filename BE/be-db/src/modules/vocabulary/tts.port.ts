import type { LearningLanguage } from '../learning-environment/environment.service';

export const TTS_PORT = Symbol('TTS_PORT');
export interface TtsInput { language: LearningLanguage; term: string; readingText: string | null }
export interface TtsPort { synthesize(input: TtsInput): Promise<Buffer> }

// Explicit local fixture: no generated voice is invented for undeclared text.
export class FixtureTtsAdapter implements TtsPort {
  constructor(private readonly fixtures: ReadonlyMap<string, Buffer> = new Map()) {}
  async synthesize(input: TtsInput): Promise<Buffer> {
    const bytes = this.fixtures.get(`${input.language}:${input.term}:${input.readingText ?? ''}`);
    if (!bytes) throw new Error('TTS_FIXTURE_UNAVAILABLE');
    return Buffer.from(bytes);
  }
}
