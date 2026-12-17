import { foldText17 } from '../../../platform/text/unicode17';
import type { StudyCandidate } from './flashcard-plan';

export interface FrozenQuizOption {
  sourceItemId: string;
  sourceMaterialVersion: number;
  text: string;
  correct: boolean;
  position: number;
}

export interface FrozenQuizQuestion {
  itemId: string;
  materialVersion: number;
  direction: 'TERM_TO_MEANING' | 'MEANING_TO_TERM';
  front: string;
  back: string;
  options: FrozenQuizOption[];
}

function key(value: string): string {
  return foldText17(value.trim());
}

// A conservative text gate. It never asserts semantic equivalence; product quality
// review must still reject near synonyms and polysemy before production use.
function separate(a: StudyCandidate, b: StudyCandidate): boolean {
  const at = key(a.term!);
  const bt = key(b.term!);
  const am = key(a.meaningVi!);
  const bm = key(b.meaningVi!);
  return (
    at !== bt &&
    am !== bm &&
    !at.includes(bt) &&
    !bt.includes(at) &&
    !am.includes(bm) &&
    !bm.includes(am)
  );
}

export function planQuiz(
  environmentId: string,
  source: StudyCandidate[],
  allSaved: StudyCandidate[],
): FrozenQuizQuestion[] {
  const valid = (row: StudyCandidate) =>
    row.environmentId === environmentId &&
    !!row.term?.trim() &&
    !!row.meaningVi?.trim();
  const pool = allSaved.filter(valid).sort((a, b) => a.id.localeCompare(b.id));
  const ranked = source.filter(valid).sort((a, b) => {
    if (a.lastReviewedAt === null && b.lastReviewedAt !== null) return -1;
    if (b.lastReviewedAt === null && a.lastReviewedAt !== null) return 1;
    return (
      (a.lastReviewedAt?.getTime() ?? 0) - (b.lastReviewedAt?.getTime() ?? 0) ||
      a.id.localeCompare(b.id)
    );
  });
  const seen = new Set<string>();
  const questions: FrozenQuizQuestion[] = [];
  for (const target of ranked) {
    if (questions.length === 20) break;
    if (seen.has(target.id)) continue;
    seen.add(target.id);
    const candidates: StudyCandidate[] = [];
    for (const other of pool) {
      if (
        other.id === target.id ||
        !separate(target, other) ||
        candidates.some((chosen) => !separate(chosen, other))
      )
        continue;
      candidates.push(other);
      if (candidates.length === 3) break;
    }
    if (candidates.length === 0) continue;
    const direction =
      questions.length % 2 === 0 ? 'TERM_TO_MEANING' : 'MEANING_TO_TERM';
    const choices = [target, ...candidates];
    const correctPosition = questions.length % choices.length;
    const ordered = [
      ...choices.slice(1, correctPosition + 1),
      target,
      ...choices.slice(correctPosition + 1),
    ];
    questions.push({
      itemId: target.id,
      materialVersion: target.materialVersion,
      direction,
      front: direction === 'TERM_TO_MEANING' ? target.term! : target.meaningVi!,
      back: direction === 'TERM_TO_MEANING' ? target.meaningVi! : target.term!,
      options: ordered.map((choice, position) => ({
        sourceItemId: choice.id,
        sourceMaterialVersion: choice.materialVersion,
        text:
          direction === 'TERM_TO_MEANING' ? choice.meaningVi! : choice.term!,
        correct: choice.id === target.id,
        position,
      })),
    });
  }
  return questions;
}
