import { normalizeDisplayName } from './display-name';

describe('Profile display name', () => {
  it('normalizes an ordinary Unicode name and rejects invisible or overlong values', () => {
    expect(normalizeDisplayName('  Nguyễn An  ')).toBe('Nguyễn An');
    expect(() => normalizeDisplayName('\u200b')).toThrow('NAME_INVALID');
    expect(() => normalizeDisplayName(' '.repeat(3))).toThrow('NAME_INVALID');
    expect(() => normalizeDisplayName('a'.repeat(61))).toThrow('NAME_INVALID');
  });
});
