import { randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AuthService } from '../src/modules/identity-access/auth.service';

describe('Identity Email/Password slice on real PostgreSQL', () => {
  let prisma: PrismaService;
  let auth: AuthService;
  let now = new Date('2026-12-16T10:00:00Z');
  let failMail = false;
  const mail: { email: string; code: string }[] = [];
  const keys: string[] = [];

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
    auth = new AuthService(
      prisma,
      {
        sendInitialCode: async (email, code) => {
          if (failMail) throw new Error('SMTP_UNAVAILABLE');
          mail.push({ email, code });
        },
      },
      { isCompromised: async () => false },
      {
        hmacKey: Buffer.alloc(32, 7),
        termsVersion: 'dev-terms-1',
        privacyVersion: 'dev-privacy-1',
      },
      () => now,
    );
  });

  afterAll(async () => {
    for (const key of keys) {
      const claims = await prisma.emailClaim.findMany({
        where: { emailKey: key },
      });
      await prisma.emailClaim.deleteMany({ where: { emailKey: key } });
      const attempts = await prisma.registrationAttempt.findMany({
        where: { emailKey: key },
      });
      for (const attempt of attempts) {
        await prisma.verificationProof.deleteMany({
          where: { flowId: attempt.id },
        });
        await prisma.otpChallenge.deleteMany({ where: { flowId: attempt.id } });
        await prisma.registrationPolicyAction.deleteMany({
          where: { registrationId: attempt.id },
        });
      }
      await prisma.registrationAttempt.deleteMany({ where: { emailKey: key } });
      await prisma.otpRateState.deleteMany({ where: { emailKey: key } });
      for (const claim of claims)
        if (claim.accountId) {
          await prisma.reauthGrant.deleteMany({
            where: { accountId: claim.accountId },
          });
          await prisma.authSession.deleteMany({
            where: { accountId: claim.accountId },
          });
          await prisma.passwordCredential.deleteMany({
            where: { accountId: claim.accountId },
          });
          await prisma.profileNameRevision.deleteMany({ where: { accountId: claim.accountId } });
          await prisma.profile.deleteMany({ where: { accountId: claim.accountId } });
          await prisma.account.deleteMany({ where: { id: claim.accountId } });
        }
    }
    await prisma.$disconnect();
  });

  function registration(email = `${randomUUID()}@example.test`) {
    keys.push(email.toLowerCase());
    return {
      email,
      displayName: 'Người học',
      password: 'A long safe password 2026!',
      termsAccepted: true,
      privacyAcknowledged: true,
      termsVersion: 'dev-terms-1',
      privacyVersion: 'dev-privacy-1',
    };
  }

  it('reserves one pending claim without creating an Active Account or storing a raw password', async () => {
    const input = registration();
    const started = await auth.startEmailRegistration(input);
    expect(started.attemptId).toMatch(/^[0-9a-f-]{36}$/);
    expect(started.flowSecret).toHaveLength(64);
    const attempt = await prisma.registrationAttempt.findUnique({
      where: { id: started.attemptId },
    });
    expect(attempt).toMatchObject({ status: 'PENDING', email: input.email });
    expect(attempt?.passwordHash).not.toContain(input.password);
    expect(
      await prisma.emailClaim.findUnique({ where: { emailKey: input.email } }),
    ).toMatchObject({
      claimKind: 'PENDING',
      registrationId: started.attemptId,
      accountId: null,
    });
    expect(
      await prisma.account.findMany({ where: { contactEmail: input.email } }),
    ).toHaveLength(0);
  });

  it('sends a random six-digit OTP and denies a resend inside sixty seconds', async () => {
    const input = registration();
    const { attemptId, flowSecret } = await auth.startEmailRegistration(input);
    await auth.issueInitialOtp(attemptId, flowSecret);
    expect(mail.at(-1)).toMatchObject({
      email: input.email,
      code: expect.stringMatching(/^\d{6}$/),
    });
    expect(
      await prisma.otpChallenge.count({ where: { flowId: attemptId } }),
    ).toBe(1);
    await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow(
      'RATE_LIMITED',
    );
    expect(
      await prisma.otpChallenge.count({ where: { flowId: attemptId } }),
    ).toBe(1);
  });

  it('uses a matching OTP once, marks the pending email verified and grants no session', async () => {
    const input = registration();
    const { attemptId, flowSecret } = await auth.startEmailRegistration(input);
    const sessionsBeforeVerification = await prisma.authSession.count();
    await auth.issueInitialOtp(attemptId, flowSecret);
    expect(
      await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code),
    ).toEqual({ verified: true });
    expect(
      (
        await prisma.registrationAttempt.findUnique({
          where: { id: attemptId },
        })
      )?.emailVerifiedAt,
    ).not.toBeNull();
    await expect(
      auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code),
    ).rejects.toThrow();
    expect(await prisma.authSession.count()).toBe(sessionsBeforeVerification);
  });

  it('does not issue another initial-verification OTP after that email is verified', async () => {
    const { attemptId, flowSecret } = await auth.startEmailRegistration(registration());
    await auth.issueInitialOtp(attemptId, flowSecret);
    const code = mail.at(-1)!.code;
    await auth.verifyInitialOtp(attemptId, flowSecret, code);
    const before = await prisma.otpChallenge.count({ where: { flowId: attemptId } });
    await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow('FLOW_INVALID');
    expect(await prisma.otpChallenge.count({ where: { flowId: attemptId } })).toBe(before);
  });

  it('completes registration atomically only after verification and current policy actions', async () => {
    const input = registration();
    const { attemptId, flowSecret } = await auth.startEmailRegistration(input);
    const completion = {
      attemptId,
      flowSecret,
      termsVersion: input.termsVersion,
      privacyVersion: input.privacyVersion,
      termsAccepted: true,
      privacyAcknowledged: true,
    };
    await expect(auth.completeEmailRegistration(completion)).rejects.toThrow();
    await auth.issueInitialOtp(attemptId, flowSecret);
    await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
    const result = await auth.completeEmailRegistration(completion);
    expect(result.accountId).toMatch(/^[0-9a-f-]{36}$/);
    expect(
      await prisma.account.findUnique({ where: { id: result.accountId } }),
    ).toMatchObject({
      contactEmail: input.email,
      displayName: input.displayName,
      status: 'ACTIVE',
    });
    expect(
      await prisma.emailClaim.findUnique({ where: { emailKey: input.email } }),
    ).toMatchObject({
      claimKind: 'ACCOUNT',
      accountId: result.accountId,
      registrationId: null,
    });
    expect(
      (
        await prisma.passwordCredential.findUnique({
          where: { accountId: result.accountId },
        })
      )?.passwordHash,
    ).not.toContain(input.password);
    await expect(auth.completeEmailRegistration(completion)).rejects.toThrow();
    expect(
      await prisma.account.count({ where: { contactEmail: input.email } }),
    ).toBe(1);
  });

  it('D11 binds exactly one completed I05 to the active Account, with no v2 transfer', async () => {
    const input = registration();
    const isolated = new AuthService(prisma, { sendInitialCode: async (email, code) => { mail.push({email, code}); } },
      { isCompromised: async () => false }, { hmacKey: Buffer.alloc(32,7), termsVersion: input.termsVersion, privacyVersion: input.privacyVersion, bindRegistrationEvidence: true }, () => now);
    const attempt = await isolated.startEmailRegistration(input);
    await isolated.issueInitialOtp(attempt.attemptId, attempt.flowSecret);
    await isolated.verifyInitialOtp(attempt.attemptId, attempt.flowSecret, mail.at(-1)!.code);
    const complete = () => isolated.completeEmailRegistration({...input,...attempt});
    const results = await Promise.allSettled([complete(), complete()]);
    expect(results.filter(r => r.status === 'fulfilled')).toHaveLength(1);
    const {accountId} = (results.find(r => r.status === 'fulfilled') as PromiseFulfilledResult<{accountId:string}>).value;
    const check = (id:string, terms=input.termsVersion) => prisma.$transaction(tx =>
      isolated.hasRegistrationEvidence(tx,id,terms,input.privacyVersion));
    expect(await check(accountId)).toBe(true);
    expect(await check(randomUUID())).toBe(false);
    // Completing I05 without the opt-in must never acquire evidence via the new reader.
    const other=registration();
    const previous=await auth.startEmailRegistration(other);
    await auth.issueInitialOtp(previous.attemptId,previous.flowSecret);
    await auth.verifyInitialOtp(previous.attemptId,previous.flowSecret,mail.at(-1)!.code);
    const historical=await auth.completeEmailRegistration({...previous,...other});
    expect(await check(historical.accountId)).toBe(false);
    expect(await prisma.registrationEvidence.count({where:{accountId:historical.accountId}})).toBe(0);
    expect(await check(accountId,'different-terms')).toBe(false);
    expect(await prisma.profilePolicyAction.count({where:{accountId}})).toBe(0);
  });

  it('D11 rejects changing both versions between I01 and I05 and rolls back a failed binding', async () => {
    const input = registration();
    const attempt = await auth.startEmailRegistration(input);
    await auth.issueInitialOtp(attempt.attemptId, attempt.flowSecret);
    await auth.verifyInitialOtp(attempt.attemptId, attempt.flowSecret, mail.at(-1)!.code);
    const settings = {hmacKey: Buffer.alloc(32,7), termsVersion:input.termsVersion,privacyVersion:input.privacyVersion,bindRegistrationEvidence:true};
    const complete = (db:PrismaService, versions = settings) => new AuthService(db,
      {sendInitialCode:async()=>{throw Error('unexpected mail');}}, {isCompromised:async()=>{throw Error('unexpected lookup');}},
      versions,()=>now).completeEmailRegistration({...input,...attempt,termsVersion:versions.termsVersion,privacyVersion:versions.privacyVersion});
    await expect(complete(prisma, {...settings, termsVersion:'test-new',privacyVersion:'test-new'})).rejects.toThrow('POLICY_CHANGED');
    const failed = prisma.$extends({query:{registrationEvidence:{async create({args,query}){
      await query(args);
      throw Error('binding fault');
    }}}});
    await expect(complete(failed as unknown as PrismaService)).rejects.toThrow('binding fault');
    expect(await prisma.account.count({where:{contactEmail:input.email}})).toBe(0);
    expect(await prisma.registrationAttempt.findUnique({where:{id:attempt.attemptId}})).toMatchObject({status:'PENDING'});
    expect(await prisma.registrationPolicyAction.count({where:{registrationId:attempt.attemptId}})).toBe(2);
    expect(await prisma.registrationEvidence.count({where:{registrationId:attempt.attemptId}})).toBe(0);
    const {accountId}=await complete(prisma);
    expect(await prisma.registrationEvidence.findUnique({where:{accountId}})).toMatchObject({registrationId:attempt.attemptId});
  });

  it('signs in only a completed Active account with a Backend opaque session', async () => {
    const input = registration();
    const { attemptId, flowSecret } = await auth.startEmailRegistration(input);
    await expect(
      auth.signInEmail(input.email, input.password, false),
    ).rejects.toThrow();
    await auth.issueInitialOtp(attemptId, flowSecret);
    await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
    const { accountId } = await auth.completeEmailRegistration({
      attemptId,
      flowSecret,
      termsVersion: input.termsVersion,
      privacyVersion: input.privacyVersion,
      termsAccepted: true,
      privacyAcknowledged: true,
    });
    const signed = await auth.signInEmail(input.email, input.password, false);
    expect(signed).toMatchObject({
      accountId,
      token: expect.stringMatching(/^[0-9a-f]{64}$/),
    });
    expect(await auth.resolveSession(signed.token)).toEqual({
      accountId,
      sessionId: signed.sessionId,
    });
    expect(
      (await prisma.authSession.findUnique({ where: { id: signed.sessionId } }))
        ?.secretDigest,
    ).not.toBe(signed.token);
    await expect(
      auth.signInEmail(input.email, 'wrong password', false),
    ).rejects.toThrow();
  });

  it('revokes the current session and then all sessions without restoring them on replay', async () => {
    const input = registration();
    const { attemptId, flowSecret } = await auth.startEmailRegistration(input);
    await auth.issueInitialOtp(attemptId, flowSecret);
    await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
    await auth.completeEmailRegistration({
      attemptId,
      flowSecret,
      termsVersion: input.termsVersion,
      privacyVersion: input.privacyVersion,
      termsAccepted: true,
      privacyAcknowledged: true,
    });
    const first = await auth.signInEmail(input.email, input.password, false);
    const second = await auth.signInEmail(input.email, input.password, true);
    await auth.logout(first.token, false);
    await expect(auth.resolveSession(first.token)).rejects.toThrow(
      'SESSION_INVALID',
    );
    expect(await auth.resolveSession(second.token)).toMatchObject({
      accountId: second.accountId,
    });
    await auth.logout(second.token, true);
    await expect(auth.resolveSession(second.token)).rejects.toThrow(
      'SESSION_INVALID',
    );
  });

  it('updates idle time for deliberate activity without extending the absolute seven-day deadline', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
      await auth.completeEmailRegistration({
        attemptId,
        flowSecret,
        termsVersion: input.termsVersion,
        privacyVersion: input.privacyVersion,
        termsAccepted: true,
        privacyAcknowledged: true,
      });
      const signed = await auth.signInEmail(input.email, input.password, false);
      now = new Date(origin.getTime() + 23 * 3_600_000);
      await auth.noteUserActivity(signed.token);
      now = new Date(origin.getTime() + 25 * 3_600_000);
      expect(await auth.resolveSession(signed.token)).toMatchObject({
        accountId: signed.accountId,
      });
      for (let day = 2; day <= 7; day++) {
        now = new Date(origin.getTime() + day * 23 * 3_600_000);
        await auth.noteUserActivity(signed.token);
      }
      now = new Date(origin.getTime() + 7 * 86_400_000);
      await expect(auth.resolveSession(signed.token)).rejects.toThrow(
        'SESSION_INVALID',
      );
    } finally {
      now = origin;
    }
  });

  it('uses seven-day idle and thirty-day absolute limits for Remember Me', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
      await auth.completeEmailRegistration({
        attemptId,
        flowSecret,
        termsVersion: input.termsVersion,
        privacyVersion: input.privacyVersion,
        termsAccepted: true,
        privacyAcknowledged: true,
      });
      const signed = await auth.signInEmail(input.email, input.password, true);
      now = new Date(origin.getTime() + 6 * 86_400_000);
      expect(await auth.resolveSession(signed.token)).toMatchObject({
        accountId: signed.accountId,
      });
      await auth.noteUserActivity(signed.token);
      now = new Date(origin.getTime() + 7 * 86_400_000);
      expect(await auth.resolveSession(signed.token)).toMatchObject({
        accountId: signed.accountId,
      });
      for (let day = 12; day <= 27; day += 5) {
        now = new Date(origin.getTime() + day * 86_400_000);
        await auth.noteUserActivity(signed.token);
      }
      now = new Date(origin.getTime() + 30 * 86_400_000);
      await expect(auth.resolveSession(signed.token)).rejects.toThrow(
        'SESSION_INVALID',
      );
    } finally {
      now = origin;
    }
  });

  it('invalidates the fifth wrong OTP and restricts the tenth wrong attempt across codes for thirty minutes', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      const first = mail.at(-1)!.code;
      const wrong = first === '999999' ? '888888' : '999999';
      for (let i = 0; i < 5; i++)
        await expect(
          auth.verifyInitialOtp(attemptId, flowSecret, wrong),
        ).rejects.toThrow('OTP_INVALID_OR_EXPIRED');
      await expect(
        auth.verifyInitialOtp(attemptId, flowSecret, first),
      ).rejects.toThrow('OTP_INVALID_OR_EXPIRED');
      now = new Date(origin.getTime() + 60_000);
      await auth.issueInitialOtp(attemptId, flowSecret);
      for (let i = 0; i < 5; i++)
        await expect(
          auth.verifyInitialOtp(attemptId, flowSecret, wrong),
        ).rejects.toThrow('OTP_INVALID_OR_EXPIRED');
      await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow(
        'RATE_LIMITED',
      );
      const rate = await prisma.otpRateState.findUniqueOrThrow({
        where: {
          emailKey_purpose: {
            emailKey: input.email,
            purpose: 'INITIAL_REGISTRATION',
          },
        },
      });
      expect(rate.failedTotal).toBe(10);
      expect(rate.restrictedUntil?.getTime()).toBe(now.getTime() + 30 * 60_000);
      now = new Date(now.getTime() + 30 * 60_000);
      await auth.issueInitialOtp(attemptId, flowSecret);
    } finally {
      now = origin;
    }
  });

  it('rejects the correct OTP at exactly 600 seconds without verifying the email', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      const code = mail.at(-1)!.code;
      now = new Date(origin.getTime() + 600_000);
      await expect(
        auth.verifyInitialOtp(attemptId, flowSecret, code),
      ).rejects.toThrow('OTP_INVALID_OR_EXPIRED');
      expect(
        (
          await prisma.registrationAttempt.findUniqueOrThrow({
            where: { id: attemptId },
          })
        ).emailVerifiedAt,
      ).toBeNull();
    } finally {
      now = origin;
    }
  });

  it('serializes simultaneous claims and completion without producing two Accounts', async () => {
    const input = registration();
    const starts = await Promise.all([
      auth.startEmailRegistration(input),
      auth.startEmailRegistration(input),
    ]);
    expect(
      await prisma.registrationAttempt.count({
        where: { emailKey: input.email },
      }),
    ).toBe(1);
    const claim = await prisma.emailClaim.findUniqueOrThrow({
      where: { emailKey: input.email },
    });
    const chosen = starts.find(
      (item) => item.attemptId === claim.registrationId,
    )!;
    await auth.issueInitialOtp(chosen.attemptId, chosen.flowSecret);
    await auth.verifyInitialOtp(
      chosen.attemptId,
      chosen.flowSecret,
      mail.at(-1)!.code,
    );
    const completion = {
      attemptId: chosen.attemptId,
      flowSecret: chosen.flowSecret,
      termsVersion: input.termsVersion,
      privacyVersion: input.privacyVersion,
      termsAccepted: true,
      privacyAcknowledged: true,
    };
    const outcomes = await Promise.allSettled([
      auth.completeEmailRegistration(completion),
      auth.completeEmailRegistration(completion),
    ]);
    expect(outcomes.filter((item) => item.status === 'fulfilled')).toHaveLength(
      1,
    );
    expect(
      await prisma.account.count({ where: { contactEmail: input.email } }),
    ).toBe(1);
  });

  it('preserves the old OTP when a replacement email cannot be sent', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      const oldCode = mail.at(-1)!.code;
      now = new Date(origin.getTime() + 60_000);
      failMail = true;
      await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow(
        'SMTP_UNAVAILABLE',
      );
      failMail = false;
      expect(
        await prisma.otpChallenge.count({ where: { flowId: attemptId } }),
      ).toBe(1);
      expect(
        await auth.verifyInitialOtp(attemptId, flowSecret, oldCode),
      ).toEqual({ verified: true });
    } finally {
      now = origin;
      failMail = false;
    }
  });

  it('enforces three codes per rolling hour and five per rolling day, counting the first code', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      for (const seconds of [0, 60, 120]) {
        now = new Date(origin.getTime() + seconds * 1000);
        await auth.issueInitialOtp(attemptId, flowSecret);
      }
      now = new Date(origin.getTime() + 180_000);
      await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow(
        'RATE_LIMITED',
      );
      for (const hours of [1, 2]) {
        now = new Date(origin.getTime() + hours * 3_600_000);
        await auth.issueInitialOtp(attemptId, flowSecret);
      }
      now = new Date(origin.getTime() + 3 * 3_600_000);
      await expect(auth.issueInitialOtp(attemptId, flowSecret)).rejects.toThrow(
        'RATE_LIMITED',
      );
      expect(
        await prisma.otpChallenge.count({ where: { flowId: attemptId } }),
      ).toBe(5);
      now = new Date(origin.getTime() + 86_400_000);
      await auth.issueInitialOtp(attemptId, flowSecret);
    } finally {
      now = origin;
    }
  });

  it('issues a fresh password reauthentication grant bound to the exact session and action for 300 seconds', async () => {
    const origin = now;
    try {
      const input = registration();
      const { attemptId, flowSecret } =
        await auth.startEmailRegistration(input);
      await auth.issueInitialOtp(attemptId, flowSecret);
      await auth.verifyInitialOtp(attemptId, flowSecret, mail.at(-1)!.code);
      await auth.completeEmailRegistration({
        attemptId,
        flowSecret,
        termsVersion: input.termsVersion,
        privacyVersion: input.privacyVersion,
        termsAccepted: true,
        privacyAcknowledged: true,
      });
      const signed = await auth.signInEmail(input.email, input.password, false);
      await expect(
        auth.reauthenticate(
          signed.token,
          'wrong password',
          'ENVIRONMENT_DELETE',
        ),
      ).rejects.toThrow();
      const grant = await auth.reauthenticate(
        signed.token,
        input.password,
        'ENVIRONMENT_DELETE',
      );
      expect(grant.grant).toHaveLength(64);
      const context = await auth.resolveSession(signed.token);
      await expect(
        prisma.$transaction((tx) =>
          auth.consumeReauth(tx, context, grant.grant, 'EMAIL_CHANGE'),
        ),
      ).rejects.toThrow();
      now = new Date(origin.getTime() + 299_000);
      await prisma.$transaction((tx) =>
        auth.consumeReauth(tx, context, grant.grant, 'ENVIRONMENT_DELETE'),
      );
      await expect(
        prisma.$transaction((tx) =>
          auth.consumeReauth(tx, context, grant.grant, 'ENVIRONMENT_DELETE'),
        ),
      ).rejects.toThrow();
      const another = await auth.reauthenticate(
        signed.token,
        input.password,
        'ENVIRONMENT_DELETE',
      );
      now = new Date(origin.getTime() + 599_000);
      await expect(
        prisma.$transaction((tx) =>
          auth.consumeReauth(tx, context, another.grant, 'ENVIRONMENT_DELETE'),
        ),
      ).rejects.toThrow();
    } finally {
      now = origin;
    }
  });
});
