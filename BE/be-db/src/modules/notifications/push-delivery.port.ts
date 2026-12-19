export type PushDeliveryRequest = { bindingId: string; token: string; messageCode: 'LEARNING_DIGEST' };
export type PushFailureCode = 'TRANSIENT' | 'TOKEN_INVALID' | 'PERMANENT' | 'OUTCOME_UNKNOWN';
export class PushDeliveryError extends Error {
  constructor(public readonly code: PushFailureCode) { super(code); }
}
export interface PushDeliveryPort {
  send(request: PushDeliveryRequest): Promise<void>;
}
export const PUSH_DELIVERY_PORT = Symbol('PUSH_DELIVERY_PORT');

/** Local fixture records only binding identity and a generic code; it never stores a token. */
export class FixturePushDeliveryAdapter implements PushDeliveryPort {
  readonly sent: Array<{ bindingId: string; messageCode: 'LEARNING_DIGEST' }> = [];
  async send(request: PushDeliveryRequest): Promise<void> {
    this.sent.push({ bindingId: request.bindingId, messageCode: request.messageCode });
  }
}
