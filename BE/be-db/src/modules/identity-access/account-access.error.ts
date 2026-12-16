export class AccountAccessError extends Error {
  constructor(public readonly code: string) {
    super(code);
  }
}
