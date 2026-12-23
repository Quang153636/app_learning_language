const fs = require('node:fs');
const path = require('node:path');
const crypto = require('node:crypto');

const root = path.resolve(__dirname, '..');
const source = path.join(root, 'docs/PHASE_D10_LOCAL_POLICY_PROPOSAL.md');
const target = path.join(root, 'lib/features/auth/presentation/local_registration_policy.dart');
const markdown = fs.readFileSync(source, 'utf8');
const approvedSha256 = '3E2D52848F09170BFF1D5CC7AF85BE235C71664E46F322FFFF1B7F3F71AA5029';
const actualSha256 = crypto.createHash('sha256').update(markdown).digest('hex').toUpperCase();
if (actualSha256 !== approvedSha256) throw new Error('D10_POLICY_REVIEW_REQUIRED');

function extract(start, end) {
  const first = markdown.indexOf(start);
  const last = markdown.indexOf(end, first + start.length);
  if (first < 0 || last < 0) throw new Error('D10_POLICY_SECTION_MISSING');
  const lines = markdown.slice(first + start.length, last).trim().split(/\r?\n/);
  const text = lines.map((line) => {
    if (line === '>') return '';
    if (!line.startsWith('> ')) throw new Error('D10_POLICY_SECTION_UNEXPECTED');
    return line.slice(2).replaceAll('**', '').replaceAll('`', '');
  }).join('\n').trim();
  if (text.includes("'''")) throw new Error('D10_POLICY_QUOTE_UNSAFE');
  return text;
}

const terms = extract('## Proposed local Terms — `local-test-terms-2026-12-21-v2`',
  '## Proposed local Privacy Notice — `local-test-privacy-2026-12-21-v2`');
const privacy = extract('## Proposed local Privacy Notice — `local-test-privacy-2026-12-21-v2`',
  '## Implementation gate after Owner approval');
const output = `// Generated from the Owner-approved local-only policy; do not edit by hand.\n` +
  `// Source SHA-256: ${approvedSha256}\n` +
  `const String localTermsVersion = 'local-test-terms-2026-12-21-v2';\n` +
  `const String localPrivacyVersion = 'local-test-privacy-2026-12-21-v2';\n` +
  `const String localTermsText = r'''${terms}''';\n` +
  `const String localPrivacyText = r'''${privacy}''';\n`;
if (process.argv.includes('--check')) {
  const current = fs.existsSync(target) ? fs.readFileSync(target, 'utf8') : '';
  // dart format places long raw-string initializers on the following line.
  const normalized = current.replace(/ =\r?\n    r'''/g, " = r'''");
  if (normalized !== output) {
    throw new Error('D10_POLICY_GENERATED_FILE_STALE');
  }
  console.log('D10 policy source and generated display text match Owner-approved SHA-256.');
} else {
  fs.writeFileSync(target, output, 'utf8');
  console.log('D10 local policy display text generated from Owner-approved source.');
}
