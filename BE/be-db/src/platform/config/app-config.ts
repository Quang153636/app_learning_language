export type AppEnvironment = 'development' | 'test';

export interface AppConfig {
  environment: AppEnvironment;
  port: number;
  databaseUrl: string;
  d7LocalAiFixtureManifest?: string;
  d9a1LocalTtsFixtureManifest?: string;
}

function parseLocalPostgres(value: string, name: string): URL {
  let url: URL;
  try {
    url = new URL(value);
  } catch {
    throw new Error(`${name} must be a valid PostgreSQL URL`);
  }
  if (
    !['postgres:', 'postgresql:'].includes(url.protocol) ||
    !['127.0.0.1', 'localhost', '[::1]'].includes(url.hostname) ||
    !url.username ||
    !url.password ||
    decodeURIComponent(url.password).startsWith('replace-with-') ||
    !url.port ||
    url.pathname.length < 2
  ) {
    throw new Error(
      `${name} must target a password-protected local PostgreSQL database`,
    );
  }
  return url;
}

export function assertTestDatabaseIsolation(
  developmentUrl: string,
  testUrl: string,
): void {
  const development = parseLocalPostgres(developmentUrl, 'DEV_DATABASE_URL');
  const test = parseLocalPostgres(testUrl, 'TEST_DATABASE_URL');
  if (
    development.host === test.host ||
    development.pathname === test.pathname ||
    development.username === test.username ||
    development.password === test.password ||
    !development.pathname.endsWith('_dev') ||
    !test.pathname.endsWith('_test')
  ) {
    throw new Error(
      'TEST_DATABASE_URL must use a separate port, database and credential',
    );
  }
}

export function loadAppConfig(
  input: NodeJS.ProcessEnv | Record<string, string | undefined>,
): AppConfig {
  const environment = input.APP_ENV;
  if (environment !== 'development' && environment !== 'test') {
    throw new Error(
      'APP_ENV must be development or test for the C0 local runtime',
    );
  }
  const port = Number(input.PORT ?? '3000');
  if (!Number.isInteger(port) || port < 1 || port > 65535) {
    throw new Error('PORT must be an integer from 1 to 65535');
  }
  const databaseUrl = input.DATABASE_URL;
  if (!databaseUrl) throw new Error('DATABASE_URL is required');
  const selected = parseLocalPostgres(databaseUrl, 'DATABASE_URL');
  if (environment === 'development' && !selected.pathname.endsWith('_dev')) {
    throw new Error('DATABASE_URL must target a development database');
  }
  if (environment === 'test') {
    if (!input.DEV_DATABASE_URL || !input.TEST_DATABASE_URL) {
      throw new Error(
        'DEV_DATABASE_URL and TEST_DATABASE_URL are required for tests',
      );
    }
    assertTestDatabaseIsolation(
      input.DEV_DATABASE_URL,
      input.TEST_DATABASE_URL,
    );
    if (
      databaseUrl !== input.TEST_DATABASE_URL ||
      !selected.pathname.endsWith('_test')
    ) {
      throw new Error('DATABASE_URL must equal TEST_DATABASE_URL in test mode');
    }
  }
  const fixtureManifest = input.D7_LOCAL_AI_FIXTURE_MANIFEST?.trim() || undefined;
  const audioFixtureManifest = input.D9A1_LOCAL_TTS_FIXTURE_MANIFEST?.trim() || undefined;
  return {
    environment,
    port,
    databaseUrl,
    d7LocalAiFixtureManifest: fixtureManifest,
    d9a1LocalTtsFixtureManifest: audioFixtureManifest,
  };
}
