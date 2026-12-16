import 'dotenv/config';
import { NestFactory } from '@nestjs/core';
import { AppModule } from './app.module';
import { configureHttp } from './platform/http/configure-http';
import { loadAppConfig } from './platform/config/app-config';
import { SafeLogger } from './platform/observability/safe-logger';

async function bootstrap() {
  const config = loadAppConfig(process.env);
  const app = await NestFactory.create(AppModule, { logger: new SafeLogger() });
  configureHttp(app);
  await app.listen(config.port, '127.0.0.1');
}
void bootstrap();
