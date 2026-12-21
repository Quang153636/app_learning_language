# D9 local Terms and Privacy source notes

**Researched 2026-12-20 (Asia/Saigon). Status: research for a local development/test draft; policy and legal approval open.** These notes describe product decisions and current code. They do not approve policy wording, consent, registration, or publication.

**External legal-source check, 2026-12-20:** The official Vietnamese government records list [Law 91/2025/QH15 on Personal Data Protection](https://vanban.chinhphu.vn/?classid=1&docid=214590&orggroupid=1&pageid=27160) and its [Decree 356/2025/ND-CP](https://vanban.chinhphu.vn/?classid=0&docid=216387&pageid=27160) as effective 2026-01-01. This check identifies current primary sources for authorized review; it does not decide their application to this project or certify the draft as legally sufficient.

## Product requirements that the draft must represent

| Finding | Primary source |
| --- | --- |
| Before any email, Google, or Apple registration completes, show accessible current Terms of Service and Privacy Notice. Require explicit Terms acceptance and confirmation that the Privacy Notice was presented. Record each document's applicable version and action time. If a version changes during registration, present the current document and obtain its action again. | [B1.1 R1b and owner decision](PHASE_B1_DISCOVERY.md), lines 653–675. |
| Optional-purpose consent is separate; declining it cannot block registration. Privacy presentation does not supply optional-purpose or AI-processing consent. | [B1.1 owner decision](PHASE_B1_DISCOVERY.md), lines 653–675; [B6 M09](PHASE_B6_API_CONTRACTS.md), line 211. |
| The B6 contract proposes a public `GET /api/v1/policies/current` returning current Terms/Privacy/Community Rules versions and safe text or links. Unavailable text cannot be accepted. Its publication remains conditional on B8. | [B6 M07 and exposure gate](PHASE_B6_API_CONTRACTS.md), lines 209 and 231. |
| Policy text, optional-consent purposes, support/ownership channels, and publication still require authorized operating/legal review. B8's design pass does not establish production privacy readiness. | [B8-14 and B8-D03](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md), lines 42 and 123; [B1 deferred D03](PHASE_B1_OVERALL_QUALITY_GATE.md), line 62. |
| A Privacy draft should describe only implemented, verified local data handling. In particular, B8 distinguishes active-system deletion from backup expiry and processor deletion, and says full-erasure claims require evidence. | [B8-11](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md), line 39; [B8-D04](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md), line 124. |

## Current Backend behavior and version authority

| Finding | Primary source |
| --- | --- |
| Startup requires nonempty `AUTH_TERMS_VERSION` and `AUTH_PRIVACY_VERSION`, alongside a valid HMAC key. The configured values are the Backend's active equality checks; they are not published policy text. | [Identity module](../../BE/be-db/src/modules/identity-access/identity-access.module.ts), lines 15–29. |
| The tracked `.env.example` illustrates `dev-terms-v1` and `dev-privacy-v1`. Example values are not evidence of approved documents or the running process's actual configuration. | [Backend environment example](../../BE/be-db/.env.example), lines 9–11. |
| I01 requires both booleans true and both request versions equal the configured values. On success it records `TERMS/ACCEPTED` and `PRIVACY/PRESENTED` with action time on the Pending attempt. Invalid values return `VALIDATION` (400). | [Start DTO and route](../../BE/be-db/src/modules/identity-access/auth.controller.ts), lines 20–29 and 67–76; [start service](../../BE/be-db/src/modules/identity-access/auth.service.ts), lines 112–182; [error map](../../BE/be-db/src/modules/identity-access/auth-http.error.ts), lines 23–33. |
| I05 checks the booleans and versions again against current Backend settings. A mismatch returns `POLICY_CHANGED` (409). Completion writes fresh action records and creates the Account in one transaction after email verification. | [Completion DTO and route](../../BE/be-db/src/modules/identity-access/auth.controller.ts), lines 35–42 and 99–112; [completion service](../../BE/be-db/src/modules/identity-access/auth.service.ts), lines 412–493; [error map](../../BE/be-db/src/modules/identity-access/auth-http.error.ts), line 23. |
| The current controller has registration routes, but no implemented `/policies/current` route was found in `BE/be-db/src` as of this review. The operator therefore needs Backend-owned confirmation of the running version values and accessible, approved text before action. The B6 proposed route must not be represented as available. | [Auth controller](../../BE/be-db/src/modules/identity-access/auth.controller.ts); [B6 M07](PHASE_B6_API_CONTRACTS.md), line 209; [D9 preparation gate](PHASE_D9_DISPOSABLE_ACCOUNT_PREPARATION.md), line 7. |

## Draft and approval boundary

A local draft can now be prepared for review with separate Terms acceptance and Privacy presentation actions, explicit document identifiers and exact version fields, a clear local-only scope, and only verified data-use statements. The owner must approve the actual accessible text and exact version identifiers, with authorized policy/legal review still open. The test operator then personally reads and acts on those displayed versions. Neither the sample environment values nor this research note authorizes recording consent, creating the disposable Account, calling Cloud services, or deleting data. [D9 preparation](PHASE_D9_DISPOSABLE_ACCOUNT_PREPARATION.md), lines 3–12; [B8-D03](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md), line 123.
