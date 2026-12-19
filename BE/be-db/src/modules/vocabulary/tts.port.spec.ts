import { FixtureTtsAdapter } from './tts.port';

describe('declared local TTS fixture', () => {
  it('does not reuse bytes for a changed reading of the same term', async () => {
    const wav = Buffer.from('524946462400000057415645666d74201000000001000100401f0000803e0000020010006461746100000000', 'hex');
    const fixture = new FixtureTtsAdapter(new Map([['EN:cup:', wav]]));
    await expect(fixture.synthesize({ language: 'EN', term: 'cup', readingText: null })).resolves.toEqual(wav);
    await expect(fixture.synthesize({ language: 'EN', term: 'cup', readingText: '/kʌp/' })).rejects.toThrow('TTS_FIXTURE_UNAVAILABLE');
  });
});
