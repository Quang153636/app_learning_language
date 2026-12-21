import { FixtureTtsAdapter } from './tts.port';

describe('declared local TTS fixture', () => {
  const sourceKind = 'VOCABULARY_ITEM';
  const sourceRef = '11111111-1111-4111-8111-111111111111';
  it('binds a fixture to the exact content version', async () => {
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    const fixture = new FixtureTtsAdapter(new Map([[JSON.stringify([sourceKind, sourceRef, 'EN', 'cup', null, 1]), wav]]));
    await expect(fixture.synthesize({ sourceKind, sourceRef, language: 'EN', term: 'cup', readingText: null, contentVersion: 1 })).resolves.toEqual(wav);
    await expect(fixture.synthesize({ sourceKind, sourceRef, language: 'EN', term: 'cup', readingText: null, contentVersion: 2 })).rejects.toThrow('TTS_FIXTURE_UNAVAILABLE');
  });
  it('does not reuse bytes for a changed reading of the same term', async () => {
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    const fixture = new FixtureTtsAdapter(new Map([[JSON.stringify([sourceKind, sourceRef, 'EN', 'cup', null, 1]), wav]]));
    await expect(fixture.synthesize({ sourceKind, sourceRef, language: 'EN', term: 'cup', readingText: null, contentVersion: 1 })).resolves.toEqual(wav);
    await expect(fixture.synthesize({ sourceKind, sourceRef, language: 'EN', term: 'cup', readingText: '/kʌp/', contentVersion: 1 })).rejects.toThrow('TTS_FIXTURE_UNAVAILABLE');
  });
  it('does not lend an approved item fixture to another item with identical text', async () => {
    const wav = Buffer.from('524946462600000057415645666d742010000000010001002256000044ac00000200100064617461020000000100', 'hex');
    const approved = '11111111-1111-4111-8111-111111111111';
    const other = '22222222-2222-4222-8222-222222222222';
    const fixture = new FixtureTtsAdapter(new Map([[JSON.stringify(['VOCABULARY_ITEM', approved, 'EN', 'cup', null, 1]), wav]]));
    await expect(fixture.synthesize({ sourceKind: 'VOCABULARY_ITEM', sourceRef: approved,
      language: 'EN', term: 'cup', readingText: null, contentVersion: 1 })).resolves.toEqual(wav);
    await expect(fixture.synthesize({ sourceKind: 'VOCABULARY_ITEM', sourceRef: other,
      language: 'EN', term: 'cup', readingText: null, contentVersion: 1 })).rejects.toThrow('TTS_FIXTURE_UNAVAILABLE');
  });
});
