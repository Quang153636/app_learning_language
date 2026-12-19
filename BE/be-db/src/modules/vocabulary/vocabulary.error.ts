export class VocabularyError extends Error {
  constructor(readonly code: string) { super(code); }
}
