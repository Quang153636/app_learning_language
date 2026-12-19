import type { VocabularyContent } from './vocabulary-content';

export type DraftEdit = Partial<Pick<VocabularyContent, 'term' | 'meaningVi' | 'exampleTarget' | 'exampleVi' | 'readingText' | 'readingKind' | 'partOfSpeech'>>;
export type DuplicateReview = {
  decision: 'CREATE_NEW' | 'DISTINCT_SENSE' | 'USE_EXISTING';
  reviewedCandidates: { id: string; version: number }[];
  existingItemId?: string;
};

export function applyDraftEdit(current: VocabularyContent, edit: DraftEdit): VocabularyContent {
  const present = Object.fromEntries(Object.entries(edit).filter(([, value]) => value !== undefined)) as DraftEdit;
  const headwordChanged = present.term !== undefined && present.term !== current.term;
  const readingCleared = present.readingText !== undefined && !present.readingText.trim();
  return {
    ...current, ...present,
    ...(headwordChanged ? { readingText: readingCleared ? undefined : present.readingText, readingKind: readingCleared ? undefined : present.readingKind, partOfSpeech: undefined, audioContentVersion: undefined }
      : readingCleared ? { readingText: undefined, readingKind: undefined, audioContentVersion: undefined }
      : { audioContentVersion: undefined }),
    contentVersion: current.contentVersion + 1,
    partOfSpeechGrounded: headwordChanged || present.partOfSpeech !== undefined ? false : current.partOfSpeechGrounded,
  };
}

export function validateDuplicateReview(
  actual: ReadonlyArray<{ id: string; version: number }>,
  review: DuplicateReview,
): string | null {
  const expected = [...actual].sort((a, b) => a.id.localeCompare(b.id));
  const supplied = [...review.reviewedCandidates].sort((a, b) => a.id.localeCompare(b.id));
  if (JSON.stringify(expected) !== JSON.stringify(supplied)) throw new Error('DUPLICATE_REVIEW_REQUIRED');
  if (!expected.length) {
    if (review.decision !== 'CREATE_NEW' || review.existingItemId) throw new Error('DUPLICATE_REVIEW_REQUIRED');
    return null;
  }
  if (review.decision === 'DISTINCT_SENSE' && !review.existingItemId) return null;
  if (review.decision === 'USE_EXISTING' && expected.some((item) => item.id === review.existingItemId)) return review.existingItemId!;
  throw new Error('DUPLICATE_REVIEW_REQUIRED');
}
