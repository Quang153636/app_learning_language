export interface BreachScreen {
  isCompromised(password: string): Promise<boolean>;
}

export class PasswordPolicyError extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}

export async function validateNewPassword(
  password: string,
  screen: BreachScreen,
): Promise<void> {
  const points = Array.from(password);
  if (
    points.length < 15 ||
    points.length > 256 ||
    Buffer.byteLength(password, 'utf8') > 1024 ||
    points.some((point) => {
      const value = point.codePointAt(0)!;
      return value < 32 || value === 127;
    })
  ) {
    throw new PasswordPolicyError('PASSWORD_POLICY');
  }
  if (await screen.isCompromised(password)) {
    throw new PasswordPolicyError('PASSWORD_POLICY');
  }
}
