export class ProfileError extends Error {
  constructor(readonly code: string) { super(code); }
}
