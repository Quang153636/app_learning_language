import { createGeminiPilotAdapter } from './gemini-pilot.factory';

const approved = {
  APP_ENV: 'development',
  GEMINI_PILOT_MODE: 'smoke',
  GEMINI_PILOT_OWNER_APPROVED: 'true',
  GEMINI_FREE_TIER_VERIFIED: 'true',
  GEMINI_BILLING_DISABLED_VERIFIED: 'true',
  GEMINI_MODEL_QUOTA_VERIFIED: 'true',
  GEMINI_PILOT_RPM: '2',
  GEMINI_PILOT_INPUT_TPM_REMAINING: '18000',
  GEMINI_PILOT_RPD_REMAINING: '6',
  GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_RESERVATION: '3000',
  GEMINI_API_KEY: 'local-only-test-placeholder',
};

describe('internal Gemini pilot factory', () => {
  it('is disabled by default and does not create a live transport in test mode', () => {
    expect(() => createGeminiPilotAdapter({ APP_ENV: 'development' })).toThrow(
      'PILOT_DISABLED',
    );
    expect(() =>
      createGeminiPilotAdapter({ ...approved, APP_ENV: 'test' }),
    ).toThrow('PILOT_DISABLED');
  });

  it('accepts only the six-image reservation and enough remaining quota', () => {
    const fake = jest.fn(async () => ({
      text: '{"boxes":[]}', candidates: [{ finishReason: 'STOP' }],
    }));
    for (const invalid of ['0', '1193', '3001', 'not-a-number']) {
      expect(() => createGeminiPilotAdapter({
        ...approved,
        GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_RESERVATION: invalid,
      }, fake)).toThrow('PILOT_RESERVATION_INVALID');
    }
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_INPUT_TPM_REMAINING: '17999',
    }, fake)).toThrow('PILOT_QUOTA_BUDGET_INSUFFICIENT');
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_RPD_REMAINING: '5',
    }, fake)).toThrow('PILOT_QUOTA_BUDGET_INSUFFICIENT');
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_INPUT_TPM_REMAINING: '250001',
    }, fake)).toThrow('PILOT_QUOTA_BUDGET_INSUFFICIENT');
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_RPD_REMAINING: '21',
    }, fake)).toThrow('PILOT_QUOTA_BUDGET_INSUFFICIENT');
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_RPM: '3',
    }, fake)).toThrow('PILOT_RPM_INVALID');
    expect(() => createGeminiPilotAdapter({
      ...approved, GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_UPPER_BOUND: '3000',
    }, fake)).toThrow('PILOT_RESERVATION_INVALID');
    expect(createGeminiPilotAdapter(approved, fake)).toBeDefined();
  });

  it('wires the reservation policy into the pilot adapter', async () => {
    const fake = jest.fn(async () => ({
      text: '{"boxes":[]}', candidates: [{ finishReason: 'STOP' }],
    }));
    const adapter = createGeminiPilotAdapter(approved, fake);
    await expect(adapter.detect({
      requestId: 'pilot-1', generation: 1, orientedJpeg: Buffer.from([0xff, 0xd8, 0xff]),
      width: 1, height: 1,
    })).rejects.toThrow('AI_USAGE_MISSING');
    expect(fake).toHaveBeenCalledTimes(1);
  });

  it('requires a local key and explicit Free-tier, no-billing, quota and owner gates', () => {
    const fake = jest.fn(async () => ({
      text: '{"boxes":[]}',
      candidates: [{ finishReason: 'STOP' }],
    }));
    expect(() =>
      createGeminiPilotAdapter(
        { ...approved, GEMINI_API_KEY: undefined },
        fake,
      ),
    ).toThrow('GEMINI_API_KEY_REQUIRED');
    expect(() =>
      createGeminiPilotAdapter(
        { ...approved, GEMINI_FREE_TIER_VERIFIED: 'false' },
        fake,
      ),
    ).toThrow('PILOT_NOT_VERIFIED');
    expect(() =>
      createGeminiPilotAdapter(
        { ...approved, GEMINI_BILLING_DISABLED_VERIFIED: 'false' },
        fake,
      ),
    ).toThrow('PILOT_NOT_VERIFIED');
    expect(() =>
      createGeminiPilotAdapter(
        { ...approved, GEMINI_MODEL_QUOTA_VERIFIED: 'false' },
        fake,
      ),
    ).toThrow('PILOT_NOT_VERIFIED');
    expect(() =>
      createGeminiPilotAdapter(
        { ...approved, GEMINI_PILOT_OWNER_APPROVED: 'false' },
        fake,
      ),
    ).toThrow('PILOT_NOT_VERIFIED');
    expect(createGeminiPilotAdapter(approved, fake)).toBeDefined();
  });
});
