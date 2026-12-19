import { digestDueAt, eligiblePushAt } from './notification-digest.time';
import type { LearningDayState } from '../progress/learning-calendar.service';

const day = (start: string, end: string, zone: string, transition = false): LearningDayState => ({
  id: 'day', ordinal: 1n, startsAt: new Date(start), endsAt: new Date(end), zone, transition,
});

describe('C6.2 local learning digest time', () => {
  it('finds 19:00 in the account zone, including a 45-minute offset', () => {
    expect(digestDueAt(day('2026-12-19T00:00:00Z', '2026-12-20T00:00:00Z', 'UTC'))?.toISOString())
      .toBe('2026-12-19T19:00:00.000Z');
    expect(digestDueAt(day('2026-12-18T18:15:00Z', '2026-12-19T18:15:00Z', 'Asia/Kathmandu'))?.toISOString())
      .toBe('2026-12-19T13:15:00.000Z');
  });

  it('chooses the first 19:00 in an extended transition day and skips a missing one', () => {
    expect(digestDueAt(day('2026-12-19T00:00:00Z', '2026-12-21T00:00:00Z', 'UTC', true))?.toISOString())
      .toBe('2026-12-19T19:00:00.000Z');
    expect(digestDueAt(day('2026-12-19T20:00:00Z', '2026-12-20T18:00:00Z', 'UTC', true)))
      .toBeNull();
  });

  it('defers optional Push until 08:00 only within the same logical day', () => {
    const ordinary = day('2026-12-18T17:00:00Z', '2026-12-19T17:00:00Z', 'Asia/Ho_Chi_Minh');
    expect(eligiblePushAt(new Date('2026-12-19T12:00:00Z'), ordinary)?.toISOString()).toBe('2026-12-19T12:00:00.000Z');
    expect(eligiblePushAt(new Date('2026-12-19T15:00:00Z'), ordinary)).toBeNull();
    const extended = day('2026-12-18T17:00:00Z', '2026-12-20T17:00:00Z', 'Asia/Ho_Chi_Minh', true);
    expect(eligiblePushAt(new Date('2026-12-19T15:00:00Z'), extended)?.toISOString()).toBe('2026-12-20T01:00:00.000Z');
  });
});
