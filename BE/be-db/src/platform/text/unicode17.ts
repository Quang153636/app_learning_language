import { caseFolding17 } from './case-folding-17';

export function foldText17(input: string): string {
  if (process.versions.unicode !== '17.0')
    throw new Error('UNICODE_POLICY_UNAVAILABLE');
  return Array.from(
    input.normalize('NFC'),
    (character) => caseFolding17[character.codePointAt(0)!] ?? character,
  )
    .join('')
    .normalize('NFC');
}
