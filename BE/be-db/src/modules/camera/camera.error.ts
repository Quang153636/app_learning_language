export class CameraError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
