import {
  GeminiObjectDetectionAdapter,
  type GeminiGenerate,
} from './gemini-object-detection.adapter';

const input = {
  requestId: 'request-1',
  generation: 2,
  orientedJpeg: Buffer.from([0xff, 0xd8, 0xff]),
  width: 1000,
  height: 500,
};

describe('Gemini object detection port', () => {
  it('preserves two instances of the same object with oriented normalized boxes', async () => {
    const generate = jest.fn(async () => ({
      text: JSON.stringify({
        boxes: [
          { label: 'cup', box: [100, 200, 500, 400] },
          { label: 'cup', box: [100, 600, 500, 800] },
        ],
      }),
      candidates: [{ finishReason: 'STOP' }],
    })) as jest.MockedFunction<GeminiGenerate>;
    const adapter = new GeminiObjectDetectionAdapter(generate);

    await expect(adapter.detect(input)).resolves.toEqual([
      {
        instanceId: 'g2_1',
        label: 'cup',
        box: { x1: 0.2, y1: 0.1, x2: 0.4, y2: 0.5 },
        uncertainty: 'HIGH',
      },
      {
        instanceId: 'g2_2',
        label: 'cup',
        box: { x1: 0.6, y1: 0.1, x2: 0.8, y2: 0.5 },
        uncertainty: 'HIGH',
      },
    ]);
    expect(generate).toHaveBeenCalledTimes(1);
    expect(generate.mock.calls[0][0]).toMatchObject({
      model: 'gemini-3.8-flash',
      config: {
        responseMimeType: 'application/json',
        automaticContinuation: false,
        httpOptions: { retryOptions: { attempts: 1 } },
      },
    });
  });

  it.each([
    ['non-JSON', 'not json'],
    ['missing box', '{"boxes":[{"label":"cup"}]}'],
    ['out of range', '{"boxes":[{"label":"cup","box":[0,0,1001,100]}]}'],
    ['zero area', '{"boxes":[{"label":"cup","box":[100,200,100,400]}]}'],
    [
      'duplicate instance',
      '{"boxes":[{"label":"cup","box":[100,200,500,400]},{"label":"cup","box":[100,200,500,400]}]}',
    ],
    [
      'duplicate geometry with a different label',
      '{"boxes":[{"label":"cup","box":[100,200,500,400]},{"label":"mug","box":[100,200,500,400]}]}',
    ],
    [
      'unbounded output',
      '{"boxes":[{"label":"cup","box":[0,0,100,100],"extra":"unexpected"}]}',
    ],
  ])('rejects %s without persisting a candidate', async (_reason, body) => {
    const generate = jest.fn(async () => ({
      text: body,
      candidates: [{ finishReason: 'STOP' }],
    })) as jest.MockedFunction<GeminiGenerate>;
    const adapter = new GeminiObjectDetectionAdapter(generate);
    await expect(adapter.detect(input)).rejects.toThrow('DETECTION_INVALID');
  });

  it('classifies quota and timeout without an automatic retry', async () => {
    const quota = jest.fn(async () => {
      throw { status: 429 };
    }) as jest.MockedFunction<GeminiGenerate>;
    await expect(
      new GeminiObjectDetectionAdapter(quota).detect(input),
    ).rejects.toThrow('AI_QUOTA_EXHAUSTED');
    expect(quota).toHaveBeenCalledTimes(1);

    const timeout = jest.fn(async () => {
      throw new DOMException('aborted', 'AbortError');
    }) as jest.MockedFunction<GeminiGenerate>;
    await expect(
      new GeminiObjectDetectionAdapter(timeout).detect(input),
    ).rejects.toThrow('OUTCOME_UNKNOWN');
    expect(timeout).toHaveBeenCalledTimes(1);

    const sdkTimeout = jest.fn(async () => {
      const error = new Error('request timed out');
      error.name = 'RequestTimeoutError';
      throw error;
    }) as jest.MockedFunction<GeminiGenerate>;
    await expect(
      new GeminiObjectDetectionAdapter(sdkTimeout).detect(input),
    ).rejects.toThrow('OUTCOME_UNKNOWN');
    expect(sdkTimeout).toHaveBeenCalledTimes(1);
  });

  it('blocks a seventh smoke request before transport and keeps empty results truthful', async () => {
    const generate = jest.fn(async () => ({
      text: '{"boxes":[]}',
      candidates: [{ finishReason: 'STOP' }],
    })) as jest.MockedFunction<GeminiGenerate>;
    const adapter = new GeminiObjectDetectionAdapter(generate, 1);
    await expect(adapter.detect(input)).resolves.toEqual([]);
    await expect(adapter.detect(input)).rejects.toThrow('PILOT_REQUEST_LIMIT');
    expect(generate).toHaveBeenCalledTimes(1);
  });

  it('does not send an already canceled request', async () => {
    const generate = jest.fn(async () => ({
      text: '{"boxes":[]}',
      candidates: [{ finishReason: 'STOP' }],
    })) as jest.MockedFunction<GeminiGenerate>;
    const signal = AbortSignal.abort();
    await expect(
      new GeminiObjectDetectionAdapter(generate).detect({ ...input, signal }),
    ).rejects.toThrow('REQUEST_INVALIDATED');
    expect(generate).not.toHaveBeenCalled();
  });
});
