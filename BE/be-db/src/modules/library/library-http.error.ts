import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import { LibraryError } from './library.error';

export function throwLibraryHttpError(error: unknown): never {
  if (error instanceof AccountAccessError)
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof EnvironmentError)
    throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
  if (error instanceof LibraryError) {
    const status =
      error.code.includes('CONFLICT') ||
      error.code.includes('EXISTS') ||
      error.code === 'COLLECTION_LIMIT'
        ? 409
        : error.code.includes('UNAVAILABLE')
          ? 404
          : error.code === 'QUERY_TOO_BROAD'
            ? 422
            : 400;
    throw new AuthHttpError(
      error.code === 'COLLECTION_NAME_EXISTS'
        ? 'COLLECTION_NAME_CONFLICT'
        : error.code,
      status,
    );
  }
  if (error instanceof Error && error.message === 'VOCABULARY_UNAVAILABLE')
    throw new AuthHttpError('MEMBERSHIP_INVALID', 400);
  throw error;
}
