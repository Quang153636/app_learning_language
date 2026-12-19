import { applyDraftEdit, validateDuplicateReview } from './draft-policy';

describe('C4.3 draft policy', () => {
  it('requires an exact duplicate snapshot and explicit sense decision', () => {
    const matches = [{ id: 'a', version: 2 }];
    expect(() => validateDuplicateReview(matches, { decision: 'CREATE_NEW', reviewedCandidates: [] })).toThrow('DUPLICATE_REVIEW_REQUIRED');
    expect(() => validateDuplicateReview(matches, { decision: 'DISTINCT_SENSE', reviewedCandidates: [{ id: 'a', version: 1 }] })).toThrow('DUPLICATE_REVIEW_REQUIRED');
    expect(validateDuplicateReview(matches, { decision: 'DISTINCT_SENSE', reviewedCandidates: matches })).toBeNull();
    expect(validateDuplicateReview(matches, { decision: 'USE_EXISTING', reviewedCandidates: matches, existingItemId: 'a' })).toBe('a');
  });

  it('invalidates reading and audio on a headword edit', () => {
    const content = { term: 'cup', meaningVi: 'cốc', exampleTarget: 'a cup', exampleVi: 'một chiếc cốc', readingText: '/kʌp/', readingKind: 'IPA' as const, partOfSpeech: 'noun', partOfSpeechGrounded: true, audioContentVersion: 1, contentVersion: 1 };
    expect(applyDraftEdit(content, { term: 'mug' })).toMatchObject({ term: 'mug', contentVersion: 2, readingText: undefined, readingKind: undefined, partOfSpeech: undefined, audioContentVersion: undefined });
  });
  it('ignores absent optional DTO fields instead of erasing generated content', () => {
    const content = { term: 'cup', meaningVi: 'cốc', exampleTarget: 'a cup', exampleVi: 'một chiếc cốc', contentVersion: 1 };
    expect(applyDraftEdit(content, { term: undefined, meaningVi: 'cái cốc', exampleTarget: undefined })).toMatchObject({ term: 'cup', meaningVi: 'cái cốc', exampleTarget: 'a cup' });
  });
  it('allows an optional reading to be cleared without leaving its kind or audio', () => {
    const content = { term: 'cup', meaningVi: 'cốc', exampleTarget: 'a cup', exampleVi: 'một chiếc cốc', readingText: '/kʌp/', readingKind: 'IPA' as const, audioContentVersion: 1, contentVersion: 1 };
    expect(applyDraftEdit(content, { readingText: '' })).toMatchObject({ readingText: undefined, readingKind: undefined, audioContentVersion: undefined });
  });
});
