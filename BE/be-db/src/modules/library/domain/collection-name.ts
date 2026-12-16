import { foldText17 } from '../../../platform/text/unicode17';

export interface CollectionName {
  display: string;
  key: string;
}

export function collectionName(input: string): CollectionName {
  if (process.versions.unicode !== '17.0' || typeof input !== 'string') {
    throw new Error('COLLECTION_NAME_POLICY_UNAVAILABLE');
  }
  if (/[\p{Cc}\p{Cf}]/u.test(input)) throw new Error('COLLECTION_NAME_INVALID');
  const display = input.replace(/^\p{White_Space}+|\p{White_Space}+$/gu, '');
  if (Array.from(display).length < 1 || Array.from(display).length > 60) {
    throw new Error('COLLECTION_NAME_INVALID');
  }
  if (
    !/[^\p{White_Space}\p{Default_Ignorable_Code_Point}\p{M}]/u.test(display)
  ) {
    throw new Error('COLLECTION_NAME_INVALID');
  }
  return { display, key: foldText17(display) };
}
