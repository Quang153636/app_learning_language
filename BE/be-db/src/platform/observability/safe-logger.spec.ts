import { sanitizeLogValue } from './safe-logger';

describe('C0 log redaction', () => {
  it('removes credential fields and database URLs without discarding safe context', () => {
    expect(
      sanitizeLogValue({
        event: 'database-error',
        password: 'secret-value',
        nested: { apiKey: 'key-value', requestId: 'request-1' },
        error:
          'connect postgresql://user:pass@127.0.0.1:55432/lingolens_dev failed',
      }),
    ).toEqual({
      event: 'database-error',
      password: '[REDACTED]',
      nested: { apiKey: '[REDACTED]', requestId: 'request-1' },
      error: 'connect [REDACTED_URL] failed',
    });
  });
});
