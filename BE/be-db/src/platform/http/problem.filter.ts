import {
  ArgumentsHost,
  Catch,
  ExceptionFilter,
  HttpException,
  HttpStatus,
} from '@nestjs/common';
import type { Request, Response } from 'express';
import { SafeLogger } from '../observability/safe-logger';
import { AuthHttpError } from '../../modules/identity-access/auth-http.error';

@Catch()
export class ProblemFilter implements ExceptionFilter {
  private readonly logger = new SafeLogger();

  catch(exception: unknown, host: ArgumentsHost): void {
    const context = host.switchToHttp();
    const request = context.getRequest<Request & { correlationId?: string }>();
    const response = context.getResponse<Response>();
    const status =
      exception instanceof HttpException
        ? exception.getStatus()
        : HttpStatus.INTERNAL_SERVER_ERROR;
    const code =
      exception instanceof AuthHttpError
        ? exception.publicCode
        : status === 404
          ? 'NOT_FOUND'
          : status === 400
            ? 'VALIDATION'
            : status === 401
              ? 'UNAUTHENTICATED'
              : status === 403
                ? 'FORBIDDEN'
                : status === 409
                  ? 'CONFLICT'
          : status === 412
            ? 'VERSION_CONFLICT'
          : status === 428
            ? 'PRECONDITION_REQUIRED'
          : status === 422
            ? 'UNPROCESSABLE_CONTENT'
          : status === 410
            ? 'GONE'
            : status === 413
              ? 'PAYLOAD_TOO_LARGE'
                  : status === 503
                    ? 'DEPENDENCY_UNAVAILABLE'
                    : status === 429
                      ? 'RATE_LIMITED'
                      : 'INTERNAL_ERROR';
    const title =
      status === 404
        ? 'Not Found'
        : status === 400
          ? 'Bad Request'
          : status === 401
            ? 'Unauthorized'
            : status === 403
              ? 'Forbidden'
              : status === 409
                ? 'Conflict'
          : status === 412
            ? 'Precondition Failed'
          : status === 428
            ? 'Precondition Required'
          : status === 422
            ? 'Unprocessable Content'
          : status === 410
            ? 'Gone'
            : status === 413
              ? 'Payload Too Large'
                : status === 503
                  ? 'Service Unavailable'
                  : status === 429
                    ? 'Too Many Requests'
                    : 'Internal Server Error';
    this.logger.warn({
      event: 'http-error',
      status,
      code,
      correlationId: request.correlationId,
    });
    response
      .status(status)
      .type('application/problem+json')
      .json({
        type: 'about:blank',
        title,
        status,
        detail: title,
        code,
        correlationId: request.correlationId,
        retry: status === 503 || status === 429 ? 'later' : 'none',
      });
  }
}
