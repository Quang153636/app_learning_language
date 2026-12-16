import { Module } from '@nestjs/common';
import { AccountAccessService } from './account-access.service';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AuthService, type AuthSettings } from './auth.service';
import { AuthController } from './auth.controller';
import { PwnedPasswordScreen } from './domain/pwned-password-screen';
import { localVerificationMail } from './local-verification-mail';
import { AuthSessionGuard } from './auth-session.guard';

export const AUTH_MAIL = Symbol('AUTH_MAIL');
export const AUTH_SCREEN = Symbol('AUTH_SCREEN');

function localSettings(): AuthSettings {
  const key = process.env.AUTH_HMAC_KEY;
  const termsVersion = process.env.AUTH_TERMS_VERSION;
  const privacyVersion = process.env.AUTH_PRIVACY_VERSION;
  if (
    !key ||
    !/^[0-9a-f]{64}$/iu.test(key) ||
    !termsVersion ||
    !privacyVersion
  ) {
    throw new Error('AUTH_CONFIGURATION_INVALID');
  }
  return { hmacKey: Buffer.from(key, 'hex'), termsVersion, privacyVersion };
}

@Module({
  imports: [PersistenceModule],
  controllers: [AuthController],
  providers: [
    AccountAccessService,
    AuthSessionGuard,
    { provide: AUTH_MAIL, useFactory: localVerificationMail },
    { provide: AUTH_SCREEN, useFactory: () => new PwnedPasswordScreen() },
    {
      provide: AuthService,
      inject: [PrismaService, AUTH_MAIL, AUTH_SCREEN],
      useFactory: (
        prisma: PrismaService,
        mail: ReturnType<typeof localVerificationMail>,
        screen: PwnedPasswordScreen,
      ) => new AuthService(prisma, mail, screen, localSettings()),
    },
  ],
  exports: [AccountAccessService, AuthService, AuthSessionGuard],
})
export class IdentityAccessModule {}
