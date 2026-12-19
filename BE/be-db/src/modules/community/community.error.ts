export class CommunityError extends Error {
  constructor(readonly code: string) { super(code); }
}
