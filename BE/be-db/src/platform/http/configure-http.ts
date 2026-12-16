import { randomUUID } from 'node:crypto';
import { INestApplication, ValidationPipe } from '@nestjs/common';
import type { Request, Response, NextFunction } from 'express';
import { ProblemFilter } from './problem.filter';

export function configureHttp(app: INestApplication): void {
  app.setGlobalPrefix('api/v1');
  app.use(
    (
      request: Request & { correlationId?: string },
      response: Response,
      next: NextFunction,
    ) => {
      const received = request.header('x-correlation-id');
      const correlationId =
        received && /^[0-9a-f-]{36}$/i.test(received)
          ? received.toLowerCase()
          : randomUUID();
      request.correlationId = correlationId;
      response.setHeader('x-correlation-id', correlationId);
      response.setHeader('Cache-Control', 'no-store');
      next();
    },
  );
  app.useGlobalPipes(
    new ValidationPipe({
      whitelist: true,
      forbidNonWhitelisted: true,
      transform: true,
    }),
  );
  app.useGlobalFilters(new ProblemFilter());
}
