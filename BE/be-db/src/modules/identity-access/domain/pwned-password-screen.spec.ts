import { createHash } from 'node:crypto';
import { PwnedPasswordScreen } from './pwned-password-screen';

describe('Pwned Passwords range screening', () => {
  it('sends only a five-character SHA-1 prefix and matches the full suffix locally', async () => {
    const password = 'correct horse battery staple';
    const digest = createHash('sha1')
      .update(password)
      .digest('hex')
      .toUpperCase();
    const request = jest.fn(
      async () =>
        new Response(`${digest.slice(5)}:123\r\nOTHER:0`, { status: 200 }),
    ) as unknown as typeof fetch;
    expect(await new PwnedPasswordScreen(request).isCompromised(password)).toBe(
      true,
    );
    expect(request).toHaveBeenCalledWith(
      `https://api.pwnedpasswords.com/range/${digest.slice(0, 5)}`,
      expect.objectContaining({
        headers: expect.objectContaining({ 'Add-Padding': 'true' }),
      }),
    );
    expect(JSON.stringify((request as jest.Mock).mock.calls)).not.toContain(
      password,
    );
    expect(JSON.stringify((request as jest.Mock).mock.calls)).not.toContain(
      digest,
    );
  });
});
