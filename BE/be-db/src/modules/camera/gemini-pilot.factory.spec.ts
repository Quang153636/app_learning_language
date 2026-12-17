import { createGeminiPilotAdapter } from './gemini-pilot.factory';

const approved = {
  APP_ENV: 'development',
  GEMINI_PILOT_MODE: 'smoke',
  GEMINI_PILOT_OWNER_APPROVED: 'true',
  GEMINI_FREE_TIER_VERIFIED: 'true',
  GEMINI_BILLING_DISABLED_VERIFIED: 'true',
  GEMINI_MODEL_QUOTA_VERIFIED: 'true',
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
