export class NotificationError extends Error {
  constructor(readonly code: string) { super(code); }
}
