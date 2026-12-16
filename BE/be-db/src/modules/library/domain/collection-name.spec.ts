import { collectionName } from './collection-name';

describe('Collection name policy from B1.5 and DB-09', () => {
  it('trims Unicode whitespace and folds NFC and full case while preserving tones', () => {
    expect(collectionName('\u00a0Straße\u2003')).toEqual({
      display: 'Straße',
      key: 'strasse',
    });
    expect(collectionName('A\u0301NH')).toEqual({
      display: 'A\u0301NH',
      key: 'ánh',
    });
    expect(collectionName('MÁ')).not.toHaveProperty(
      'key',
      collectionName('MA').key,
    );
  });

  it('rejects empty, invisible, control and over-60-code-point names', () => {
    expect(() => collectionName('  ')).toThrow();
    expect(() => collectionName('\u200b')).toThrow();
    expect(() => collectionName('a\n')).toThrow();
    expect(() => collectionName('a'.repeat(61))).toThrow();
    expect(collectionName('🙂'.repeat(60)).key).toBe('🙂'.repeat(60));
  });
});
