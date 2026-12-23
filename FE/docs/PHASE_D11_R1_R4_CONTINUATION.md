# D11 R1–R4 continuation • 2026-12-23

## Owner decisions and scope

The Owner approved R1–R4 for the isolated D11 test instance. This does not publish Community routes on the ordinary development instance or production. A/B/C remain UNDER_18 with no Rules acceptance. D/E/F remain synthetic adult actors in automated PostgreSQL tests. No runtime D/E/F Account has been registered by an eligible adult operator.

| Decision | State and evidence |
| --- | --- |
| R1 adult runtime cohort | Approved preparation. Human registration, accurate age declaration, v3 Terms/Privacy and separate Rules acceptance remain Manual Pending. The existing D11 Owner CLI is the only approved onboarding path. |
| R2 accepted text fixture | Approved synthetic text with provenance. [The named manifest](../../BE/be-db/test/fixtures/d11-community-text.json) provides the exact EN lesson and comment strings, author role D, commenter role E and the distinction between fixture acceptance and a staff decision. The HTTP test reads this manifest; Accepted rows are inserted only into the isolated test fixture with a recorded revision and decided time. Pending, Rejected and Hidden cases remain separate fixture states. No personal data or media is used. |
| R3 route publication | Conditional approval. `d11-sandbox.cjs` still returns 404 for Community content routes. Its allowlist exposes onboarding, policy and the R5 Identity/Environment bootstrap only. The Jest harness routes are guarded by opaque session, age, current policy/Rules and active context; Report has a bounded quota, and Post/Comment/Interaction now have a test-only write quota. These controls are not yet wired into the standalone 3011 process. No Community route is published on development or production. |
| R4 Flutter debug transport and UI | `LINGOLENS_D11_TEST_INSTANCE=true` permits exactly port 3011 with `LINGOLENS_ENABLE_LOCAL_API=true` in debug; the existing port 3000 configuration remains unchanged. The Community read, interaction, block and mutation/report adapters use D0 transport. Riverpod read state is scoped to Account, Environment and context. Community Preview remains separate. Runtime UI binding awaits the R3 gate and a viable 3011 Identity/Environment bootstrap; no Preview data is used as a runtime fallback. |

## Local B8 readiness

| Gate | Harness evidence | Standalone 3011 state |
| --- | --- | --- |
| Session, ACTIVE Account, adult age, current v3 registration evidence, separate Rules, active Environment and context | PostgreSQL and HTTP tests cover rejection and accepted adult fixture paths. | D/E/F human actions absent; Community route allowlist closed. |
| Account isolation, reciprocal block, accepted-only projection, private reporter | Existing C5/D11 tests plus D11 HTTP 38/38 after the write-bound test. | Closed until the selected routes and lifecycle jobs are wired with the same guards. |
| Write abuse bounds and safe errors | Test-only `D11WriteQuota` limits each command to 8/minute per Account, Account aggregate 30/minute, source 100/minute and process 200/minute. A focused RED observed the ninth Post accepted; GREEN returns 429 and Retry-After. Report keeps its existing quota. | Quota is not a production or multi-process rate limiter; standalone process has no Community write route. |
| Accepted fixture provenance and moderation | Direct synthetic test fixture carries revision, author and explicit accepted status. | There is no staff authority or reviewed runtime acceptance process. Staff runtime remains deny-all. |
| Retention/cleanup, incident handling and notice | Earlier retention workers and internal tests exist; UGC/report cleanup and overdue evidence remain scoped. | No proof yet that the standalone process runs all selected cleanup work within B8 local bounds. |

## Remaining Owner Decision Batch

| ID | Decision needed | Recommended bounded choice |
| --- | --- | --- |
| D11-R5 | Owner approved; [R5 bootstrap evidence](PHASE_D11_R5_BOOTSTRAP.md) records exact E01/E02/E03 and existing I10/I11 on 3011. Anonymous E01/E02/E03 return 401; Community Feed returns 404. | Authenticated D/E/F bootstrap and Android navigation remain Manual Pending until truthful adult onboarding. All other learning mutations stay closed on 3011. |
| D11-R6 | The R2 direction is already approved. Before an Android Feed check, the operator must provide actual D/E/F Account/Environment IDs from valid onboarding and verify a one-shot text-only seed against the named manifest. | Record the exact IDs and fixture provenance in local evidence. Do not create a learner-visible staff decision or production schema flag. Keep ordinary Post/Comment writes Pending until real authorized moderation; never auto-accept them. This is an operational prerequisite rather than a new policy approval. |

R5 code is complete; R6 and standalone B8 proof are still needed for a meaningful Android Community pass. The consolidated conditions are in the [R5 evidence](PHASE_D11_R5_BOOTSTRAP.md). No D12 work has begun.

## Verification and visual limits

The D11 harness contract checker remains 18/18 with 108 B6/D6 operations and a 53-operation scoped Flutter handoff. Backend build, lint, unit 79/79, PostgreSQL integration 164/164 and HTTP E2E 38/38 exited successfully, with integration and E2E run sequentially. Flutter transport and mutation adapter tests use mocked HTTP and require no Account or Cloud. Flutter default tests passed 226/226, Preview passed 511/511, and the stored Community EN/ZH Preview golden passed 2/2 at 720×1600 physical pixels, DPR 2 and the same Theme and fixture data. `flutter analyze --no-pub` passed after formatting. The Android debug APK built successfully with the explicit port 3011 declaration. The test instance health returned 200 while Community content returned 404, so this APK is a build artifact, not a live Community verification. `git diff --check` passed and the Git index remains empty. Production staff, media, policy publication, Cloud and backup/provider obligations remain blocked or deferred under B8.

After binding the named fixture manifest, the first focused E2E run failed; its captured output was truncated before the underlying assertion, so the cause is unconfirmed. A subsequent focused run and the full 38/38 E2E run passed without changing application code. Preserve this failure as QG-01 monitoring evidence rather than declaring the intermittent behavior resolved.

## Combined Android checklist after R5/R6 and B8 local proof

1. Use only the D11 test instance on loopback 3011 and its PostgreSQL test database on 55434. Verify health and exact v3 policy/Rules versions. Confirm the ordinary development instance on 3000 is untouched.
2. An eligible adult operator personally registers D/E/F through I01–I05, makes truthful M06 age declarations and separately accepts current M08 Rules. Verify I10/I11, active EN/ZH Environment and Account isolation. A/B/C must continue to receive Community denial.
3. Check that the approved text-only Accepted fixture manifest maps to exact D/E/F Account, Environment and revision IDs. Ordinary newly submitted Post/Comment remains Pending; no learner receives staff authority.
4. On Android, use ADB reverse `adb -s 127.0.0.1:7555 reverse tcp:3011 tcp:3011`, then run Flutter debug with `--dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_D11_TEST_INSTANCE=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3011/api/v1`. Keep `LINGOLENS_ENABLE_UI_PREVIEW=false`.
5. Sign in as D, E and F separately. Check Feed newest/popular, cursor, accepted-only Detail and Comment list, and no visible Pending/Rejected/Hidden content for other Accounts. Confirm no Preview post appears after an API error or empty response.
6. Submit text-only Post and Comment. Check Pending status, author-only edit/delete, exact version conflict and one result for a repeated idempotency key. Test Like/Unlike and Bookmark/Unbookmark using the latest relation version from Detail after every 204 response.
7. Obtain U15a reference before Block/Hide. Submit Report Post/Comment/Account with a reason, verify private receipt and own U16 status. Block and unblock from an accepted author projection and reconcile U14 relation version; confirm both directions lose visibility while blocked and that a prior reference cannot reveal hidden text.
8. Switch Account/Environment, revoke session, disconnect Backend and retry stale requests. Confirm explicit errors, no cross-Account data or action, no automatic retry for an unknown mutation outcome, and Preview remains independent. Record screenshots for the same viewport/Theme and report any UI differences beyond approved D11 exceptions.

This checklist is a handoff, not a test result. Do not use it until the 3011 routes, Environment bootstrap, accepted fixture provenance and local B8 controls are verified and the eligible adult operator has completed the human actions.
