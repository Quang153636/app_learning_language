import {
  dailyCredit,
  projectItem,
  projectStreak,
  type EffectiveAssessment,
} from './progress-policy';

const result = (
  id: string,
  sequence: number,
  day: number,
  outcome: 'POSITIVE' | 'NEGATIVE',
  materialVersion = 1,
): EffectiveAssessment => ({
  id,
  originalSequence: BigInt(sequence),
  dayOrdinal: BigInt(day),
  outcome,
  materialVersion,
});

describe('B1.7 effective practice policy', () => {
  it('credits each distinct item once per logical day, including wrong practice, and caps XP at 100', () => {
    expect(dailyCredit(['a', 'a', 'b'], 5)).toEqual({
      distinctCount: 2,
      xp: 10,
      completed: false,
    });
    expect(
      dailyCredit(
        Array.from({ length: 21 }, (_, i) => `item-${i}`),
        20,
      ),
    ).toEqual({ distinctCount: 21, xp: 100, completed: true });
  });

  it('requires two positive learning days, makes due states visible and resets evidence after a negative', () => {
    expect(projectItem([], 1, 1n)).toEqual({
      status: 'NOT_STUDIED',
      dueOrdinal: null,
      positiveDays: 0,
    });
    expect(projectItem([result('a', 1, 1, 'POSITIVE')], 1, 1n)).toEqual({
      status: 'LEARNING',
      dueOrdinal: 3n,
      positiveDays: 1,
    });
    expect(projectItem([result('a', 1, 1, 'POSITIVE')], 1, 3n).status).toBe(
      'NEEDS_REVIEW',
    );
    expect(
      projectItem(
        [result('a', 1, 1, 'POSITIVE'), result('b', 2, 3, 'POSITIVE')],
        1,
        3n,
      ),
    ).toEqual({ status: 'MASTERED', dueOrdinal: 10n, positiveDays: 2 });
    expect(
      projectItem(
        [result('a', 1, 1, 'POSITIVE'), result('b', 2, 3, 'NEGATIVE')],
        1,
        3n,
      ),
    ).toEqual({ status: 'NEEDS_REVIEW', dueOrdinal: 4n, positiveDays: 0 });
  });

  it('replays an older replacement in original order and ignores old material evidence', () => {
    const later = result('later', 2, 2, 'POSITIVE');
    const oldPositive = result('original', 1, 1, 'POSITIVE');
    expect(projectItem([later, oldPositive], 1, 2n).status).toBe('MASTERED');
    const replacement = { ...oldPositive, outcome: 'NEGATIVE' as const };
    expect(projectItem([later, replacement], 1, 2n)).toEqual({
      status: 'LEARNING',
      dueOrdinal: 4n,
      positiveDays: 1,
    });
    expect(projectItem([later, oldPositive], 2, 2n)).toEqual({
      status: 'NEEDS_REVIEW',
      dueOrdinal: 2n,
      positiveDays: 0,
    });
  });

  it('counts completed consecutive logical days per environment and marks an incomplete current day at risk', () => {
    expect(
      projectStreak(
        [
          { ordinal: 1n, completed: true },
          { ordinal: 2n, completed: true },
          { ordinal: 3n, completed: false },
        ],
        3n,
      ),
    ).toEqual({ current: 2, longest: 2, atRisk: true });
    expect(
      projectStreak(
        [
          { ordinal: 1n, completed: true },
          { ordinal: 2n, completed: true },
          { ordinal: 3n, completed: false },
          { ordinal: 4n, completed: true },
        ],
        4n,
      ),
    ).toEqual({ current: 1, longest: 2, atRisk: false });
  });
});
