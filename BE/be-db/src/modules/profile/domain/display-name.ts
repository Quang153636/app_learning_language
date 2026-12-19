export function normalizeDisplayName(input: string): string {
  const name = input.normalize('NFC').trim();
  const length = Array.from(name).length;
  if (length < 1 || length > 60 || /[\p{Cc}\p{Cf}\p{Cs}\p{Zl}\p{Zp}]/u.test(name) || !/[\p{L}\p{N}]/u.test(name))
    throw new Error('NAME_INVALID');
  return name;
}
