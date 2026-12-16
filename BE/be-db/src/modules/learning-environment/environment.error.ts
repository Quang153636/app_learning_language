export class EnvironmentError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
