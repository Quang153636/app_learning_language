import { ordinaryDayAt, transitionDayFrom } from './day-boundaries';

describe('approved logical learning-day boundaries', () => {
  it('places the exact midnight in the new ordinary day and respects a 23-hour DST day', () => {
    const midnight = ordinaryDayAt(
      new Date('2026-03-08T05:00:00Z'),
      'America/New_York',
    );
    expect(midnight.startsAt.toISOString()).toBe('2026-03-08T05:00:00.000Z');
    expect(midnight.endsAt.toISOString()).toBe('2026-03-09T04:00:00.000Z');
    expect(midnight.calendarLabel).toBe('2026-03-08');
  });

  it('keeps one transition day for east and west moves with at least 24 real hours', () => {
    const start = new Date('2026-12-14T17:00:00Z');
    expect(transitionDayFrom(start, 'Asia/Tokyo').endsAt.toISOString()).toBe(
      '2026-12-16T15:00:00.000Z',
    );
    expect(transitionDayFrom(start, 'Asia/Dubai').endsAt.toISOString()).toBe(
      '2026-12-15T20:00:00.000Z',
    );
  });

  it('allows an ordinary 25-hour DST day without a forced 24-hour transition policy', () => {
    const day = ordinaryDayAt(
      new Date('2026-11-01T04:00:00Z'),
      'America/New_York',
    );
    expect(day.startsAt.toISOString()).toBe('2026-11-01T04:00:00.000Z');
    expect(day.endsAt.toISOString()).toBe('2026-11-02T05:00:00.000Z');
  });
});
