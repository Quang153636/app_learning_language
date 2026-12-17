// Runtime HTTP actors are constructed only by the opaque-session Guard.
// C1 tests supply separate test-only fixtures; this is never derived from an HTTP body.
declare const authorizedActor: unique symbol;

export interface AuthorizedAccountActor {
  readonly accountId: string;
  readonly sessionId?: string;
  readonly [authorizedActor]: true;
}
