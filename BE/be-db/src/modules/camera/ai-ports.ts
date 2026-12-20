import type { DetectionCandidate } from './domain/detection-contract';
import { DetectionProviderError } from './detection-provider.error';

export const OBJECT_DETECTION_PORT = Symbol('OBJECT_DETECTION_PORT');

export interface ObjectDetectionPort {
  detect(input: { requestId: string; generation: number; orientedJpeg: Buffer; width: number; height: number; signal?: AbortSignal }): Promise<unknown>;
}

// No invented inference for arbitrary images. Only a synthetic fixture identified by
// a test-controlled digest can return deterministic candidates in development/test.
export class FixtureObjectDetectionAdapter implements ObjectDetectionPort {
  constructor(private readonly fixtures: ReadonlyMap<string, DetectionCandidate[]> = new Map()) {}
  async detect(input: { orientedJpeg: Buffer }): Promise<unknown> {
    const { createHash } = await import('node:crypto');
    const digest = createHash('sha256').update(input.orientedJpeg).digest('hex');
    const result = this.fixtures.get(digest);
    if (!result) throw new DetectionProviderError('DEVELOPMENT_FIXTURE_UNAVAILABLE');
    return result;
  }
}

