# D13 — Full Integration audit and Owner review (2026-12-23)

## Owner acceptance and Notifications runtime on 3011

Android startup correction. The running Flutter command set the correct 3011 URL but omitted both test-instance flags. With the D11 flag absent, the transport accepts local port 3000 only and throws `LOCAL_API_BASE_URL_INVALID`. The app now reports that configuration error before it starts Identity or reads a stored session. The PowerShell launcher passes the URL, D11/D13 flags and Preview selection together. The regression reproduced the missing startup guard, then the startup, Identity router and Preview checks passed. [Android launcher and checklist](PHASE_D13_LOCAL_OPERATOR_CHECKLIST.md).

The Owner accepted the previous D13 checkpoint as **Conditional Pass / Scoped Local Automated Verified** and authorized the free HIBP screen for I18. The separate 3011 Notifications lane now serves I14 for `PASSWORD_CHANGE`, I18 and the security Inbox N03–N06. Inbox requests stay closed until the isolated database contains the completed Mailpit job from a synthetic I18. The regular dev instance and Preview do not register this lane. Community onboarding is independent and remains pending.

- I14 admits five requests and I18 three per Account and action in a 60-second fixed window. These are local operational thresholds for this single-process test lane. Each 429 has `Retry-After`. A new session shares the Account's budget. A server restart clears the in-memory windows. Production rate policy and deployment remain separate.
- The first 3011 smoke stopped before I18 mutation with HTTP 503 `DEPENDENCY_UNAVAILABLE`. A probe using a public known-compromised sample confirmed the existing adapter could connect and reject that sample. A fresh verification run passed on 3011 with the real HIBP screen, one security Inbox item, one successful Mailpit attempt, correct password/session lifecycle, safe N03–N06 responses and cross-Account denial. The first 503 remains unexplained and was not retried inside the mutation.
- The Flutter debug lane uses the 3011 local endpoint, Login/I11 verification, and an Account/session-scoped Inbox. It supports All, Unread, unread count, pagination, mark read, mark all by watermark and a generic security Dialog. The minimal I14/I18 entry keeps both passwords and the grant in memory. When the result is unknown it requires a new manual sign-in before another change.
- Focused checks passed including 5 standalone admission/allowlist tests, 13 PostgreSQL integration tests, 3 HTTP E2E tests and 38 Flutter tests covering transport, local router and Notifications including Preview. Backend build/lint, Flutter analyze and the 3011 Android debug APK build passed. ADB reverse for port 3011 is active on the designated device. The old opt-in SMTP harness case was not rerun in Jest because the new standalone smoke covered real SMTP. QG-01 remains open.

See the [3011 contract](PHASE_D13_NOTIFICATIONS_3011_OPENAPI.json) and [Android Owner checklist](PHASE_D13_LOCAL_OPERATOR_CHECKLIST.md). Backend runtime evidence is complete for this scoped lane. Android Owner verification is pending. Earlier D13 checkpoints below describe historical gates.

## D13 continuation after Owner approval

**Conditional Pass for scoped local verification.** Docker and the isolated PostgreSQL/Mailpit services were restored. The database on port 55434 reports 35 applied migrations and no schema diff. The 3011 loopback probe returned health 200, anonymous Environment 401, and Feed and Inbox 404. The cohort check reports D/E/F missing and A/B/C still under 18. Staff and Community publication stay gated.

| Verification | Result | Remaining gate |
| --- | --- | --- |
| B3/B8 I14 and I18 | I18 resolves the current session before using the screening dependency and locks the credential row along with the Account/session/grant locks. RED showed a revoked session called the screen once; GREEN showed zero calls. A second RED reproduced 403 for replay by the original actor; GREEN returns 409 for the stale grant of that exact Account/session/action and keeps 403 for a cross-Account grant. PostgreSQL I18 suite 6/6 and focused HTTP authorization 1/1 passed. | The public 3011 allowlist still excludes I14/I18. The batch requires the rate limit with `Retry-After`, the real screen under the approved network scope, and delivery/reconciliation on the standalone instance before publication. |
| Accepted I18 → Inbox → Mailpit | One focused HTTP harness case passed. The real I14/I18 transaction created one Inbox item and one pending durable job. The real SMTP adapter submitted one message to loopback Mailpit, the job became DONE after one attempt, an unrelated Account saw an empty Inbox, and replay added no message. The harness used synthetic Accounts in the PostgreSQL integration database and a test-only breach-screen double. | This is real local SMTP evidence from the HTTP harness. Owner mutation and worker lifecycle on the standalone 3011 instance remain pending. N03–N06 and the Flutter Inbox remain gated. D/E/F onboarding is only a Community dependency. |
| QG-01 | The first combined HTTP harness run, while build/lint were running, passed 1/2 and the new SMTP case exceeded the existing test budget. The worker then logged a DB call after Jest teardown. An isolated SMTP probe saw a 220 greeting, the first run had delivered mail, and the focused case passed after separating the SMTP run. | The overlap and multiple queued notices are possible contributors. The timeout cause is unconfirmed. Keep the failing run and both focused passes. No test timeout was raised. |

The routine full D0–D13 passes below are historical evidence. This continuation ran only changed Backend seams. Flutter source and handoff did not change. The catalog remains 108 entries and Flutter retains its scoped 55-operation handoff. See the [local runbook and Owner checklist](PHASE_D13_LOCAL_OPERATOR_CHECKLIST.md).

## D13 Completion checkpoint — conditional batch approved, runtime gates retained

The Owner approved [D13-C1/C2 and D13-N1–N4](PHASE_D13_COMPLETION_OWNER_DECISION_BATCH.md) with their explicit preconditions. This checkpoint adds independent Backend work and test evidence; **Community and Notification Inbox runtime are still Blocked**. It is not the Phase D Final Quality Gate. The original audit and all historical Fail/Pass evidence below are retained.

| Work | Actual result | Limit |
| --- | --- | --- |
| Isolated D11 cohort | New read-only `scripts/d11-community-readiness.cjs` evaluates A/B/C age and D/E/F Account, truthful age action, exact v3 Terms/Privacy evidence, latest Rules acceptance and owned active Environment. TDD RED was missing module; GREEN 2/2. On the separate D11 database the checker returned `D11_COHORT_PENDING` with `D/E/F:ACCOUNT_MISSING`. A/B/C are `ACTIVE`, `UNDER_18`, zero Rules actions. | This is a cohort preflight, not all of B8. It prints alias/status only. It does not accept policy, alter age or publish routes. |
| 3011 and migrations | D11 Compose PostgreSQL/Mailpit started; 35/35 migrations and zero schema diff. Loopback 3011 health 200, anonymous E01 401, Community Feed 404 and N03 404. Ordinary dev still has four D11-only migrations pending; none was applied there. | No D/E/F adult runtime enrollment, accepted-text seed or standalone Community route group. Staff remains deny-all. |
| I18 Identity transaction | `AuthService.changePassword` now validates the password with the existing breach screen, consumes an I14 `PASSWORD_CHANGE` grant in the accepted transaction, verifies current credential, changes the Argon2 hash, revokes other sessions and Recovery material, and calls a Notification-owned intent callback before commit. RED 2/2 missing method → GREEN 2/2; additional HIBP-negative and concurrent grant checks pass in the focused 5/5 PostgreSQL suite. | I18 controller is imported only by an isolated Nest HTTP test module, not AppModule or 3011. No real HIBP call occurred in automated tests. B3/B8 runtime review remains open. |
| Security Inbox/email intent | Notification owns one `SECURITY_ACCOUNT` row plus a `SECURITY_EMAIL_NOTICE` durable job in the same transaction; the job contains only its Inbox reference and is bounded by 30 days. Account deletion and Inbox retention cancel/purge this job. A local-only Mailpit adapter and worker have atomic claim, lease recovery, bounded known-not-sent retry and terminal UNKNOWN on ambiguous SMTP outcome. Focused mocked-port concurrency/unknown tests pass; HTTP harness I14→I18→N03 passed 1/1 with own-Account isolation and replay denial. | Mailpit delivery from an accepted I18 event on the running test instance has **not** been verified. The worker and I18/N03–N06 are not registered there or in AppModule, so no security notice is created or displayed in runtime. No exactly-once email claim. |
| QG-01 | Focused Authentication E2E with `--detectOpenHandles` passed 28/28 in 68.03 s and reported no remaining handle. Sequential full regression below also passed. | The historical 36/38 and earlier timeout failures remain; no failing-run SQL/worker trace exists to identify the cause. QG-01 stays Accepted Risk/Open for scoped local. No timeout, sleep, skip or automatic retry was added. |

**Regression after D13 source changes:** Prisma validate, Backend build/lint, C7 30/30, D7 10/10, D9D 2/2, D11 harness 18/18, D11 Flutter block 3/3, D12 local 2/2, D12 Inbox harness 4/4 and new I18 harness 1/1 passed. Backend unit **79/79**, PostgreSQL integration **170/170** and HTTP E2E **41/41** passed, with integration/E2E sequential. Flutter format 203 files/0 changed, analyze no issues, runtime **234/234**, Preview **519/519**, and Android local debug APK build passed. The D10/D12 controlled golden set passed **6/6** at its fixed viewport/theme/data. The first golden attempt used a shell environment variable instead of the required Dart define and failed to locate four D10 references; the corrected `--dart-define=VISUAL_STAGE=after` attempt passed 6/6. No Flutter UI source changed in D13 Completion, so this checks existing Settings/Notifications Preview geometry, **not** live Inbox or Community. Android Manual Verification remains Pending.

**Next concrete gates:** Eligible adult operator onboards D/E/F and personally accepts v3 policies/Rules; then bind the approved synthetic text with provenance and prove standalone B8 route controls before the first Community route group. For Notifications, verify the accepted I18→Mailpit job and recovery on the isolated runtime, add rate/unknown-outcome controls and exact N03–N06 runtime publication/handoff, then bind the approved UI and test on Android. Until those gates pass, the existing pending notices on Android are correct. The 108-operation catalog and 55-operation Flutter handoff remain unchanged.

**Verdict proposed for Owner review:** Conditional Pass for the existing scoped local handoff; **Full Integration remains Blocked** by Community and Notification Inbox runtime gates. This is an audit/regression checkpoint, not the Phase D Final Quality Gate. No operation is Production Verified. D12 is Owner Accepted — Scoped Android Local Verified only for the N01/N02 and Settings navigation behavior the Owner tested. The later Library → Profile correction is automated verified and still awaits a separate Android confirmation.

## Scope and coverage reconciliation

The current D6 matrix has **108 distinct operation IDs, no duplicates**. Its families are I 28, E 5, C 5, V 10, L 7, S 8, P 4, U 22, M 10 and N 9. The Backend column classifies 44 ordinary HTTP, 12 HTTP fixture, 22 isolated harness/onboarding HTTP, seven internal-only and 23 absent operations. These categories total 108; they are not a production-readiness score. All 85 linked Backend source files in the rows resolve; the remaining 23 rows are marked absent. The D11 harness checker also reconciled the 108 IDs against B6. The Owner-approved **55-operation Flutter handoff ceiling** is unchanged. It includes N01/N02 Account Preferences and U13a/U13b/U14 adapter/test, but excludes Community Feed/UGC and N03–N06 Inbox runtime. A route in a test module or a Flutter Preview widget is not a published runtime operation.

| Flow | Existing scoped evidence | D13 limit |
| --- | --- | --- |
| I01/I03–I05, I10–I13; E01–E04 | Guarded local auth, policy/OTP flow, opaque session, Environment selection and route tests; Backend auth E2E passed in full suite. | Synthetic-account Android registration/expiration negatives remain case-specific Manual Pending; B3 production remains open. |
| EN/ZH/JA/KO, Goal and Home | Backend Environment/Progress integration and Flutter language/context tests passed. | No claim of every language/device transition manually verified in D13. |
| C01–C05 → V01–V05 → Library | Existing cross-module HTTP fixture E2E and Flutter camera/repository tests passed. | Debug fixture only, approved synthetic image SHA; real detection quality/AI production Deferred. |
| L01–L07, V06–V10, Study/Quiz/History/Progress | Backend PostgreSQL and HTTP suites, Flutter Library/Study/Quiz/History tests, local WAV fixture path passed. | V07 duplicate-edit branch Blocked; pronunciation quality and lifecycle production proof Pending. |
| M01/M06, P04/P05, N01/N02 | Profile/Settings runtime, Account/session scoped preferences and ETag, Calendar/Timezone tests passed; Owner accepted tested D12 Android behavior. | M03 skipped; no security toggle or Community access from the optional preference. |
| U01–U19/M07/M08; N03–N08 | Isolated harness and explicit negative runtime gates only. | Community and Inbox Android runtime **not Verified**. Staff deny-all; Push/Email delivery Deferred/Blocked. |

Automated cross-feature assertions cover owner/environment isolation, session/context invalidation, candidate provenance, duplicate assessment/save, stale versions, rollback and local retention across the respective Backend and Flutter test suites. The complete sequence was not replayed end-to-end on one Android Account in this increment. Earlier Owner Android acceptances apply only to the actions reported then.

## Why Community and Notifications do not open on Android

| Surface | Navigation observation | Blocking dependency | Safe next step |
| --- | --- | --- | --- |
| Community tab | Local Home/Library callbacks show the approved pending notice. There is no `/__local/community` route. Anonymous GET to dev port 3000 Feed returned **404**. | D11 v3 Terms/Privacy and Rules are isolated to test instance 3011; A/B/C remain UNDER_18; D/E/F adult runtime onboarding is absent; 3011 and its separate PostgreSQL instance were not running at this D13 check. Accepted text exists only as a named harness fixture. B8 local abuse, accepted-revision provenance, privacy/retention and route-publication proof remain incomplete. Staff runtime deny-all. | Finish R1–R4 prerequisites on isolated 3011, verify guard/denial and exact scoped handoff, then bind existing Flutter adapters/UI. Keep ordinary dev/production and Preview separate. |
| Notification bell/Inbox | Local callbacks show pending; there is no `/__local/notifications` route. Anonymous GET to dev port 3000 N03 returned **404**. | N03–N06 controller/OpenAPI exist only in isolated HTTP test harness; AppModule does not register them. I16/I17/I18/I19c/I20b, the B1.10-valid Identity event sources, are absent. I05/I10/I12/I13/I14 cannot be relabeled as a security event. Detail/routing authorization and B8 source proof are incomplete. | Keep N03–N06 harness-only until a real accepted Identity security mutation records an intent in the same transaction, with replay/retention and current-session visibility proof; then approve exact handoff and bind safe generic UI. |

N01/N02 Settings preferences do not unlock N03–N06. U13 block adapters do not unlock U01 Feed. No Preview data or fake security notice is shown as runtime data.

## QG-01 evidence

The D11 R5 historical full HTTP E2E overlap with Flutter tests failed **36/38**: two Authentication bodies exceeded the existing 5-second budget, the suite cleanup exceeded 60 seconds and workers attempted database calls after Jest teardown. Focused Authentication **28/28** and a subsequent sequential full **38/38** passed. Earlier Notification Preferences timeout and Camera failure evidence remain retained. Resource contention and worker teardown are hypotheses, not established causes. D13 ran Backend tests sequentially with no Flutter overlap: unit **79/79**, PostgreSQL integration **165/165** and HTTP E2E **40/40** passed. No timeout recurred; this pass does not close QG-01. If it recurs, preserve test/hook timing, PostgreSQL wait/lock samples and worker lifecycle from that failing run before any code change. No timeout, sleep, skip or retry was added.

## Verification ledger

| Check | D13 observed result |
| --- | --- |
| Backend build, lint, Prisma validate | Pass |
| PostgreSQL test migration status / schema diff | 35/35 applied; no difference |
| PostgreSQL dev migration status / schema diff | Four D11 harness migrations not applied; diff shows only their four tables and related constraints. This is an isolated-test versus ordinary-dev distinction, not authorization to migrate dev. Dev health remains 200. |
| C7/D7/D9D contract checkers | 30/30, 10/10, 2/2 Pass |
| D9A/D9BC/D10/D11/D12 Flutter and harness checkers | 2/2, 4/4, 4/4, 3/3, 2/2, 4/4 Pass; Backend D11 harness 18/18 Pass |
| Backend unit / PostgreSQL integration / HTTP E2E | 79/79, 165/165, 40/40 Pass; database suites sequential |
| Flutter analyze / runtime / Preview | No issues; 234/234; 519/519 Pass |
| Controlled visual golden | D10 Profile/Login/Register/Settings plus D12 Settings controls/Notifications Preview: 6/6 Pass at their fixed viewport/theme/fixture. Initial run omitted required `VISUAL_STAGE=after` and could not find four D10 reference files; rerun with the declared stage passed. This does not prove live Community/Inbox appearance. |
| Android debug build | Pass with local API base URL `http://127.0.0.1:3000/api/v1` and Preview disabled. Android D13 end-to-end execution remains Owner Manual Pending. |
| Loopback HTTP probes | Dev health 200; N03 404; U01 Feed 404. D11 port 3011 unavailable in this check. No session or real user data used. |

No D13 application source or migration was changed. Existing uncommitted work and the Git index were preserved. The sandbox-generated local Flutter telemetry directory is not evidence and is excluded from the result.

## One Owner Decision Batch for blocked runtime surfaces

These decisions apply only after their stated prerequisites; they do not authorize bypassing age, consent, session, moderation or B8. R1–R4 and D12 C1–C5 A approvals remain in force.

| ID | Decision needed | Recommended choice and effect | Alternative |
| --- | --- | --- | --- |
| D13-COM | Exact local Community publication/handoff after D/E/F lawful adult onboarding, v3 policy/Rules actions and B8 local proof. | On isolated loopback 3011, first hand off read-only U01/U02/U06 against approved Accepted text fixtures plus guarded U13a/U13b/U14. Verify underage/consent/session/context denial, block visibility, privacy, rate limits, retention and account isolation before binding UI. Add U03–U12b/U15a/U15/U16 only after their equivalent write/report and accepted-revision controls pass in the running instance. Staff remains deny-all. | Defer all Community runtime; retain harness and Preview only. |
| D13-NOT | Which real B1.10 security mutation should produce the first runtime `SECURITY_ACCOUNT` event? | Defer N03–N06 publication until a separately approved B3/B8 design implements one of I16/I17/I18/I19c/I20b with transaction-bound Notification intent and safe user notice. Preserve C1–C5 A, 30-day Inbox retention and generic Dialog proposal. | Prioritize a specified Identity mutation in a new design/implementation increment; it must not be simulated by login, logout, registration or a test fixture in runtime. |

The Owner's actual D/E/F registration, truthful adult declaration, v3 policy and Rules acceptance are **actions**, not decisions that Codex can perform. The approved local test instance and synthetic data boundary must be restored and verified before any Community HTTP route is published. No user credential, OTP or token is requested in documentation.

## Combined Android checklist (Owner execution)

Start only one Backend dev process on loopback 3000 and confirm `GET /api/v1/health/ready` = 200. Check `adb devices -l` and use the listed authorized device; for `127.0.0.1:7555`, run `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`. From `FE/`, run `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Do not set the UI Preview flag. Use only approved synthetic Accounts and fixture images, and record Pass/Fail without credentials or private payloads.

1. Register via approved local policy and Mailpit OTP if testing a new Account; otherwise login, restart, restore and logout. Learning screens require Backend-verified session. Network failure must not become a valid session.
2. Create or switch EN/ZH/JA/KO Environments; confirm Home/Goal and Library language and data change without old Account/Environment leakage. Restart and confirm the Backend active Environment.
3. Use the approved D7 synthetic image route for Camera → candidate → draft → explicit duplicate review/save → Library. Hardware photos outside the fixture set must return fixture unavailable, not invented detection. Test cancel/stale context without Cloud.
4. Browse, search/filter, detail and manage a synthetic Collection; run Flashcard and conditional Quiz, reveal before assessment, finish, then inspect History, XP, Goal, Streak and Progress. Repeat an assessment and switch Environment to check duplicate/stale effects.
5. Play only Owner-approved local EN/ZH/JA/KO WAV fixtures. Confirm audio stops on logout or Environment switch; pronunciation quality beyond the approved fixture remains Pending.
6. Open Profile → Settings. Check current IANA timezone and the two optional N01/N02 switches; change a preference, reopen and verify persisted Backend value. There is no security-notification switch.
7. Tap Community and Notification bell. The expected result **today** is an explicit pending/gated state, not a Preview Feed or Inbox. Do not mark these Android Verified. Record the screen, Account scope, action and visible error for a future gate review.

After each step, distinguish observed Android behavior from automated test evidence. No D13 Android manual result is inferred from the successful debug build.
