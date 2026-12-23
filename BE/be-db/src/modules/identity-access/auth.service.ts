import type { PrismaService } from '../../platform/persistence/prisma.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { BreachScreen } from './domain/password-policy';
import {
  randomBytes,
  randomUUID,
  randomInt,
  createHash,
  createHmac,
  timingSafeEqual,
} from 'node:crypto';
import * as argon2 from 'argon2';
import { emailKey } from './domain/email-key';
import { validateNewPassword } from './domain/password-policy';
import { normalizeDisplayName } from '../profile/domain/display-name';
import { createRegistrationProfileInTransaction } from '../profile/profile-registration';

function digest(value: string): string {
  return createHash('sha256').update(value).digest('hex');
}

function secret(): string {
  return randomBytes(32).toString('hex');
}

function equalDigest(actual: string, expected: string): boolean {
  return (
    /^[0-9a-f]{64}$/u.test(actual) &&
    timingSafeEqual(Buffer.from(actual, 'hex'), Buffer.from(expected, 'hex'))
  );
}

function isUniqueConflict(error: unknown): boolean {
  return (
    typeof error === 'object' &&
    error !== null &&
    'code' in error &&
    error.code === 'P2002'
  );
}

const dummyPasswordHash = argon2.hash(randomBytes(32), {
  type: argon2.argon2id,
  memoryCost: 19456,
  timeCost: 2,
  parallelism: 1,
});

export interface VerificationMail {
  sendInitialCode(email: string, code: string): Promise<void>;
}

export interface AuthSettings {
  bindRegistrationEvidence?: boolean;
  hmacKey: Buffer;
  termsVersion: string;
  privacyVersion: string;
}

export interface StartEmailRegistration {
  email: string;
  displayName: string;
  password: string;
  termsAccepted: boolean;
  privacyAcknowledged: boolean;
  termsVersion: string;
  privacyVersion: string;
}

export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly mail: VerificationMail,
    private readonly screen: BreachScreen,
    private readonly settings: AuthSettings,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async acceptAccountDeletionInTransaction(tx: Prisma.TransactionClient,
    actor: { accountId: string; sessionId: string }, expectedVersion: number,
    grant: string, now: Date): Promise<void> {
    if (!Number.isSafeInteger(expectedVersion) || expectedVersion < 1 || !Number.isFinite(now.getTime()))
      throw new Error('ACCOUNT_DELETION_INVALID');
    await this.consumeReauth(tx, actor, grant, 'ACCOUNT_DELETE');
    const changed = await tx.account.updateMany({ where: { id: actor.accountId, status: 'ACTIVE',
      inaccessibleAt: null, version: expectedVersion }, data: { status: 'DELETING', inaccessibleAt: now,
      version: { increment: 1 } } });
    if (changed.count !== 1) throw new Error('ACCOUNT_VERSION_CONFLICT');
    await tx.authSession.updateMany({ where: { accountId: actor.accountId, revokedAt: null }, data: { revokedAt: now } });
    await tx.reauthGrant.updateMany({ where: { accountId: actor.accountId, revokedAt: null }, data: { revokedAt: now } });
  }

  async removeAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    const claims = await tx.emailClaim.findMany({ where: { accountId }, select: { emailKey: true, registrationId: true } });
    const registrationIds = claims.flatMap((row) => row.registrationId ? [row.registrationId] : []);
    if (this.settings.bindRegistrationEvidence) {
      const bound = await tx.registrationEvidence.findUnique({ where: { accountId } });
      if (bound) registrationIds.push(bound.registrationId);
    }
    const emailKeys = claims.map((row) => row.emailKey);
    await tx.reauthGrant.deleteMany({ where: { accountId } });
    await tx.authSession.deleteMany({ where: { accountId } });
    await tx.passwordCredential.deleteMany({ where: { accountId } });
    await tx.emailClaim.deleteMany({ where: { accountId } });
    if (registrationIds.length) {
      await tx.otpChallenge.deleteMany({ where: { flowId: { in: registrationIds } } });
      await tx.verificationProof.deleteMany({ where: { flowId: { in: registrationIds } } });
      await tx.registrationPolicyAction.deleteMany({ where: { registrationId: { in: registrationIds } } });
      await tx.registrationAttempt.deleteMany({ where: { id: { in: registrationIds } } });
    }
    if (emailKeys.length) await tx.otpRateState.deleteMany({ where: { emailKey: { in: emailKeys } } });
    await tx.account.delete({ where: { id: accountId } });
  }

  async startEmailRegistration(
    input: StartEmailRegistration,
  ): Promise<{ attemptId: string; flowSecret: string }> {
    const address = emailKey(input.email);
    let name: string;
    try { name = normalizeDisplayName(input.displayName); }
    catch { throw new Error('REGISTRATION_INVALID'); }
    if (
      !input.termsAccepted ||
      !input.privacyAcknowledged ||
      input.termsVersion !== this.settings.termsVersion ||
      input.privacyVersion !== this.settings.privacyVersion ||
      !name
    )
      throw new Error('REGISTRATION_INVALID');
    await validateNewPassword(input.password, this.screen);
    const passwordHash = await argon2.hash(input.password, {
      type: argon2.argon2id,
      memoryCost: 19456,
      timeCost: 2,
      parallelism: 1,
    });
    const attemptId = randomUUID();
    const flowSecret = secret();
    const createdAt = this.now();
    const expiresAt = new Date(createdAt.getTime() + 168 * 60 * 60 * 1000);
    try {
      const accepted = await this.prisma.$transaction(async (tx) => {
        if (
          await tx.emailClaim.findUnique({ where: { emailKey: address.key } })
        )
          return false;
        await tx.registrationAttempt.create({
          data: {
            id: attemptId,
            email: address.email,
            emailKey: address.key,
            displayName: name,
            passwordHash,
            flowSecretDigest: digest(flowSecret),
            termsVersion: input.termsVersion,
            privacyVersion: input.privacyVersion,
            createdAt,
            expiresAt,
            status: 'PENDING',
          },
        });
        await tx.emailClaim.create({
          data: {
            emailKey: address.key,
            claimKind: 'PENDING',
            registrationId: attemptId,
            claimedAt: createdAt,
          },
        });
        await tx.registrationPolicyAction.createMany({
          data: [
            {
              registrationId: attemptId,
              documentKind: 'TERMS',
              documentVersion: input.termsVersion,
              actionKind: 'ACCEPTED',
              actedAt: createdAt,
            },
            {
              registrationId: attemptId,
              documentKind: 'PRIVACY',
              documentVersion: input.privacyVersion,
              actionKind: 'PRESENTED',
              actedAt: createdAt,
            },
          ],
        });
        return true;
      });
      if (accepted) return { attemptId, flowSecret };
    } catch (error) {
      if (!isUniqueConflict(error)) throw error;
    }
    // Same shape for completed and pending claims; the opaque values confer no right.
    return { attemptId: randomUUID(), flowSecret: secret() };
  }

  private otpDigest(id: string, key: string, code: string): string {
    return createHmac('sha256', this.settings.hmacKey)
      .update(`${id}|${key}|INITIAL_REGISTRATION|${code}`)
      .digest('hex');
  }

  private async liveAttempt(attemptId: string, flowSecret: string) {
    if (
      !/^[0-9a-f]{8}-[0-9a-f-]{27,}$/iu.test(attemptId) ||
      !/^[0-9a-f]{64}$/iu.test(flowSecret)
    )
      throw new Error('FLOW_INVALID');
    const attempt = await this.prisma.registrationAttempt.findUnique({
      where: { id: attemptId },
    });
    if (
      !attempt ||
      !equalDigest(digest(flowSecret), attempt.flowSecretDigest) ||
      attempt.status !== 'PENDING' ||
      this.now().getTime() >= attempt.expiresAt.getTime()
    ) {
      throw new Error('FLOW_INVALID');
    }
    return attempt;
  }

  async issueInitialOtp(attemptId: string, flowSecret: string): Promise<void> {
    const attempt = await this.liveAttempt(attemptId, flowSecret);
    await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT email_key FROM email_claim WHERE email_key = ${attempt.emailKey} FOR UPDATE`;
      const live = await tx.registrationAttempt.findUniqueOrThrow({
        where: { id: attemptId },
      });
      if (
        live.status !== 'PENDING' ||
        live.emailVerifiedAt ||
        this.now() >= live.expiresAt
      )
        throw new Error('FLOW_INVALID');
      const rate = await tx.otpRateState.upsert({
        where: {
          emailKey_purpose: {
            emailKey: attempt.emailKey,
            purpose: 'INITIAL_REGISTRATION',
          },
        },
        create: { emailKey: attempt.emailKey, purpose: 'INITIAL_REGISTRATION' },
        update: {},
      });
      const now = this.now();
      if (rate.restrictedUntil && now < rate.restrictedUntil)
        throw new Error('RATE_LIMITED');
      const issued = await tx.otpChallenge.findMany({
        where: {
          emailKey: attempt.emailKey,
          purpose: 'INITIAL_REGISTRATION',
          issuedAt: { gt: new Date(now.getTime() - 86_400_000) },
        },
        orderBy: { issuedAt: 'desc' },
      });
      if (
        issued.length &&
        now.getTime() - issued[0].issuedAt.getTime() < 60_000
      )
        throw new Error('RATE_LIMITED');
      if (
        issued.filter(
          (item) => now.getTime() - item.issuedAt.getTime() < 3_600_000,
        ).length >= 3 ||
        issued.length >= 5
      ) {
        throw new Error('RATE_LIMITED');
      }
      const code = randomInt(0, 1_000_000).toString().padStart(6, '0');
      const id = randomUUID();
      await this.mail.sendInitialCode(attempt.email, code);
      await tx.otpChallenge.updateMany({
        where: {
          emailKey: attempt.emailKey,
          purpose: 'INITIAL_REGISTRATION',
          usedAt: null,
          invalidatedAt: null,
        },
        data: { invalidatedAt: now },
      });
      await tx.otpChallenge.create({
        data: {
          id,
          emailKey: attempt.emailKey,
          purpose: 'INITIAL_REGISTRATION',
          flowId: attemptId,
          codeDigest: this.otpDigest(id, attempt.emailKey, code),
          issuedAt: now,
          expiresAt: new Date(now.getTime() + 600_000),
        },
      });
    });
  }

  async verifyInitialOtp(
    attemptId: string,
    flowSecret: string,
    code: string,
  ): Promise<{ verified: true }> {
    const attempt = await this.liveAttempt(attemptId, flowSecret);
    return this.prisma
      .$transaction(async (tx) => {
        await tx.$queryRaw`SELECT email_key FROM email_claim WHERE email_key = ${attempt.emailKey} FOR UPDATE`;
        const current = await tx.registrationAttempt.findUniqueOrThrow({
          where: { id: attemptId },
        });
        const now = this.now();
        if (
          current.status !== 'PENDING' ||
          now >= current.expiresAt ||
          current.emailVerifiedAt
        )
          throw new Error('OTP_INVALID_OR_EXPIRED');
        const rate = await tx.otpRateState.findUniqueOrThrow({
          where: {
            emailKey_purpose: {
              emailKey: attempt.emailKey,
              purpose: 'INITIAL_REGISTRATION',
            },
          },
        });
        if (rate.restrictedUntil && now < rate.restrictedUntil)
          throw new Error('RATE_LIMITED');
        if (rate.restrictedUntil && now >= rate.restrictedUntil) {
          await tx.otpRateState.update({
            where: {
              emailKey_purpose: {
                emailKey: attempt.emailKey,
                purpose: 'INITIAL_REGISTRATION',
              },
            },
            data: { failedTotal: 0, restrictedUntil: null },
          });
        }
        const challenge = await tx.otpChallenge.findFirst({
          where: {
            flowId: attemptId,
            purpose: 'INITIAL_REGISTRATION',
            usedAt: null,
            invalidatedAt: null,
            expiresAt: { gt: now },
          },
          orderBy: { issuedAt: 'desc' },
        });
        if (!challenge) throw new Error('OTP_INVALID_OR_EXPIRED');
        if (
          !/^\d{6}$/u.test(code) ||
          !equalDigest(
            this.otpDigest(challenge.id, attempt.emailKey, code),
            challenge.codeDigest,
          )
        ) {
          const nextFailures = challenge.failedAttempts + 1;
          const aggregate =
            (rate.restrictedUntil && now >= rate.restrictedUntil
              ? 0
              : rate.failedTotal) + 1;
          await tx.otpChallenge.update({
            where: { id: challenge.id },
            data: {
              failedAttempts: nextFailures,
              invalidatedAt: nextFailures >= 5 ? now : null,
            },
          });
          await tx.otpRateState.update({
            where: {
              emailKey_purpose: {
                emailKey: attempt.emailKey,
                purpose: 'INITIAL_REGISTRATION',
              },
            },
            data: {
              failedTotal: aggregate,
              restrictedUntil:
                aggregate >= 10 ? new Date(now.getTime() + 1_800_000) : null,
            },
          });
          if (aggregate >= 10) {
            await tx.otpChallenge.updateMany({
              where: {
                emailKey: attempt.emailKey,
                purpose: 'INITIAL_REGISTRATION',
                usedAt: null,
                invalidatedAt: null,
              },
              data: { invalidatedAt: now },
            });
          }
          return { verified: false as const };
        }
        await tx.otpChallenge.update({
          where: { id: challenge.id },
          data: { usedAt: now },
        });
        await tx.otpChallenge.updateMany({
          where: {
            emailKey: attempt.emailKey,
            purpose: 'INITIAL_REGISTRATION',
            usedAt: null,
            invalidatedAt: null,
          },
          data: { invalidatedAt: now },
        });
        await tx.registrationAttempt.update({
          where: { id: attemptId },
          data: { emailVerifiedAt: now },
        });
        return { verified: true as const };
      })
      .then((result) => {
        if (!result.verified) throw new Error('OTP_INVALID_OR_EXPIRED');
        return result;
      });
  }

  async hasRegistrationEvidence(tx: Prisma.TransactionClient, accountId: string, termsVersion: string, privacyVersion: string): Promise<boolean> {
    if (!this.settings.bindRegistrationEvidence || termsVersion !== this.settings.termsVersion ||
        privacyVersion !== this.settings.privacyVersion) return false;
    return !!await tx.registrationEvidence.findFirst({
      where: {
        accountId, account: { status: 'ACTIVE', inaccessibleAt: null },
        registration: { status: 'COMPLETED', termsVersion, privacyVersion, AND: [
          { policyActions: { some: { documentKind: 'TERMS', documentVersion: termsVersion, actionKind: 'ACCEPTED' } } },
          { policyActions: { some: { documentKind: 'PRIVACY', documentVersion: privacyVersion, actionKind: 'PRESENTED' } } },
        ] },
      },
      select: { accountId: true },
    });
  }

  async completeEmailRegistration(input: {
    attemptId: string;
    flowSecret: string;
    termsVersion: string;
    privacyVersion: string;
    termsAccepted: boolean;
    privacyAcknowledged: boolean;
  }): Promise<{ accountId: string }> {
    const attempt = await this.liveAttempt(input.attemptId, input.flowSecret);
    if (
      !input.termsAccepted ||
      !input.privacyAcknowledged ||
      input.termsVersion !== this.settings.termsVersion ||
      input.privacyVersion !== this.settings.privacyVersion
    ) {
      throw new Error('POLICY_CHANGED');
    }
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT email_key FROM email_claim WHERE email_key = ${attempt.emailKey} FOR UPDATE`;
      const current = await tx.registrationAttempt.findUniqueOrThrow({
        where: { id: input.attemptId },
      });
      const claim = await tx.emailClaim.findUnique({
        where: { emailKey: attempt.emailKey },
      });
      const now = this.now();
      if (
        current.status !== 'PENDING' ||
        now >= current.expiresAt ||
        !current.emailVerifiedAt ||
        !current.passwordHash ||
        claim?.claimKind !== 'PENDING' ||
        claim.registrationId !== current.id
      ) {
        throw new Error('FLOW_INVALID');
      }
      if (this.settings.bindRegistrationEvidence && (current.termsVersion !== input.termsVersion ||
        current.privacyVersion !== input.privacyVersion)) throw new Error('POLICY_CHANGED');
      const accountId = randomUUID();
      await tx.account.create({
        data: {
          id: accountId,
          contactEmail: current.email,
          contactEmailVerifiedAt: current.emailVerifiedAt,
          displayName: current.displayName,
          status: 'ACTIVE',
          createdAt: now,
        },
      });
      await createRegistrationProfileInTransaction(tx, accountId, current.displayName);
      await tx.passwordCredential.create({
        data: { accountId, passwordHash: current.passwordHash, updatedAt: now },
      });
      await tx.emailClaim.update({
        where: { emailKey: current.emailKey },
        data: {
          claimKind: 'ACCOUNT',
          registrationId: null,
          accountId,
        },
      });
      await tx.registrationPolicyAction.createMany({
        data: [
          {
            registrationId: current.id,
            documentKind: 'TERMS',
            documentVersion: input.termsVersion,
            actionKind: 'ACCEPTED',
            actedAt: now,
          },
          {
            registrationId: current.id,
            documentKind: 'PRIVACY',
            documentVersion: input.privacyVersion,
            actionKind: 'PRESENTED',
            actedAt: now,
          },
        ],
      });
      await tx.registrationAttempt.update({
        where: { id: current.id },
        data: {
          status: 'COMPLETED',
          passwordHash: null,
          flowSecretDigest: digest(secret()),
        },
      });
      if (this.settings.bindRegistrationEvidence) {
        await tx.registrationEvidence.create({ data: { accountId, registrationId: current.id } });
      }
      return { accountId };
    });
  }

  async signInEmail(
    email: string,
    password: string,
    rememberMe: boolean,
  ): Promise<{
    token: string;
    sessionId: string;
    accountId: string;
    absoluteExpiresAt: Date;
  }> {
    let key: string;
    try {
      key = emailKey(email).key;
    } catch {
      throw new Error('INVALID_CREDENTIALS');
    }
    if (
      typeof password !== 'string' ||
      Buffer.byteLength(password, 'utf8') > 1024
    ) {
      throw new Error('INVALID_CREDENTIALS');
    }
    const claim = await this.prisma.emailClaim.findUnique({
      where: { emailKey: key },
    });
    if (!claim?.accountId) {
      await argon2.verify(await dummyPasswordHash, password);
      throw new Error('INVALID_CREDENTIALS');
    }
    const accountId = claim.accountId;
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM account WHERE id = ${accountId}::uuid FOR UPDATE`;
      const account = await tx.account.findUniqueOrThrow({
        where: { id: accountId },
      });
      const currentClaim = await tx.emailClaim.findUnique({
        where: { emailKey: key },
      });
      const credential = await tx.passwordCredential.findUnique({
        where: { accountId },
      });
      const verified = await argon2.verify(
        credential?.passwordHash ?? (await dummyPasswordHash),
        password,
      );
      if (!verified || currentClaim?.accountId !== accountId)
        throw new Error('INVALID_CREDENTIALS');
      if (
        account.status !== 'ACTIVE' ||
        account.inaccessibleAt ||
        !account.contactEmailVerifiedAt
      ) {
        throw new Error('INVALID_CREDENTIALS');
      }
      const now = this.now();
      const token = secret();
      const id = randomUUID();
      const absoluteExpiresAt = new Date(
        now.getTime() + (rememberMe ? 30 : 7) * 86_400_000,
      );
      await tx.authSession.create({
        data: {
          id,
          accountId,
          secretDigest: digest(token),
          issuedAt: now,
          lastUserActivityAt: now,
          absoluteExpiresAt,
          idleSeconds: rememberMe ? 604800 : 86400,
          rememberMe,
        },
      });
      return { accountId, sessionId: id, token, absoluteExpiresAt };
    });
  }

  async resolveSession(
    token: string,
  ): Promise<{ accountId: string; sessionId: string }> {
    if (!/^[0-9a-f]{64}$/u.test(token)) throw new Error('SESSION_INVALID');
    const session = await this.prisma.authSession.findUnique({
      where: { secretDigest: digest(token) },
      include: { account: true },
    });
    const now = this.now();
    if (
      !session ||
      session.revokedAt ||
      now >= session.absoluteExpiresAt ||
      now.getTime() >=
        session.lastUserActivityAt.getTime() + session.idleSeconds * 1000 ||
      session.account.status !== 'ACTIVE' ||
      session.account.inaccessibleAt
    ) {
      throw new Error('SESSION_INVALID');
    }
    return { accountId: session.accountId, sessionId: session.id };
  }

  async logout(token: string, all: boolean): Promise<void> {
    const context = await this.resolveSession(token);
    await this.prisma.$transaction(async (tx) => {
      if (all)
        await tx.$queryRaw`SELECT id FROM account WHERE id = ${context.accountId}::uuid FOR UPDATE`;
      const current = await tx.authSession.findUniqueOrThrow({
        where: { id: context.sessionId },
      });
      const now = this.now();
      if (
        current.revokedAt ||
        now >= current.absoluteExpiresAt ||
        now.getTime() >=
          current.lastUserActivityAt.getTime() + current.idleSeconds * 1000
      ) {
        throw new Error('SESSION_INVALID');
      }
      await tx.authSession.updateMany({
        where: all
          ? { accountId: context.accountId, revokedAt: null }
          : { id: context.sessionId, revokedAt: null },
        data: { revokedAt: now },
      });
      await tx.reauthGrant.updateMany({
        where: all
          ? { accountId: context.accountId, revokedAt: null }
          : { sessionId: context.sessionId, revokedAt: null },
        data: { revokedAt: now },
      });
    });
  }

  async noteUserActivity(token: string): Promise<void> {
    const context = await this.resolveSession(token);
    await this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM auth_session WHERE id = ${context.sessionId}::uuid FOR UPDATE`;
      const session = await tx.authSession.findUniqueOrThrow({
        where: { id: context.sessionId },
        include: { account: true },
      });
      const now = this.now();
      if (
        session.revokedAt ||
        now >= session.absoluteExpiresAt ||
        now.getTime() >=
          session.lastUserActivityAt.getTime() + session.idleSeconds * 1000 ||
        session.account.status !== 'ACTIVE' ||
        session.account.inaccessibleAt
      )
        throw new Error('SESSION_INVALID');
      await tx.authSession.update({
        where: { id: session.id },
        data: { lastUserActivityAt: now },
      });
    });
  }

  async reauthenticate(
    token: string,
    password: string,
    operationScope: string,
  ): Promise<{ grant: string; expiresAt: Date }> {
    if (
      !/^[A-Z_]{1,80}$/u.test(operationScope) ||
      Buffer.byteLength(password, 'utf8') > 1024
    ) {
      throw new Error('REAUTH_INVALID');
    }
    const context = await this.resolveSession(token);
    return this.prisma.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM account WHERE id = ${context.accountId}::uuid FOR UPDATE`;
      await tx.$queryRaw`SELECT id FROM auth_session WHERE id = ${context.sessionId}::uuid FOR UPDATE`;
      const session = await tx.authSession.findUniqueOrThrow({
        where: { id: context.sessionId },
        include: { account: true },
      });
      const now = this.now();
      if (
        session.revokedAt ||
        now >= session.absoluteExpiresAt ||
        now.getTime() >=
          session.lastUserActivityAt.getTime() + session.idleSeconds * 1000 ||
        session.account.status !== 'ACTIVE' ||
        session.account.inaccessibleAt
      )
        throw new Error('SESSION_INVALID');
      const credential = await tx.passwordCredential.findUnique({
        where: { accountId: context.accountId },
      });
      if (
        !(await argon2.verify(
          credential?.passwordHash ?? (await dummyPasswordHash),
          password,
        ))
      ) {
        throw new Error('REAUTH_INVALID');
      }
      const grant = secret();
      const expiresAt = new Date(now.getTime() + 300_000);
      await tx.reauthGrant.create({
        data: {
          id: randomUUID(),
          accountId: context.accountId,
          sessionId: context.sessionId,
          secretDigest: digest(grant),
          operationScope,
          issuedAt: now,
          expiresAt,
        },
      });
      return { grant, expiresAt };
    });
  }

  async consumeReauth(
    tx: Prisma.TransactionClient,
    context: { accountId: string; sessionId: string },
    grant: string,
    operationScope: string,
  ): Promise<void> {
    if (!/^[0-9a-f]{64}$/u.test(grant)) throw new Error('REAUTH_INVALID');
    await tx.$queryRaw`SELECT id FROM account WHERE id = ${context.accountId}::uuid FOR UPDATE`;
    await tx.$queryRaw`SELECT id FROM auth_session WHERE id = ${context.sessionId}::uuid FOR UPDATE`;
    const grantDigest = digest(grant);
    await tx.$queryRaw`SELECT id FROM reauth_grant WHERE secret_digest = ${grantDigest} FOR UPDATE`;
    const [session, proof] = await Promise.all([
      tx.authSession.findUnique({
        where: { id: context.sessionId },
        include: { account: true },
      }),
      tx.reauthGrant.findUnique({ where: { secretDigest: grantDigest } }),
    ]);
    const now = this.now();
    if (
      !session ||
      session.accountId !== context.accountId ||
      session.revokedAt ||
      now >= session.absoluteExpiresAt ||
      now.getTime() >=
        session.lastUserActivityAt.getTime() + session.idleSeconds * 1000 ||
      session.account.status !== 'ACTIVE' ||
      session.account.inaccessibleAt ||
      !proof ||
      proof.accountId !== context.accountId ||
      proof.sessionId !== context.sessionId ||
      proof.operationScope !== operationScope ||
      proof.consumedAt ||
      proof.revokedAt ||
      now >= proof.expiresAt
    ) {
      throw new Error('REAUTH_INVALID');
    }
    await tx.reauthGrant.update({
      where: { id: proof.id },
      data: { consumedAt: now },
    });
  }
}
