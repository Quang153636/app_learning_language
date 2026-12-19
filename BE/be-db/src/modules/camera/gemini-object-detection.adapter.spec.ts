import {
  buildGeminiCountTokensRequest,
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
    const generationRequest = generate.mock.calls[0][0];
    const countRequest = buildGeminiCountTokensRequest(input.orientedJpeg);
    expect(countRequest.generateContentRequest.model).toBe('models/gemini-3.8-flash');
    expect(countRequest.generateContentRequest.contents[0].parts).toEqual(generationRequest.contents);
    expect(countRequest.generateContentRequest.generationConfig).toEqual({
      responseMimeType: generationRequest.config?.responseMimeType,
      responseJsonSchema: generationRequest.config?.responseJsonSchema,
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

  it('retains only a safe transport category for ambiguous provider errors', async () => {
    for (const [failure, category] of [
      [new DOMException('secret response detail', 'AbortError'), 'CLIENT_ABORT_OR_TIMEOUT'],
      [Object.assign(new Error('secret response detail'), { status: 503 }), 'HTTP_5XX'],
      [new TypeError('secret response detail'), 'NETWORK_OR_TLS'],
    ] as const) {
      const generate = jest.fn(async () => { throw failure; }) as jest.MockedFunction<GeminiGenerate>;
      const adapter = new GeminiObjectDetectionAdapter(generate, 6, { reservation: 3000 });
      await expect(adapter.detect(input)).rejects.toMatchObject({
        code: 'OUTCOME_UNKNOWN', transportCategory: category,
      });
      await expect(adapter.detect(input)).rejects.toThrow('PILOT_HALTED');
      expect(generate).toHaveBeenCalledTimes(1);
    }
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

  it('requires actual input usage and stops when it exceeds the pilot reservation', async () => {
    const observed = jest.fn();
    const missing = jest.fn(async () => ({
      text: '{"boxes":[]}', candidates: [{ finishReason: 'STOP' }],
    })) as jest.MockedFunction<GeminiGenerate>;
    const missingAdapter = new GeminiObjectDetectionAdapter(missing, 6, {
      reservation: 3000, onUsage: observed,
    });
    await expect(missingAdapter.detect(input)).rejects.toThrow('AI_USAGE_MISSING');
    await expect(missingAdapter.detect(input)).rejects.toThrow('PILOT_HALTED');
    expect(missing).toHaveBeenCalledTimes(1);
    expect(observed).not.toHaveBeenCalled();

    const exceeded = jest.fn(async () => ({
      text: '{"boxes":[]}', candidates: [{ finishReason: 'STOP' }],
      usageMetadata: { promptTokenCount: 3001 },
    })) as jest.MockedFunction<GeminiGenerate>;
    const exceededAdapter = new GeminiObjectDetectionAdapter(exceeded, 6, {
      reservation: 3000, onUsage: observed,
    });
    await expect(exceededAdapter.detect(input)).rejects.toThrow('AI_RESERVATION_EXCEEDED');
    await expect(exceededAdapter.detect(input)).rejects.toThrow('PILOT_HALTED');
    expect(exceeded).toHaveBeenCalledTimes(1);
    expect(observed).toHaveBeenCalledWith(3001);
  });

  it('reports valid actual input usage before returning pilot candidates', async () => {
    const observed = jest.fn();
    const generate = jest.fn(async () => ({
      text: '{"boxes":[]}', candidates: [{ finishReason: 'STOP' }],
      usageMetadata: { promptTokenCount: 1193 },
    })) as jest.MockedFunction<GeminiGenerate>;
    const adapter = new GeminiObjectDetectionAdapter(generate, 6, {
      reservation: 3000, onUsage: observed,
    });
    await expect(adapter.detect(input)).resolves.toEqual([]);
    expect(observed).toHaveBeenCalledWith(1193);
  });

  it('hard stops the pilot after malformed provider output', async () => {
    const generate = jest.fn(async () => ({
      text: 'not-json', candidates: [{ finishReason: 'STOP' }],
      usageMetadata: { promptTokenCount: 1193 },
    })) as jest.MockedFunction<GeminiGenerate>;
    const adapter = new GeminiObjectDetectionAdapter(generate, 6, { reservation: 3000 });
    await expect(adapter.detect(input)).rejects.toThrow('DETECTION_INVALID');
    await expect(adapter.detect(input)).rejects.toThrow('PILOT_HALTED');
    expect(generate).toHaveBeenCalledTimes(1);
  });
});
