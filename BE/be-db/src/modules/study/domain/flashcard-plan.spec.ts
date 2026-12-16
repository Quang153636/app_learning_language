import { planFlashcards, type StudyCandidate } from './flashcard-plan';

const candidate = (id: string, reviewed: string | null): StudyCandidate => ({
  id,
  environmentId: 'env-1',
  term: `term-${id}`,
  meaningVi: `nghĩa-${id}`,
  readingText: null,
  exampleTarget: null,
  exampleVi: null,
  materialVersion: 1,
  savedAt: new Date('2026-12-01T00:00:00Z'),
  lastReviewedAt: reviewed ? new Date(reviewed) : null,
});

describe('B1.6 saved-item Flashcard plan', () => {
  it('plans at most 20 eligible unique cards, never reviewed then least recently reviewed with stable ties', () => {
    const source = [
      candidate('c', '2026-12-13T00:00:00Z'),
      candidate('b', null),
      candidate('a', null),
      candidate('d', '2026-12-11T00:00:00Z'),
      ...Array.from({ length: 22 }, (_, i) =>
        candidate(`x${i}`, '2026-12-14T00:00:00Z'),
      ),
    ];
    const plan = planFlashcards('env-1', source);
    expect(plan).toHaveLength(20);
    expect(plan.slice(0, 4).map((item) => item.itemId)).toEqual([
      'a',
      'b',
      'd',
      'c',
    ]);
    expect(plan[0]).toEqual(
      expect.objectContaining({ front: 'term-a', back: 'nghĩa-a' }),
    );
  });

  it('excludes incomplete and cross-environment content without inventing text', () => {
    const wrong = { ...candidate('other', null), environmentId: 'env-2' };
    const missing = { ...candidate('missing', null), meaningVi: null };
    expect(
      planFlashcards('env-1', [wrong, missing, candidate('ok', null)]),
    ).toEqual([expect.objectContaining({ itemId: 'ok', readingText: null })]);
  });
});
