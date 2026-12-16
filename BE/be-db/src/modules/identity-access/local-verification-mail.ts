import { createTransport } from 'nodemailer';
import type { VerificationMail } from './auth.service';

export function localVerificationMail(): VerificationMail {
  const host = process.env.AUTH_SMTP_HOST ?? '127.0.0.1';
  const port = Number(process.env.AUTH_SMTP_PORT ?? '1025');
  if (
    !['127.0.0.1', 'localhost', '::1'].includes(host) ||
    !Number.isInteger(port) ||
    port < 1 ||
    port > 65535 ||
    !['development', 'test'].includes(process.env.APP_ENV ?? '')
  ) {
    throw new Error('LOCAL_MAIL_CONFIGURATION_INVALID');
  }
  const transport = createTransport({
    host,
    port,
    secure: false,
    connectionTimeout: 3000,
  });
  return {
    async sendInitialCode(email, code) {
      try {
        await transport.sendMail({
          from: 'LINGOLENS Development <no-reply@lingolens.local>',
          to: email,
          subject: 'Mã xác minh đăng ký LINGOLENS',
          text: `Mã xác minh đăng ký của bạn: ${code}. Mã có hiệu lực trong 10 phút.`,
        });
      } catch {
        throw new Error('SMTP_UNAVAILABLE');
      }
    },
  };
}
