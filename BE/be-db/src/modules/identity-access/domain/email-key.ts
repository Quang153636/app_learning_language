import { toASCII } from 'tr46';
import { foldText17 } from '../../../platform/text/unicode17';

export function emailKey(input: string): { email: string; key: string } {
  const email = input.replace(/^\p{White_Space}+|\p{White_Space}+$/gu, '');
  const parts = email.split('@');
  if (
    parts.length !== 2 ||
    !parts[0] ||
    !parts[1] ||
    /[\p{White_Space}\p{Cc}]/u.test(email) ||
    Buffer.byteLength(email, 'utf8') > 254
  )
    throw new Error('EMAIL_INVALID');
  const [local, rawDomain] = parts;
  const domain = toASCII(rawDomain, {
    checkBidi: true,
    checkHyphens: true,
    checkJoiners: true,
    transitionalProcessing: false,
    useSTD3ASCIIRules: true,
    verifyDNSLength: true,
  });
  if (!domain || domain.length < 3 || !domain.includes('.')) {
    throw new Error('EMAIL_INVALID');
  }
  return {
    email,
    key: `${foldText17(local.normalize('NFC'))}@${domain.toLowerCase()}`,
  };
}
