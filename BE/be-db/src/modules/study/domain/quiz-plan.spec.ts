import { planQuiz } from './quiz-plan';
import type { StudyCandidate } from './flashcard-plan';

const item = (id: string, term: string, meaningVi: string): StudyCandidate => ({
  id,
  environmentId: 'env-1',
  term,
  meaningVi,
  readingText: null,
  exampleTarget: null,
  exampleVi: null,
  materialVersion: 1,
  savedAt: new Date('2026-12-01T00:00:00Z'),
  lastReviewedAt: null,
});

describe('B1.6 frozen multiple choice plan', () => {
  it('uses two directions, two to four distinct options and rotates the correct position', () => {
    const pool = [
      item('a', 'apple', 'táo'),
      item('b', 'book', 'sách'),
      item('c', 'chair', 'ghế'),
      item('d', 'door', 'cửa'),
    ];
    const questions = planQuiz('env-1', pool, pool);
    expect(questions).toHaveLength(4);
    expect(new Set(questions.map((q) => q.direction))).toEqual(
      new Set(['TERM_TO_MEANING', 'MEANING_TO_TERM']),
    );
    expect(
      questions.every(
        (q) =>
          q.options.length === 4 &&
          q.options.filter((o) => o.correct).length === 1,
      ),
    ).toBe(true);
    expect(
      new Set(questions.map((q) => q.options.findIndex((o) => o.correct))).size,
    ).toBeGreaterThan(1);
  });

  it('omits ambiguous or incomplete questions and never borrows across environments', () => {
    const source = [item('a', 'apple', 'táo')];
    expect(
      planQuiz('env-1', source, [source[0], item('b', 'apples', 'táo')]),
    ).toEqual([]);
    expect(
      planQuiz('env-1', source, [
        source[0],
        { ...item('b', 'book', 'sách'), environmentId: 'env-2' },
      ]),
    ).toEqual([]);
    expect(
      planQuiz(
        'env-1',
        [{ ...source[0], meaningVi: null }],
        [source[0], item('b', 'book', 'sách')],
      ),
    ).toEqual([]);
  });
});
