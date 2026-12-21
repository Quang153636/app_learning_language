import { loadAppConfig, assertTestDatabaseIsolation } from './app-config';

describe('C0 configuration boundary', () => {
  const development = {
    APP_ENV: 'development',
    PORT: '3000',
    DATABASE_URL: 'postgresql://dev_user:example@127.0.0.1:55432/lingolens_dev',
  };

  it('accepts a local development database and an isolated test database', () => {
    const config = loadAppConfig(development);
    expect(config.port).toBe(3000);
    expect(config.environment).toBe('development');
    expect(() =>
      assertTestDatabaseIsolation(
        development.DATABASE_URL,
        'postgresql://test_user:different@127.0.0.1:55433/lingolens_test',
      ),
    ).not.toThrow();
  });

  it('keeps the D7 local AI fixture disabled unless its manifest is explicit', () => {
    expect(loadAppConfig(development).d7LocalAiFixtureManifest).toBeUndefined();
    expect(loadAppConfig({ ...development, D7_LOCAL_AI_FIXTURE_MANIFEST: '' }).d7LocalAiFixtureManifest)
      .toBeUndefined();
    expect(
      loadAppConfig({
        ...development,
        D7_LOCAL_AI_FIXTURE_MANIFEST:
          'scripts/fixtures/d7-local-ai-fixture.json',
      }).d7LocalAiFixtureManifest,
    ).toBe('scripts/fixtures/d7-local-ai-fixture.json');
  });

  it('keeps reviewed D9A.1 audio disabled unless a local manifest is explicit', () => {
    expect(loadAppConfig(development).d9a1LocalTtsFixtureManifest).toBeUndefined();
    expect(loadAppConfig({ ...development, D9A1_LOCAL_TTS_FIXTURE_MANIFEST: '' }).d9a1LocalTtsFixtureManifest).toBeUndefined();
    expect(loadAppConfig({ ...development, D9A1_LOCAL_TTS_FIXTURE_MANIFEST: '.temp/d9a1-audio/manifest.json' }).d9a1LocalTtsFixtureManifest)
      .toBe('.temp/d9a1-audio/manifest.json');
  });

  it('fails closed when the test target is the development target', () => {
    expect(() =>
      assertTestDatabaseIsolation(
        development.DATABASE_URL,
        development.DATABASE_URL,
      ),
    ).toThrow('TEST_DATABASE_URL');
  });

  it('requires distinct development and test passwords', () => {
    expect(() =>
      assertTestDatabaseIsolation(
        development.DATABASE_URL,
        'postgresql://test_user:example@127.0.0.1:55433/lingolens_test',
      ),
    ).toThrow('TEST_DATABASE_URL');
  });

  it('rejects a nonlocal database target and an unsafe production mode', () => {
    expect(() =>
      loadAppConfig({
        ...development,
        DATABASE_URL: 'postgresql://x:y@db.example.com:5432/lingolens_dev',
      }),
    ).toThrow('DATABASE_URL');
    expect(() =>
      loadAppConfig({ ...development, APP_ENV: 'production' }),
    ).toThrow('APP_ENV');
  });

  it('rejects copied example credentials', () => {
    expect(() =>
      loadAppConfig({
        ...development,
        DATABASE_URL:
          'postgresql://dev_user:replace-with-local-dev-password@127.0.0.1:55432/lingolens_dev',
      }),
    ).toThrow('DATABASE_URL');
  });
});
