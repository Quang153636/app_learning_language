export interface DayBoundary {
  startsAt: Date;
  endsAt: Date;
  calendarLabel: string;
  zone: string;
  transition: boolean;
}

export function ordinaryDayAt(instant: Date, zone: string): DayBoundary {
  const label = labelAt(instant, zone);
  const startsAt = firstAtOrAfter(
    instant.getTime() - 72 * HOUR,
    instant.getTime(),
    (ms) => labelAt(new Date(ms), zone) >= label,
  );
  const endsAt = nextLocalMidnight(startsAt, zone);
  return { startsAt, endsAt, calendarLabel: label, zone, transition: false };
}

export function transitionDayFrom(
  startsAt: Date,
  newZone: string,
): DayBoundary {
  const calendarLabel = labelAt(startsAt, newZone);
  let endsAt = nextLocalMidnight(startsAt, newZone);
  while (endsAt.getTime() - startsAt.getTime() < 24 * HOUR) {
    endsAt = nextLocalMidnight(endsAt, newZone);
  }
  return { startsAt, endsAt, calendarLabel, zone: newZone, transition: true };
}

const HOUR = 60 * 60 * 1000;
const formatters = new Map<string, Intl.DateTimeFormat>();

export function assertValidZone(zone: string): void {
  if (typeof zone !== 'string' || zone.trim() !== zone || zone.length === 0) {
    throw new Error('ZONE_INVALID');
  }
  try {
    labelAt(new Date(), zone);
  } catch {
    throw new Error('ZONE_INVALID');
  }
}

function labelAt(instant: Date, zone: string): string {
  let formatter = formatters.get(zone);
  if (!formatter) {
    formatter = new Intl.DateTimeFormat('en-US', {
      timeZone: zone,
      calendar: 'gregory',
      numberingSystem: 'latn',
      year: 'numeric',
      month: '2-digit',
      day: '2-digit',
    });
    formatters.set(zone, formatter);
  }
  const parts = formatter.formatToParts(instant);
  const get = (type: string) => parts.find((part) => part.type === type)?.value;
  return `${get('year')}-${get('month')}-${get('day')}`;
}

function firstAtOrAfter(
  low: number,
  high: number,
  predicate: (ms: number) => boolean,
): Date {
  while (low < high) {
    const middle = low + Math.floor((high - low) / 2);
    if (predicate(middle)) high = middle;
    else low = middle + 1;
  }
  return new Date(low);
}

function nextLocalMidnight(instant: Date, zone: string): Date {
  const label = labelAt(instant, zone);
  const low = instant.getTime();
  const high = low + 72 * HOUR;
  if (labelAt(new Date(high), zone) <= label)
    throw new Error('ZONE_DAY_UNAVAILABLE');
  return firstAtOrAfter(low, high, (ms) => labelAt(new Date(ms), zone) > label);
}
