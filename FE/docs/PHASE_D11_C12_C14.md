# D11 • Account policy evidence, isolated onboarding and Community safety

For the later Post/Comment and Interaction HTTP test-harness increment, see [D11 HTTP completion](PHASE_D11_HTTP_COMPLETION.md). Earlier counts below remain historical checkpoints.

Owner approved C12, C13 and C14 on 2026-12-22. This record supersedes the open decisions in the [previous checkpoint](PHASE_D11_BACKEND_IMPLEMENTATION.md). Keep D10 v2 and its Accounts on the existing development instance. Use only synthetic data in D11.

## Owner runbook

Open Windows PowerShell in `BE/be-db`. While the D11 process is running, leave it in place. Check `Invoke-RestMethod http://127.0.0.1:3011/api/v1/health/ready`. If it is offline, start Docker Desktop, then run these commands once in this directory.

```powershell
npm run db:generate
npm run build
node scripts/d11-sandbox.cjs setup
node scripts/d11-sandbox.cjs serve
```

The `serve` command occupies its terminal. Keep that terminal open and run the Owner CLI in a second PowerShell window. On 2026-12-23 the Owner CLI stopped at M07 before displaying Terms because the D11 containers and server were stopped. The previous runner reported only `M07`; the runner now reports `M07 HTTP_UNAVAILABLE` for a connection failure and `M07 POLICY_MISMATCH` for a document mismatch. A local RED–GREEN test reproduced the missing connection diagnosis and then passed. Read-only verification found zero D11 Accounts and attempts. Restarting `setup` reused the existing isolated volume, applied no migration and reported no schema difference. `serve` then returned 200 for readiness and M07 with the exact approved v3 policies. Do not use `continue` before an I05 success.

The setup uses locally cached images with pull disabled. PostgreSQL runs on loopback 55434 with database `lingolens_d11_test`, its own volume and credentials. Mailpit uses SMTP 1026 and [inbox 8026](http://127.0.0.1:8026). Keep the Git-ignored `.temp/d11` keys private and in place across restarts. D10 stays on 3000/55432, regression on 55433. Do not point the existing Flutter v2 registration flow at 3011.

In another PowerShell in the same folder, run **one command at a time**. Check the result before moving to the next Account.

```powershell
node scripts/d11-owner.cjs A
node scripts/d11-owner.cjs B
node scripts/d11-owner.cjs C
```

These select `d11-a@example.test`, `d11-b@example.test`, `d11-c@example.test`. The CLI requires an interactive terminal. It checks the exact three approved texts returned by M07 against the pinned local Markdown extracts. Do not pipe answers or send secrets to chat.

| Step | Owner action | Expected outcome |
| --- | --- | --- |
| TERMS_CONFIRM | Read the [Terms](PHASE_D11_LOCAL_TERMS_PRIVACY_PROPOSAL.md). Only if you agree, type exactly `ACCEPT` and press Enter. | Privacy is shown. `ACCEPT TERMS` or a blank line cancels locally, before I01. |
| PRIVACY_CONFIRM | Read Privacy and type `READ` to acknowledge. | A separate HIBP notice appears. |
| HIBP_CONFIRM | Type `REGISTER` only if you wish to proceed with the existing free HIBP password check. Then enter a fresh, unique synthetic password of 15–256 characters. Input is hidden. | I01 uses the existing guarded password screen. If unavailable, stop. No paid fallback. I03 requests a code. |
| OTP_INPUT | Open the dedicated Mailpit inbox. Use only the latest code for the intended Account in this terminal. | I04 verifies it. No automatic code extraction. |
| I05_CONFIRM | Type `COMPLETE` if you confirm the same policy actions. | I05 completes atomically. I10/I11 verify the Account. |
| AGE_INPUT | Make the correct declaration yourself. The explicit options are `DECLARED_ADULT` and `UNDER_18`. | M06 uses M01's profile version. An underage declaration stops the flow. Age alone grants no Community access. |
| RULES_CONFIRM | Read the [Rules](PHASE_D11_LOCAL_COMMUNITY_RULES_DRAFT.md). Type `RULES` only if you accept them. | M08 checks exact registration evidence and records the separate action. The CLI attempts I12 logout. No posting or staff rights. |

If interrupted after a confirmed I05, use `node scripts/d11-owner.cjs A continue` with the corresponding letter. It signs in without a new registration. If I01 already created a Pending attempt and I05 is unconfirmed, stop and diagnose using only the step and public error code. The flow secret is deliberately not persisted. Repeating registration is not a recovery mechanism for a pending claim. If only the local Terms prompt was declined, restart normally without `continue`.

## Data boundaries and verification

- C12 adds the one-to-one `registration_evidence` link only in the opt-in D11 I05 transaction. Identity locks the email claim, verifies the original attempt's two versions against the submitted current pair, and commits the link together with the Account, credential, profile, claim and explicit actions. Both FKs cascade. Identity cleanup looks up the linked attempt before deleting registration data. No matching by email or backfill. Registration evidence alone cannot grant eligibility. The existing Privacy action remains PRESENTED after explicit acknowledgement.
- Profile and Community await the Identity result inside the current transaction. The separate process imports a restricted module set and allows only health, policy, registration, session, profile and age endpoints. Its M08 requires the Account's own completed registration evidence. The normal runtime retains unpublished Rules, no staff authority and no new routes.
- C13 migration recovery uncovered an existing timestamp inversion. Fresh deployment attempted C6.3 `notification_delivery` before C6.1 `notification_inbox` and stopped with PostgreSQL 42P01. The new sandbox had zero Accounts. Inspection confirmed the table, indexes, checks and job FK already existed. The missing foundation SQL and two remaining FK statements were applied transactionally from the original files. Only then were those migrations resolved and the remaining migrations deployed. Status showed 35 applied with no schema diff. The D11 setup now defers that delivery migration until the foundation has been applied on an empty database. Historical migrations are unchanged. A clean replay of the general-purpose migration chain remains an infrastructure issue.
- C14 registers [three HTTP handlers](../../BE/be-db/test/d11-safety.controller.ts) in Jest only. The [eight-operation OpenAPI](PHASE_D11_HARNESS_OPENAPI.json) is separate from the [three-operation Flutter adapter contract](PHASE_D11_LOCAL_OPENAPI_OVERLAY.json). U15a checks a currently visible accepted source, U15 accepts either the direct content branch or the referenced branch. Only ID and status leave the command. The same reporter and submission key deduplicate, changed intent conflicts. A previously issued reference survives block/hide but expires at 24 hours. Retention worker ticks remove expired hashes in the HTTP harness. No production schedule is asserted.
- U16 requires a valid original Account session. It returns only the caller's report and appeal IDs, kinds and statuses, excluding expired records. Keyset ordering uses creation time to microseconds, ID and kind. The cursor is signed for the caller and page size. Restart invalidates the cursor. Default 20, maximum 50. No post body, reporter identity, staff audit, raw reference or private evidence is returned.
- Local single-process limits are engineering defaults for testing. Over 60 seconds, each authenticated Account has 8 attempts per write operation, 12 list attempts and 24 overall. Source and global ceilings are 60 and 120. HTTP 429 includes Retry-After in seconds. Counts expire in memory. This does not establish distributed throttling or pre-authentication protection.

## RED–GREEN evidence

Commands run in `BE/be-db`. The focused runs used `npm run test:int -- --runTestsByPath test/auth.int-spec.ts --silent` and `npm run test:e2e -- --runInBand --runTestsByPath test/community-http.e2e-spec.ts --silent`.

| Behavior | Test | RED evidence | GREEN evidence | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| Concurrent completion and isolation | auth.int-spec | I05 completed, but the evidence reader did not exist | One I05 commit and evidence scoped to that Account and policy pair. The opt-out Account assertion was added afterward. | Identity-owned reader | TDD Verified, additional Test-after |
| Same I01/I05 versions and rollback | auth.int-spec | Changing both versions between steps resolved successfully | POLICY_CHANGED, then a forced exception after binding left the attempt pending with only I01 actions and no Account or link. Retrying the test transaction succeeded. 17/17 focused tests | None | TDD Verified for version, fault-injection check for rollback |
| Async proof | community-http.e2e-spec | A pending Promise carrying false was treated as truthy | Denial without valid evidence, 4/4 at this stage | Await inside transaction | TDD Verified |
| Server isolation | d11-sandbox.test.cjs | Dedicated sandbox module absent | Port, policy and allowlist checks passed. Ready and M07 returned 200, missing session M01 returned 401, U16 and content detail returned 404 on 3011 | None | TDD Verified, local probes |
| Owner prompt | d11-owner.test.cjs | After correcting a test stdin timing error, the old prompt lacked the explicit input instruction. A wrong word was attributed to M07. | Exact PowerShell reproduction with `ACCEPT TERMS` stops at TERMS_CONFIRM with no next request. Owner CLI and sandbox tests 3/3 | Separate input step from HTTP step | TDD Verified for rejection, human acceptance pending |
| U15a and U15 | community-http.e2e-spec | Missing route at the unauthenticated issuance assertion | Authorization, invalid input, version, self-target, wrong reporter, block, duplicate concurrency, changed intent and expiry passed | Two strict DTO branches | TDD Verified |
| U16 | community-http.e2e-spec | Missing route at the private list assertion | Cross-Account and modified cursor rejected, two pages traversed, author sees no reporter case. Appeal projection additionally checked in moderation.int-spec | Shared status projection | TDD Verified, appeal Test-after |
| Throttle and cleanup | community-http.e2e-spec | Thirteenth read succeeded. Concurrent retention ticks left one expired reference. | 429 with Retry-After and another Account still eligible. Concurrent ticks removed the expired reference while preserving the report. Final focused HTTP 6/6 | Existing retention worker, opt-in sweep | TDD Verified |
| Contract | check-d11-harness-contract.cjs | Five signatures present against eight expected | Eight HTTP harness entries, both 108-entry catalogs aligned, staff deny-all | None | Static verification |

### Account A and regression checkpoint • 2026-12-22

The Owner saw Terms and entered `ACCEPT TERMS`. The old runner retained the last HTTP step label while reading local input. Its exact comparison rejected the extra word and reported M07 without an HTTP code. The isolated server returned 200 for readiness and M07 with both v3 documents and Rules v1. The corrected runner prints the required input on a separate line and reports a local rejection at TERMS_CONFIRM. The original terminal's missing prompt could not be independently attributed to a specific PowerShell rendering issue.

At that earlier checkpoint a read-only query in `lingolens_d11_test` found zero Accounts, registration attempts, OTP challenges, registration evidence links, age declarations and Rules actions. The Owner completed A/B/C registration later. Their current status is recorded below.

| Check | Result |
| --- | --- |
| Prisma generate, validate, status and schema comparison | Passed. Regression and D11 databases each showed 35 migrations and no schema difference after sandbox recovery. The new two-pass setup has yet to be exercised on another pristine database. |
| Backend build, lint, unit | Passed, 79/79 across 27 unit suites |
| PostgreSQL integration then HTTP E2E, serial | 164/164 across 18 integration suites. HTTP E2E confirmed separately with `npm run test:e2e -- --runInBand --silent`, 37/37 across 3 suites. |
| Sandbox and Owner runner | 3/3 automated tests. No successful human consent was simulated on the sandbox. |
| Contract checks | C7.2 30, D7 10, D9A 2, D9B/C 4, D9D 2, D10 4, D11 adapter 3 and D11 harness 8/8 passed. The scopes overlap. B6 and D6 agree on 108 IDs and paths. |

### Flutter checks

Android debug APK built successfully with the original local API configuration on 127.0.0.1 port 3000. No D11 sandbox installation, device onboarding or live Community verification is claimed.

No Flutter application file changed during C12–C14. `flutter analyze --no-pub` passed. `flutter test --no-pub --reporter expanded` passed 217/217. The same command with `--dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` passed 502/502. Two render passes in the same Flutter widget test environment used the existing Community Preview routes at 720×1600 physical pixels and DPR 2. The tests checked each localized heading, settled the frame and compared a second render with the first. Both matched. This is repeatability evidence only, without a pre-existing independent baseline or connected Android Community screen.

Local Git-ignored artifacts in `FE/build/d11_visual` have SHA-256 digests `882012B90AFD5512A32B68B8291E6457F9316FAABBD0AE15B09B85B35F68777C` for en.png and `EB2FE012A16562CDBCD6B62A2A910C67C48DF5789235E86FD32B4D203AC94832` for zh.png.

## Readiness and decisions

### D/E/F allowlist checkpoint • 2026-12-23

The Owner approved extending the isolated D11 onboarding allowlist from A/B/C to D/E/F. The source guard accepts only `d11-a@example.test` through `d11-f@example.test` with matching display names. An out-of-range G remains denied. The Owner CLI accepts these six aliases, continues to require each human policy action and has no automatic consent or adult declaration. The isolated server was restarted without a database reset. Readiness and M07 returned 200 with the exact v3 policy and Rules v1; a Community runtime route still returned 404. A/B/C remain ACTIVE and UNDER_18 with no Rules action. No D/E/F Account was registered in this checkpoint.

RED–GREEN at the allowlist seam: the D/E/F registration and session assertions initially failed, then both sandbox and Owner runner tests passed 4/4. Focused PostgreSQL integration for Community, Feed and Moderation passed 30/30, followed sequentially by Community HTTP E2E 6/6. A second RED–GREEN cycle named the three adult HTTP fixtures D/E/F: the author projection first returned the generic fixture name and failed the asserted D identity, then passed after role-specific fixture attribution. The E2E suite remained 6/6. The tests include an underage Account denied Feed even after a Rules action, adult author projection, reciprocal block isolation, report reference expiry, reporter privacy and bounded rate checks. Runtime registration of an adult Account remains a separate human action with a truthful declaration.

The D11 contract checker passed 8/8 and matched the 108 B6 and D6 operation IDs. Flutter analyze passed, the standard suite passed 217/217 and the separate Preview suite passed 502/502. The stored EN/ZH Community Preview golden check passed 2/2 at 720×1600 physical pixels and DPR 2 in the existing Flutter widget environment. No Flutter source or design token changed in this continuation. These goldens cover Preview only. An Android build or live Community visual comparison was not rerun because no Community runtime was activated.

The 108-operation catalog and 53-operation Flutter handoff have not changed. Feed, Detail and Comment listing are in the isolated HTTP harness, while Post/Comment mutation and Interaction remain internal interfaces with focused PostgreSQL tests. Report Account/Post/Comment and moderation decisions have local harness coverage, with no staff runtime authority. Flutter has only the existing block adapter tests. Community UI remains Preview-only until valid eligible runtime Accounts, an approved synthetic content target and the B8 publication, moderation and abuse gates are established. No Android Community claim follows from Preview or automated fixtures.

### One-pass Android checklist after the Community runtime gate

Do not run this as a success claim yet. Before a device run, the test instance needs Owner-operated adult D/E/F onboarding, separate Rules actions, approved synthetic Environment IDs and accepted text-only target revisions. The Backend needs an explicitly authorized HTTP runtime surface for each selected operation, session and age checks, moderation and abuse controls, and an updated Flutter handoff with no Preview fallback. Current D11 server returns 404 for Community content routes.

1. Sign in as D. Confirm the active language and approved authored text in Feed and Detail. Confirm Pending/Rejected text is visible only under its approved private author state.
2. Sign in as E. Open the same eligible language. Check accepted content and Comments, Like/Unlike, Bookmark/Unbookmark and repeated taps. Confirm no duplicated interaction or count.
3. As E, acquire a report reference before hiding or blocking D, then report the approved Post, Comment or Account. Confirm one private receipt on retry and no reporter identity in D's view.
4. Block D as E. Verify reciprocal Feed/Detail/Interaction hiding across Environments, while F still sees accepted eligible content. Unblock with the returned relation version and verify current visibility is recalculated.
5. Exercise expired reference, stale context, revoked session, underage A/B/C and network failure. Require explicit error or denied state without Preview data.
6. Check staff decisions only in the isolated automated harness. Do not sign an ordinary Account into a staff route or display a staff UI on Android.

Post/Comment create/edit and Interaction currently have internal verified interfaces only. Report HTTP is harness only. These rows cannot be marked Android ready until a separate runtime contract and security gate are passed. The checklist is a handoff for one combined device session after those prerequisites, not an instruction to bypass them.

### Owner onboarding read-only checkpoint • 2026-12-23

The Owner reported I05 OK for A, B and C and personally selected UNDER_18 for all three. A read-only query against the isolated D11 PostgreSQL database confirmed three ACTIVE Accounts with COMPLETED registration attempts, one registration evidence link each, Terms `local-test-terms-2026-12-22-v3` ACCEPTED and Privacy `local-test-privacy-2026-12-22-v3` PRESENTED. Each document action appears twice per Account, from the existing registration stages. Each profile records UNDER_18 with an age declaration timestamp. None has a Community Rules acceptance. No age, consent, Account or content record was modified for this check.

The current access policy requires an active Account, valid session and Environment context, DECLARED_ADULT and acceptance of the current Rules version. A/B/C fail the adult and Rules conditions. The focused HTTP E2E test in the separate automated test database passed 6/6 and includes a minor with Rules acceptance receiving 403 for Feed. No authenticated HTTP Feed request was made with the Owner's A/B/C sessions, so their direct runtime response remains unobserved. The D11 onboarding server does not expose the Feed route.

For adult Community scenarios, propose three **new** synthetic identities D/E/F in the same isolated test instance, using the existing I01→I05, M06 and M08 paths with separate Owner actions. This requires an explicit extension of the approved Account allowlist and local policy scope before use. The Owner must personally make a truthful adult declaration and separately accept Rules. Do not convert A/B/C or directly seed age/consent on an Account used for runtime tests. After that decision, prepare synthetic Environment and text-only content with approved IDs and moderation provenance. Use D as author, E as reporter/blocker and F as independent observer for Feed, Report and Block tests. Staff moderation stays in the test harness with authorized synthetic staff facts and runtime deny-all until staff authority is approved.

| Surface | Current scope | Before Flutter activation |
| --- | --- | --- |
| I01/I03/I04/I05/I10/I11/M01/M06/M07/M08 | Dedicated Owner onboarding for A/B/C completed with UNDER_18. D10 v2 remains separate. | New adult identities and policy scope need an Owner decision. Keep policy presentation, acknowledgement and Rules separate. |
| U01/U02/U06 | HTTP harness only | Require an isolated Account with live Environment context, current consent, adult eligibility and approved synthetic content. Bound feed work, moderation and abuse controls before opening. |
| U13a/U13b/U14 | Existing Flutter adapter/test only | Drive from an accepted author projection, reconcile U14 relation version, invalidate lists after changes and logout. Never use a Preview Account ID. |
| U15a/U15/U16 | HTTP harness only | Obtain short-lived reference before hide/block if reporting is intended. Keep it in memory, discard across context changes. Preserve one submission key per intent. Show only private receipts and never block a safety block action on reporting. |
| Other writes and interactions, U17–U19 | Prior gates remain | No public UGC, media, real reviewer, staff actions, appeal disposition or identity sanctions. Real authority and lifecycle evidence remain required. |

**Owner decision batch after manual onboarding**

1. The Owner approved the D/E/F allowlist. Keep the 53/108 Flutter handoff unchanged. Adult runtime onboarding requires human actions and current policy presentation. A/B/C remain age-gate negative cases. Do not reuse D10 tokens or automatically accept a new policy.
2. Decide whether to authorize separate synthetic content and Environment preparation for the eligible adult identities after onboarding. This needs explicit data targets and moderation provenance. Keep report, publication, rate limits and reviewer authority gated separately.
3. Address historical migration ordering in a separate infrastructure increment with fresh replay evidence. No rename, index rewrite, reset or volume cleanup was performed here.

QG-01 remains accepted local risk. B3/B7/B8, historical Camera failures, D9 pending cases, AI/TTS, provider and production obligations remain open. No D12 work.
