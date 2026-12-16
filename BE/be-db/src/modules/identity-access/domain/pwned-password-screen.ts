import type { BreachScreen } from './password-policy';
import { createHash } from 'node:crypto';

export class PasswordScreenUnavailable extends Error {
  constructor() {
    super('PASSWORD_SCREEN_UNAVAILABLE');
  }
}

export class PwnedPasswordScreen implements BreachScreen {
  constructor(private readonly request: typeof fetch = fetch) {}

  async isCompromised(password: string): Promise<boolean> {
    const digest = createHash('sha1')
      .update(password, 'utf8')
      .digest('hex')
      .toUpperCase();
    try {
      const response = await this.request(
        `https://api.pwnedpasswords.com/range/${digest.slice(0, 5)}`,
        {
          headers: {
            'Add-Padding': 'true',
            'User-Agent': 'LINGOLENS-PasswordScreen/1',
          },
          signal: AbortSignal.timeout(3000),
        },
      );
      if (!response.ok) throw new PasswordScreenUnavailable();
      const body = await response.text();
      if (body.length > 128_000) throw new PasswordScreenUnavailable();
      return body.split(/\r?\n/u).some((line) => {
        const [suffix, count] = line.split(':');
        return suffix === digest.slice(5) && Number(count) > 0;
      });
    } catch {
      throw new PasswordScreenUnavailable();
    }
  }
}
