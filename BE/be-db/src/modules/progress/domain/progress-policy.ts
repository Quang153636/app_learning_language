export type VocabularyStatus =
  'NOT_STUDIED' | 'LEARNING' | 'NEEDS_REVIEW' | 'MASTERED';

export interface EffectiveAssessment {
  id: string;
  originalSequence: bigint;
  dayOrdinal: bigint;
  materialVersion: number;
  outcome: 'POSITIVE' | 'NEGATIVE';
}

export interface ItemProjection {
  status: VocabularyStatus;
  dueOrdinal: bigint | null;
  positiveDays: number;
}

export function projectItem(
  assessments: EffectiveAssessment[],
  currentMaterialVersion: number,
  currentDayOrdinal: bigint,
): ItemProjection {
  const ordered = [...assessments].sort((a, b) =>
    a.originalSequence < b.originalSequence
      ? -1
      : a.originalSequence > b.originalSequence
        ? 1
        : 0,
  );
  const seen = new Set<string>();
  const positiveDays = new Set<bigint>();
  let latest: EffectiveAssessment | null = null;
  for (const assessment of ordered) {
    if (seen.has(assessment.id))
      throw new Error('DUPLICATE_EFFECTIVE_ASSESSMENT');
    seen.add(assessment.id);
    if (assessment.materialVersion !== currentMaterialVersion) continue;
    latest = assessment;
    if (assessment.outcome === 'NEGATIVE') positiveDays.clear();
    else positiveDays.add(assessment.dayOrdinal);
  }
  if (!latest)
    return {
      status: assessments.length === 0 ? 'NOT_STUDIED' : 'NEEDS_REVIEW',
      dueOrdinal: assessments.length === 0 ? null : currentDayOrdinal,
      positiveDays: 0,
    };
  if (latest.outcome === 'NEGATIVE')
    return {
      status: 'NEEDS_REVIEW',
      dueOrdinal: latest.dayOrdinal + 1n,
      positiveDays: 0,
    };
  const mastered = positiveDays.size >= 2;
  const dueOrdinal = latest.dayOrdinal + (mastered ? 7n : 2n);
  return {
    status:
      currentDayOrdinal >= dueOrdinal
        ? 'NEEDS_REVIEW'
        : mastered
          ? 'MASTERED'
          : 'LEARNING',
    dueOrdinal,
    positiveDays: positiveDays.size,
  };
}

export function dailyCredit(
  itemIds: string[],
  goal: 5 | 10 | 20,
): { distinctCount: number; xp: number; completed: boolean } {
  const distinctCount = new Set(itemIds).size;
  return {
    distinctCount,
    xp: 5 * Math.min(20, distinctCount),
    completed: distinctCount >= goal,
  };
}

export function projectStreak(
  days: { ordinal: bigint; completed: boolean }[],
  currentOrdinal: bigint,
): { current: number; longest: number; atRisk: boolean } {
  const ordered = [...days].sort((a, b) =>
    a.ordinal < b.ordinal ? -1 : a.ordinal > b.ordinal ? 1 : 0,
  );
  let run = 0;
  let longest = 0;
  let previous: bigint | null = null;
  let latestCompleted: bigint | null = null;
  let latestCompletedRun = 0;
  for (const day of ordered) {
    if (day.ordinal > currentOrdinal) break;
    if (day.completed) {
      run = previous !== null && day.ordinal === previous + 1n ? run + 1 : 1;
      longest = Math.max(longest, run);
      latestCompleted = day.ordinal;
      latestCompletedRun = run;
    } else run = 0;
    previous = day.ordinal;
  }
  const current =
    latestCompleted === currentOrdinal ||
    latestCompleted === currentOrdinal - 1n
      ? latestCompletedRun
      : 0;
  return {
    current,
    longest,
    atRisk: latestCompleted === currentOrdinal - 1n && current > 0,
  };
}
