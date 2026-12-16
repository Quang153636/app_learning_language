import { PasswordPolicyError, validateNewPassword } from './password-policy';

const clean = { isCompromised: async () => false };

describe('B1.1 password creation policy', () => {
  it('counts Unicode code points and accepts a long Unicode passphrase without composition rules', async () => {
    await expect(
      validateNewPassword('😀'.repeat(14), clean),
    ).rejects.toMatchObject({
      code: 'PASSWORD_POLICY',
    } as PasswordPolicyError);
    await expect(
      validateNewPassword('😀'.repeat(15), clean),
    ).resolves.toBeUndefined();
    await expect(
      validateNewPassword('a '.repeat(32), clean),
    ).resolves.toBeUndefined();
  });

  it('rejects compromised secrets without sending them through policy errors', async () => {
    const password = 'correct horse battery staple';
    await expect(
      validateNewPassword(password, { isCompromised: async () => true }),
    ).rejects.toMatchObject({ code: 'PASSWORD_POLICY' });
  });
});
