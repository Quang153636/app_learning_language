import type { ArgumentsHost } from '@nestjs/common';
import { AuthHttpError } from '../../modules/identity-access/auth-http.error';
import { ProblemFilter } from './problem.filter';

describe('ProblemFilter contract', () => {
  it('returns a safe 422 problem for an oversized local query', () => {
    const reply = {
      status: jest.fn().mockReturnThis(),
      type: jest.fn().mockReturnThis(),
      json: jest.fn().mockReturnThis(),
    };
    const host = {
      switchToHttp: () => ({
        getRequest: () => ({ correlationId: '00000000-0000-4000-8000-000000000001' }),
        getResponse: () => reply,
      }),
    } as unknown as ArgumentsHost;

    new ProblemFilter().catch(new AuthHttpError('QUERY_TOO_BROAD', 422), host);

    expect(reply.status).toHaveBeenCalledWith(422);
    expect(reply.type).toHaveBeenCalledWith('application/problem+json');
    expect(reply.json).toHaveBeenCalledWith(expect.objectContaining({
      status: 422,
      code: 'QUERY_TOO_BROAD',
      title: 'Unprocessable Content',
      retry: 'none',
    }));
  });
});
