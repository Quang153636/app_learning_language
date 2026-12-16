export interface StudyCandidate {
  id: string;
  environmentId: string;
  term: string | null;
  meaningVi: string | null;
  readingText: string | null;
  exampleTarget: string | null;
  exampleVi: string | null;
  materialVersion: number;
  savedAt: Date;
  lastReviewedAt: Date | null;
}

export interface FrozenFlashcard {
  itemId: string;
  materialVersion: number;
  front: string;
  back: string;
  readingText: string | null;
  exampleTarget: string | null;
  exampleVi: string | null;
}

// Internal snapshot only. A future session projection must withhold `back` until
// the Backend accepts reveal for the exact question and original auth session.
export function planFlashcards(
  environmentId: string,
  candidates: StudyCandidate[],
): FrozenFlashcard[] {
  const seen = new Set<string>();
  return candidates
    .filter((item) => {
      if (
        item.environmentId !== environmentId ||
        !item.term?.trim() ||
        !item.meaningVi?.trim()
      )
        return false;
      if (seen.has(item.id)) return false;
      seen.add(item.id);
      return true;
    })
    .sort((a, b) => {
      if (a.lastReviewedAt === null && b.lastReviewedAt !== null) return -1;
      if (b.lastReviewedAt === null && a.lastReviewedAt !== null) return 1;
      const reviewed =
        (a.lastReviewedAt?.getTime() ?? 0) - (b.lastReviewedAt?.getTime() ?? 0);
      return reviewed || a.id.localeCompare(b.id);
    })
    .slice(0, 20)
    .map((item) => ({
      itemId: item.id,
      materialVersion: item.materialVersion,
      front: item.term!,
      back: item.meaningVi!,
      readingText: item.readingText,
      exampleTarget: item.exampleTarget,
      exampleVi: item.exampleVi,
    }));
}
