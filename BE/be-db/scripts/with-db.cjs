const { config } = require('dotenv');
const { spawnSync } = require('node:child_process');

config({ quiet: true });
const [target, ...command] = process.argv.slice(2);
const development = process.env.DEV_DATABASE_URL;
const test = process.env.TEST_DATABASE_URL;
if (
  !development ||
  !test ||
  !['dev', 'test'].includes(target) ||
  !command.length
) {
  throw new Error('A local dev/test database target and command are required');
}
const devUrl = new URL(development);
const testUrl = new URL(test);
if (
  devUrl.hostname !== '127.0.0.1' ||
  devUrl.port !== '55432' ||
  devUrl.pathname !== '/lingolens_dev' ||
  devUrl.username !== 'dev_user' ||
  testUrl.hostname !== '127.0.0.1' ||
  testUrl.port !== '55433' ||
  testUrl.pathname !== '/lingolens_test' ||
  testUrl.username !== 'test_user' ||
  !devUrl.password ||
  !testUrl.password ||
  decodeURIComponent(devUrl.password).startsWith('replace-with-') ||
  decodeURIComponent(testUrl.password).startsWith('replace-with-') ||
  devUrl.password === testUrl.password
) {
  throw new Error(
    'Refusing command: local dev/test databases are not isolated as expected',
  );
}
const child = spawnSync(process.execPath, command, {
  stdio: 'inherit',
  env: {
    ...process.env,
    APP_ENV: target === 'test' ? 'test' : 'development',
    DATABASE_URL: target === 'test' ? test : development,
    // HTTP E2E uses fixed synthetic policy versions. Keep them isolated from
    // the Owner-approved, versioned local development policy in .env.
    ...(target === 'test'
      ? { AUTH_TERMS_VERSION: 'dev-terms-v1', AUTH_PRIVACY_VERSION: 'dev-privacy-v1' }
      : {}),
  },
});
if (child.error) throw child.error;
process.exit(child.status ?? 1);
