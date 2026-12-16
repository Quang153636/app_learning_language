import { Test } from '@nestjs/testing';
import { Body, Controller, Post, type INestApplication } from '@nestjs/common';
import request from 'supertest';
import { config as loadDotEnv } from 'dotenv';
import { IsString } from 'class-validator';
import { AppModule } from '../src/app.module';
import { configureHttp } from '../src/platform/http/configure-http';
import { assertTestDatabaseIsolation } from '../src/platform/config/app-config';

class ProbeBody {
  @IsString()
  name!: string;
}

@Controller('validation-probe')
class ValidationProbeController {
  @Post()
  validate(@Body() body: ProbeBody): { name: string } {
    return { name: body.name };
  }
}

describe('C0 HTTP foundation', () => {
  let app: INestApplication;

  beforeAll(async () => {
    loadDotEnv({ quiet: true });
    assertTestDatabaseIsolation(
      process.env.DEV_DATABASE_URL ?? '',
      process.env.TEST_DATABASE_URL ?? '',
    );
    process.env.APP_ENV = 'test';
    process.env.DATABASE_URL = process.env.TEST_DATABASE_URL;
    const module = await Test.createTestingModule({
      imports: [AppModule],
      controllers: [ValidationProbeController],
    }).compile();
    app = module.createNestApplication();
    configureHttp(app);
    await app.init();
  });

  afterAll(async () => app?.close());

  it('serves live and DB readiness without exposing connection details', async () => {
    await request(app.getHttpServer())
      .get('/api/v1/health/live')
      .expect(200, { status: 'ok' });
    const ready = await request(app.getHttpServer())
      .get('/api/v1/health/ready')
      .expect(200);
    expect(ready.body).toEqual({ status: 'ready' });
    expect(ready.text).not.toContain('postgresql://');
  });

  it('returns one correlation ID and an RFC 9457 problem for an unknown path', async () => {
    const response = await request(app.getHttpServer())
      .get('/api/v1/missing')
      .expect(404);
    expect(response.headers['content-type']).toMatch(
      /application\/problem\+json/,
    );
    expect(response.headers['x-correlation-id']).toMatch(/^[0-9a-f-]{36}$/);
    expect(response.body).toMatchObject({
      type: 'about:blank',
      status: 404,
      code: 'NOT_FOUND',
      correlationId: response.headers['x-correlation-id'],
    });
    expect(response.text).not.toContain('postgresql://');
  });

  it('rejects unknown write fields without echoing private input', async () => {
    const response = await request(app.getHttpServer())
      .post('/api/v1/validation-probe')
      .send({ name: 'ok', secretValue: 'must-not-echo' })
      .expect(400);
    expect(response.body.code).toBe('VALIDATION');
    expect(response.text).not.toContain('must-not-echo');
  });
});
