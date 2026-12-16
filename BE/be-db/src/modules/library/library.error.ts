export class LibraryError extends Error {
  constructor(public readonly code: string) {
    super(code);
  }
}
