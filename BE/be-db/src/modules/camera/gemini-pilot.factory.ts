import { GoogleGenAI } from '@google/genai';
import type { GeminiGenerate } from './gemini-object-detection.adapter';
import { GeminiObjectDetectionAdapter } from './gemini-object-detection.adapter';

// Kept outside CameraModule: no app request can select this adapter.
export function createGeminiPilotAdapter(
  settings: Record<string, unknown>,
  generateOverride?: GeminiGenerate,
): GeminiObjectDetectionAdapter {
  if (
    settings.APP_ENV !== 'development' ||
    settings.GEMINI_PILOT_MODE !== 'smoke'
  )
    throw new Error('PILOT_DISABLED');
  if (
    settings.GEMINI_PILOT_OWNER_APPROVED !== 'true' ||
    settings.GEMINI_FREE_TIER_VERIFIED !== 'true' ||
    settings.GEMINI_BILLING_DISABLED_VERIFIED !== 'true' ||
    settings.GEMINI_MODEL_QUOTA_VERIFIED !== 'true'
  )
    throw new Error('PILOT_NOT_VERIFIED');
  const key = settings.GEMINI_API_KEY;
  if (typeof key !== 'string' || !key.trim() || /\s/u.test(key))
    throw new Error('GEMINI_API_KEY_REQUIRED');
  if (generateOverride)
    return new GeminiObjectDetectionAdapter(generateOverride, 6);
  const client = new GoogleGenAI({
    apiKey: key,
    vertexai: false,
    httpOptions: { retryOptions: { attempts: 1 }, timeout: 45_000 },
  });
  return new GeminiObjectDetectionAdapter(
    client.models.generateContent.bind(client.models),
    6,
  );
}
