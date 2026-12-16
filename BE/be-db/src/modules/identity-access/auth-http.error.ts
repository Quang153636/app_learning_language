import { HttpException } from '@nestjs/common';

export class AuthHttpError extends HttpException {
  constructor(
    readonly publicCode: string,
    status: number,
  ) {
    super(publicCode, status);
  }
}

export function mapAuthError(error: unknown): never {
  const code = error instanceof Error ? error.message : '';
  if (code === 'PASSWORD_SCREEN_UNAVAILABLE')
    throw new AuthHttpError('DEPENDENCY_UNAVAILABLE', 503);
  if (code === 'SMTP_UNAVAILABLE')
    throw new AuthHttpError('DEPENDENCY_UNAVAILABLE', 503);
  if (code === 'RATE_LIMITED') throw new AuthHttpError('RATE_LIMITED', 429);
  if (code === 'INVALID_CREDENTIALS' || code === 'SESSION_INVALID')
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (code === 'REAUTH_INVALID')
    throw new AuthHttpError('IDENTITY_MISMATCH', 403);
  if (code === 'POLICY_CHANGED') throw new AuthHttpError('POLICY_CHANGED', 409);
  if (code === 'PASSWORD_POLICY')
    throw new AuthHttpError('PASSWORD_POLICY', 400);
  if (code === 'OTP_INVALID_OR_EXPIRED')
    throw new AuthHttpError('OTP_INVALID_OR_EXPIRED', 400);
  if (code === 'FLOW_INVALID') throw new AuthHttpError('PROOF_REQUIRED', 400);
  if (code === 'EMAIL_INVALID' || code === 'REGISTRATION_INVALID')
    throw new AuthHttpError('VALIDATION', 400);
  throw error;
}
