# D11 R5 — isolated Identity and Environment bootstrap (2026-12-23)

**Owner verdict:** Owner Accepted — Conditional Pass / Scoped Local Automated Verified. Community runtime, Android Manual Verification, adult D/E/F onboarding, B8 local operating proof and staff authority remain Pending or Blocked. QG-01 is reopened after the observed E2E timeout; the later passing reruns do not establish its cause or closure. This verdict authorizes D12 audit and independent scoped work, not Community publication.

## Scope and result

Owner-approved R5 is implemented only in the loopback D11 test process on `127.0.0.1:3011`, backed by the separate `lingolens_d11_test` database on port 55434. The process now imports the existing guarded Environment lifecycle module and permits exactly these bootstrap operations in addition to its previously approved onboarding/policy allowlist:

| Operation | Method/path | Boundary |
| --- | --- | --- |
| I10 | `POST /api/v1/sessions` | Existing D11 A–F email allowlist; normal password and session verification. |
| I11 | `GET /api/v1/me/session` | Existing opaque-session guard. |
| E01 | `GET /api/v1/me/environments` | Existing opaque-session and Account ownership checks. |
| E02 | `POST /api/v1/me/environments` | Existing opaque-session guard, DTO validation and idempotency key. |
| E03 | `PUT /api/v1/me/active-environment` | Existing opaque-session, ownership and context/version checks. |

The outer allowlist still rejects E04/E05 and every Community content, interaction, report and staff route. The development instance on port 3000 was not restarted or reconfigured. D10 v2 policy remains there; D11 v3 policy/Rules remain isolated. R5 adds no new B6 operation or general Flutter handoff route. A/B/C age declarations were not changed; no D/E/F runtime Account, consent or age declaration was created by this increment. Staff runtime remains deny-all.

## RED–GREEN and runtime evidence

| Behavior | Test | RED evidence | GREEN evidence | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| Permit only I10/I11 and guarded E01/E02/E03 on 3011 | `node --test scripts/d11-sandbox.test.cjs` | New R5 test failed because E01 was denied by the old allowlist. | 3/3 tests pass after the exact allowlist and module import; E04/E05/Community remain denied. | Not required. | Scoped Local Verified |

After a Backend build, only the identified `d11-sandbox.cjs` listener was restarted, hidden, with output in Git-ignored `.temp/d11`. Read-only HTTP probes returned: D11 health 200; E01 without session 401; E02 without session 401; E03 without session 401; D11 Feed 404; ordinary development health on port 3000 200. These probes establish route wiring and anonymous denial, not successful D/E/F onboarding or Android Community readiness. Authenticated E01/E02/E03 on the standalone 3011 instance remain Manual Pending until an eligible adult operator registers and uses D/E/F lawfully.

## B8 local readiness and remaining conditions — one batch

| Condition | Current evidence | Required resolution before Community runtime or Flutter UI binding |
| --- | --- | --- |
| Real D/E/F test Accounts and Environment context | Adult D/E/F fixture paths pass automated harness tests; no D/E/F runtime onboarding. A/B/C remain UNDER_18. | Eligible adult operator personally registers D/E/F on the isolated instance, accepts the current v3 Terms/Privacy and Rules separately, declares age truthfully, and creates owned synthetic Environment via R5. Verify I10/I11/E01/E02/E03 and record non-secret IDs. No automatic consent or age change. |
| Accepted text fixture provenance | Approved manifest and revision-bound Accepted rows exist only in the Jest test database harness; they are explicitly fixtures, not a staff decision. | Bind exact D/E/F and Environment IDs to the approved text manifest in a bounded isolated seed. Preserve the distinction between fixture acceptance and real moderation. Do not auto-accept ordinary runtime Post/Comment. |
| Standalone Community route security | Jest HTTP harness covers age, current policy/Rules, session, context, account isolation, reciprocal block, revision, report and bounded test writes. Standalone 3011 returns 404 for Feed. | Wire only selected guarded Community controllers into 3011 after equivalent standalone B8 local evidence for quotas, privacy, safe errors, cleanup/retention, stale sessions and context. Confirm deny paths before adding Flutter runtime binding. Ordinary dev and production remain closed. |
| Staff and production | Internal staff moderation/appeal harness exists; staff runtime is deny-all. | Real staff authority, moderation operations, publication, abuse/incident processes, media, backup/provider deletion and production policy remain separate B8 gates. No learner staff route. |
| QG-01 intermittent E2E | Prior focused E2E failure had truncated underlying output; later focused/full suites passed. | Keep monitoring. If it recurs, preserve full failure and diagnose; do not call it fixed because later runs pass. |

The Community Flutter adapters, repository and Riverpod read state remain prepared. No Community UI runtime binding or visual redesign was made in R5. Preview stays independent. Therefore no Community runtime before/after screenshot or Android verification can honestly be claimed; Visual Regression and Android Community Manual Verification remain Pending. The existing deterministic Preview golden remains the visual baseline, not proof of runtime Community behavior.

## Verification and scope

Backend build and lint passed. Unit tests passed 79/79; PostgreSQL integration passed 164/164. The D11 harness contract checker passed 18/18 against all 108 B6/D6 IDs; the Flutter D11 block checker passed 3/3. Existing C7 local 30/30, D7 10/10 and D9D 2/2 checks passed; the C7.3 OpenAPI artifact already contains E01/E02/E03. Flutter analyze found no issue; the default suite passed 226/226 and the independent Preview suite passed 511/511. Android debug APK built successfully with the explicit loopback 3011 configuration. `git diff --check` passed and the Git index remained empty. A final probe again returned D11 health 200, anonymous E01 401, Community Feed 404 and development health on 3000 200.

**QG-01 new evidence:** A full HTTP E2E run overlapped with Flutter tests and failed 36/38: two Authentication test bodies exceeded Jest's existing 5-second limit and the Authentication cleanup hook exceeded its existing 60-second limit. After Jest teardown, several background workers attempted Prisma calls. A focused Authentication rerun with no concurrent Flutter tests passed 28/28, and a full sequential E2E rerun passed 38/38. This is a load-sensitive hypothesis, not a confirmed root cause or a fix. Preserve the failure and keep QG-01 open; do not increase timeouts or weaken assertions to make it pass.

See the R5 test and the earlier checkpoint in [R1–R4 continuation](PHASE_D11_R1_R4_CONTINUATION.md). The catalog remains 108 operations, and the scoped Flutter handoff count remains 53. This increment does not authorize D12.
