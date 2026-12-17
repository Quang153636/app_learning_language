export class StudyError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}
