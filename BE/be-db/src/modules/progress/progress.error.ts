export class ProgressError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
