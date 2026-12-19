import { localVerificationMail } from './local-verification-mail';

describe('local Mailpit verification port configuration', () => {
  const before = { host: process.env.AUTH_SMTP_HOST, port: process.env.AUTH_SMTP_PORT, appEnv: process.env.APP_ENV };
  afterAll(() => {
    if (before.host === undefined) delete process.env.AUTH_SMTP_HOST; else process.env.AUTH_SMTP_HOST = before.host;
    if (before.port === undefined) delete process.env.AUTH_SMTP_PORT; else process.env.AUTH_SMTP_PORT = before.port;
    if (before.appEnv === undefined) delete process.env.APP_ENV; else process.env.APP_ENV = before.appEnv;
  });
  it('accepts only a loopback SMTP endpoint in local test mode', () => {
    process.env.APP_ENV = 'test'; process.env.AUTH_SMTP_HOST = '127.0.0.1'; process.env.AUTH_SMTP_PORT = '1025';
    expect(localVerificationMail()).toHaveProperty('sendInitialCode');
    process.env.AUTH_SMTP_HOST = 'smtp.example.test';
    expect(localVerificationMail).toThrow('LOCAL_MAIL_CONFIGURATION_INVALID');
  });
  it('rejects production mode even with a loopback endpoint', () => {
    process.env.APP_ENV = 'production'; process.env.AUTH_SMTP_HOST = '127.0.0.1'; process.env.AUTH_SMTP_PORT = '1025';
    expect(localVerificationMail).toThrow('LOCAL_MAIL_CONFIGURATION_INVALID');
  });
});
