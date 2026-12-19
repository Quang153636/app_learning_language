# C5.1 — Profile & Settings Foundation

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified for M01/M03/M06; M01 remains Conditional. C4.4 V06/V07/V09/V10 is Owner Accepted — Scoped Local Verified. V08/L07 remain Blocked and their readiness review moves to C6 Data Lifecycle under B5/B8/D04. C4.1 Manual Verification remains Pending; real AI and production TTS remain Deferred. No Flutter source, Cloud AI/TTS/storage or paid moderation service was used.

## C5 operation slices and dependency order

| Proposed slice | B6 operations and owner | Dependency gate |
| --- | --- | --- |
| C5.1 Profile & Settings foundation | Profile M01 private projection, M03 pending name revision, M06 account-scoped declaration; existing Identity/Environment/Progress/Library interfaces serve security, Goal, zone and learning summaries. | Real opaque session and Account ID already exist. No public Community right is created. |
| C5.2 Safety and authorization | Profile M07/M08/M09/M10, Community U13a/b/U14 block relation, Moderation U15–U19 and exact name/avatar decision seam. | B8 policy text/purposes, 18+ review evidence, staff authority/audit and screening operations must be approved. U19 remains Identity governance. |
| C5.3 Community content | Community U03–U05/U07–U09 plus Profile M04/M05 avatar lifecycle and M02 public profile when authorized. | C5.2 screening, accepted projection, media validation/retention, origin Environment deletion and late-result behavior. |
| C5.4 Feed and interactions | Community U01/U02/U06/U10–U12 and block-aware U14 reconciliation. | C5.3 accepted content and C5.2 age/rules/block/moderation gates; rolling Popular and visibility proof. |

This is a dependency proposal for Owner review, not authorization to start C5.2. B6's 107-operation business inventory is unchanged. Feed/Interactions can be implemented in smaller vertical slices once their safety dependencies exist.

## Implemented local behavior

| Operation | Result and boundary |
| --- | --- |
| M01 `GET /api/v1/me/profile` | Private, opaque-session guarded read of accepted display name, verified contact email, age state, pending name revision and Profile version. It composes saved-word counts from Library and cumulative XP by live Environment from Progress; account totals exclude deleted/inaccessible Environments and do not invent an account Streak. Reading a legacy Account without a Profile row has no DB side effect. Current avatar is `null`; policy/current email-change fields remain outside this scoped response until their owners and content exist. |
| M03 `POST /api/v1/me/profile/name-revisions` | Strong `If-Match: "profile-N"`, 1–60 Unicode code points after NFC/outer trim, meaningful visible text and invalid-control rejection. One account/version transaction writes an immutable PENDING revision and increments Profile version; a PostgreSQL partial unique index allows at most one pending revision/account. `202` points back to M01. A pending or rejected name is never copied into accepted display name or public attribution. Staff decision/publication is not implemented. |
| M06 `POST /api/v1/me/age-declarations` | Explicit `UNDER_18` or `DECLARED_ADULT` with strong Profile version. Unknown starts ineligible; a self-declared under-18 Account cannot raise itself to adult and receives `AGE_REVIEW_REQUIRED`. A downward correction is allowed. The response and private read keep age private and report `communityEligible=false` for both declarations because current Rules/Community gates are not implemented. No birthdate or provider inference is stored. |
| Internal accepted attribution | Profile exposes only Account ID, accepted display name and approved-avatar placeholder `null` to future Community composition. There is no M02 public route, so registration names and pending revisions cannot be exposed through Community in C5.1. |

The C5.1 migration adds Profile and ProfileNameRevision with account FKs, status/age checks, revision number uniqueness and one-pending partial uniqueness. Registration creates the initial Profile in the same Account transaction through a Profile-owned enrollment interface; existing local Accounts with usable names are backfilled. This does not modify Account, Environment or Progress facts. Profile versions are independent from Account and Environment versions. Sound effects and OS permission remain device-local; Goal/zone and session/security actions remain in their existing owner modules. No generic Settings writer was added.

## RED–GREEN and regression evidence

| Seam | RED | GREEN |
| --- | --- | --- |
| Name policy unit | Missing `display-name` module. | NFC/trim and invalid invisible/overlong values pass. |
| Profile PostgreSQL | Missing Profile service. | Private read without writes, accepted-versus-pending name, one pending revision, stale version, concurrent submission, under-18 anti-elevation and original session recheck pass. |
| Registration/HTTP | Profile row absent after registration, then M01 returned 404; M06 initially returned Nest's default 201 instead of B6's 200. | Registration/Profile atomic enrollment, M01/M03/M06 status/ETag, private totals, missing/stale precondition, invalid name, age review and absence of M02 public route pass. |
| Regression test isolation | New Profile FK exposed an Auth integration fixture cleanup failure; a pre-existing global zero-session assertion then failed because an earlier aborted cleanup left unrelated test rows. | Fixture cleanup now removes its own Profile rows, and OTP verification asserts no *new* session instead of assuming an empty shared test database. No development database or volume was deleted. |

**Final automated checks:** Prisma validate PASS; 17 migrations current on local dev/test PostgreSQL, schema diff no difference; build PASS; lint PASS; unit **60/60 PASS**; PostgreSQL integration **72/72 PASS**; HTTP E2E **21/21 PASS**. These are local fixture and database checks. No Cloud API was called. Gemini pilot remained `off`/`false`; CameraModule still uses the fixture detector. Git index was not changed. Manual/device verification remains Pending.

The final integration and HTTP E2E suites were initially invoked concurrently against the shared test database. One Camera integration assertion observed `PROCESSING` instead of the expected `OUTCOME_UNKNOWN` (71/72 on that overlapping run). HTTP E2E passed 21/21; a subsequent isolated integration run passed 72/72. Shared database contention is a plausible cause of the transient result, not a confirmed application defect. The isolated result is the verification verdict; database-backed suites should run sequentially.

## Conditional, Deferred and Blocked

- **Conditional:** M01 still lacks policy/current email-change and approved-avatar fields because their source operations are not ready. Its implemented fields and aggregate are locally verified; the full B6 M01 response is not declared complete. Name content screening, approved decision and historical attribution cache invalidation need Moderation/B8 proof before any public projection.
- **Blocked for public exposure:** M02 public profile and Community U01–U18 until 18+ Rules acceptance, block/moderation visibility, staff operations and B8 safety process exist. An adult declaration alone cannot unlock Community. M04/M05 avatar media require safe bytes/type/metadata checks, screening, private storage/cache and D04 retention. M07/M08 need approved published policy text/version; M09 needs approved optional-consent purposes; M10 needs authorized evidence/review/audit. No placeholder policy acceptance or avatar publication route was added.
- **Deferred/Pending:** Real AI, production TTS, external storage/moderation, Flutter integration, accessibility/device and Manual Verification. V08/L07 remain Blocked under C6 Data Lifecycle; C5.1 does not alter their B5/B8/D04 conditions.
