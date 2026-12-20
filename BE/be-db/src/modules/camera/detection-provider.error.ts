// Safe outcome categories at Camera's detection adapter seam.
export type DetectionTransportCategory =
  | 'CLIENT_ABORT_OR_TIMEOUT'
  | 'HTTP_5XX'
  | 'HTTP_OTHER'
  | 'NETWORK_OR_TLS'
  | 'OTHER_TRANSPORT';

export class DetectionProviderError extends Error {
  constructor(
    readonly code:
      | 'AI_QUOTA_EXHAUSTED'
      | 'OUTCOME_UNKNOWN'
      | 'AI_UNAVAILABLE'
      | 'PILOT_REQUEST_LIMIT'
      | 'PILOT_HALTED'
      | 'AI_USAGE_MISSING'
      | 'AI_RESERVATION_EXCEEDED'
      | 'REQUEST_INVALIDATED'
      | 'DEVELOPMENT_FIXTURE_UNAVAILABLE',
    readonly transportCategory?: DetectionTransportCategory,
  ) {
    super(code);
  }
}
