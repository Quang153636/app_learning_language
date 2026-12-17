// Safe outcome categories at Camera's detection adapter seam.
export class DetectionProviderError extends Error {
  constructor(
    readonly code:
      | 'AI_QUOTA_EXHAUSTED'
      | 'OUTCOME_UNKNOWN'
      | 'AI_UNAVAILABLE'
      | 'PILOT_REQUEST_LIMIT'
      | 'REQUEST_INVALIDATED',
  ) {
    super(code);
  }
}
