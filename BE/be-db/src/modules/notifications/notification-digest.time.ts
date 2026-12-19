import type { LearningDayState } from '../progress/learning-calendar.service';

/** First 19:00 wall-clock instant inside the exact logical day. A missing 19:00 is skipped. */
export function digestDueAt(day: LearningDayState): Date | null {
  const formatter = new Intl.DateTimeFormat('en-GB', { timeZone: day.zone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });
  const quarter = 15 * 60_000;
  for (let ms = Math.ceil(day.startsAt.getTime() / quarter) * quarter; ms < day.endsAt.getTime(); ms += quarter) {
    const parts = formatter.formatToParts(new Date(ms));
    if (parts.find((part) => part.type === 'hour')?.value === '19' && parts.find((part) => part.type === 'minute')?.value === '00')
      return new Date(ms);
  }
  return null;
}

/** Optional Push is never prepared inside quiet hours or beyond the same logical day. */
export function eligiblePushAt(now: Date, day: LearningDayState): Date | null {
  if (now < day.startsAt || now >= day.endsAt) return null;
  const formatter = new Intl.DateTimeFormat('en-GB', { timeZone: day.zone, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' });
  const hour = Number(formatter.formatToParts(now).find((part) => part.type === 'hour')?.value);
  if (hour >= 8 && hour < 21) return now;
  const quarter = 15 * 60_000;
  for (let ms = Math.ceil(now.getTime() / quarter) * quarter; ms < day.endsAt.getTime(); ms += quarter) {
    const parts = formatter.formatToParts(new Date(ms));
    if (parts.find((part) => part.type === 'hour')?.value === '08' && parts.find((part) => part.type === 'minute')?.value === '00')
      return new Date(ms);
  }
  return null;
}
