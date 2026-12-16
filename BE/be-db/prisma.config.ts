import 'dotenv/config';
import { defineConfig } from 'prisma/config';
import { loadAppConfig } from './src/platform/config/app-config';

const config = loadAppConfig(process.env);

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: { url: config.databaseUrl },
});
