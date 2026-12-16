import { emailKey } from './email-key';

describe('DB-09 email claim key', () => {
  it('folds local case and domain IDNA without collapsing dots, plus tags or accents', () => {
    expect(emailKey('  UsEr@EXAMPLE.COM  ').key).toBe('user@example.com');
    expect(emailKey('user+tag@example.com').key).not.toBe(
      emailKey('user@example.com').key,
    );
    expect(emailKey('u.ser@example.com').key).not.toBe(
      emailKey('user@example.com').key,
    );
    expect(emailKey('É@bücher.example').key).toBe('é@xn--bcher-kva.example');
  });
});
