// Only a future approved Authentication integration may construct this context at runtime.
// C1 tests supply it through test-only fixtures; it is never derived from an HTTP body.
declare const authorizedActor: unique symbol;

export interface AuthorizedAccountActor {
  readonly accountId: string;
  readonly [authorizedActor]: true;
}
