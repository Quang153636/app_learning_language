export class ModerationError extends Error {
  constructor(readonly code: string) { super(code); }
}
