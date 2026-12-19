import { GoogleGenAI } from '@google/genai';
import type { GeminiGenerate } from './gemini-object-detection.adapter';
import { GeminiObjectDetectionAdapter } from './gemini-object-detection.adapter';

const PILOT_RESERVATION = 3000;
const PILOT_ATTEMPTS = 6;

function quotaNumber(value: unknown): number {
  if (typeof value !== 'string' || !/^[1-9]\d*$/u.test(value)) return 0;
  const number = Number(value);
  return Number.isSafeInteger(number) ? number : 0;
}

export function parseGeminiPilotConfig(settings: Record<string, unknown>) {
  if (
    settings.APP_ENV !== 'development' ||
    settings.GEMINI_PILOT_MODE !== 'smoke'
  ) throw new Error('PILOT_DISABLED');
  if (
    settings.GEMINI_PILOT_OWNER_APPROVED !== 'true' ||
    settings.GEMINI_FREE_TIER_VERIFIED !== 'true' ||
    settings.GEMINI_BILLING_DISABLED_VERIFIED !== 'true' ||
    settings.GEMINI_MODEL_QUOTA_VERIFIED !== 'true'
  ) throw new Error('PILOT_NOT_VERIFIED');
  const key = settings.GEMINI_API_KEY;
  if (typeof key !== 'string' || !key.trim() || /\s/u.test(key))
    throw new Error('GEMINI_API_KEY_REQUIRED');
  if (
    settings.GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_RESERVATION !== String(PILOT_RESERVATION) ||
    (settings.GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_UPPER_BOUND !== undefined &&
      settings.GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_UPPER_BOUND !== '')
  ) throw new Error('PILOT_RESERVATION_INVALID');
  if (settings.GEMINI_PILOT_RPM !== '2') throw new Error('PILOT_RPM_INVALID');
  const inputTpmRemaining = quotaNumber(settings.GEMINI_PILOT_INPUT_TPM_REMAINING);
  const rpdRemaining = quotaNumber(settings.GEMINI_PILOT_RPD_REMAINING);
  if (
    inputTpmRemaining < PILOT_ATTEMPTS * PILOT_RESERVATION ||
    inputTpmRemaining > 250_000 ||
    rpdRemaining < PILOT_ATTEMPTS ||
    rpdRemaining > 20
  ) throw new Error('PILOT_QUOTA_BUDGET_INSUFFICIENT');
  return { key, reservation: PILOT_RESERVATION, rpm: 2, inputTpmRemaining, rpdRemaining };
}

// Kept outside CameraModule: no app request can select this adapter.
export function createGeminiPilotAdapter(
  settings: Record<string, unknown>,
  generateOverride?: GeminiGenerate,
  onUsage?: (promptTokenCount: number) => void,
): GeminiObjectDetectionAdapter {
  const config = parseGeminiPilotConfig(settings);
  if (generateOverride)
    return new GeminiObjectDetectionAdapter(generateOverride, 6, {
      reservation: config.reservation, onUsage,
    });
  const client = new GoogleGenAI({
    apiKey: config.key,
    vertexai: false,
    httpOptions: { retryOptions: { attempts: 1 }, timeout: 45_000 },
  });
  return new GeminiObjectDetectionAdapter(
    client.models.generateContent.bind(client.models),
    6,
    { reservation: config.reservation, onUsage },
  );
}
