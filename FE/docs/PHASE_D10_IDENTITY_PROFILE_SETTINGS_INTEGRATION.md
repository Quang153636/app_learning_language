# D10 — Identity, Profile and Settings local integration

**Review state, 2026-12-21:** Conditional / D10 Combined Owner Review Gate. D10A registration is **Adapter Only / runtime Blocked** until the Owner approves the complete [D10 local Terms and Privacy proposal](PHASE_D10_LOCAL_POLICY_PROPOSAL.md), exact version IDs and display/consent flow. D10B M01/M06 and D10C P04/P05 have scoped Flutter runtime bindings; Android Manual Verification remains Pending. D10D is readiness audit only. No production capability is claimed.

## D9 read-only handoff

The Owner reported testing Vocabulary deletion on Android and that the signed-in Account may have been the older learning Account. The read-only before/after snapshots in [D9 local execution evidence](PHASE_D9_DISPOSABLE_LOCAL_EXECUTION.md) show all five approved synthetic targets still live, no synthetic E05 receipt and no synthetic deletion. The other Account's EN Vocabulary count decreased from 39 to 38; missing item ID `9941a2b6-2d00-41f7-bdc4-acb17df18a56` has ten `INVALID` redacted Study questions and no assessment or credit. These facts are consistent with V08 on that Account, but do not independently prove caller identity or the exact Android path. No cross-Account write was observed. Synthetic D9 L07/V08/E05 Manual Verification stays Pending. No restoration or additional deletion was run.

## Scope and implementation

| Increment | Operation | Flutter state | Gate |
| --- | --- | --- | --- |
| D10A | I01/I03/I04/I05 | Strict typed Data/Domain adapter and mocked transport tests. Registration UI and OTP Dialog are **not connected**. | New D10 local policy not yet approved. Existing D9 policy is scoped to one D9 Account. No consent is fabricated, no Backend policy version changed. Owner approved a minimal OTP Dialog for later runtime work. |
| D10B | M01 | Scoped local Profile route reads own Profile projection, validates ETag and Account ID; absent Preview fields stay hidden. | Policy/current email change and Avatar fields remain Conditional. M03 is skipped by Owner direction. |
| D10B | M06 | Existing Profile edit control opens a minimal, explicit age declaration Dialog; sends Profile If-Match; rereads M01. | `communityEligible` remains false; under-18 self-elevation remains Backend blocked. M03 name editing stays skipped; Android action Pending. |
| D10C | P04 | Settings row reads current/pending timezone and transition end from Backend, without client day calculation. | `409 CALENDAR_NOT_INITIALIZED` directs Account to create an Environment first. No Calendar screen. |
| D10C | P05 | Minimal IANA zone Dialog sends calendar If-Match and refreshes P04 after acceptance. | Version conflict, invalid zone and pending transition have distinct messages; Backend owns day/credit/history. Android action Pending. |
| D10D | Remaining Identity/Profile/Settings | Audit only. | M03 deferred by Owner. I02/I06–I09/I15–I23b, M02/M04/M05/M07–M10, public/community and production gates remain Blocked or Conditional per [107-row matrix](PHASE_D6_BACKEND_FLUTTER_COVERAGE_MATRIX.md). |

Account and session scoped providers key M01/P04 by both Account ID and opaque session ID. Late reads for a prior scope cannot populate the new provider key; M01 also validates response Account ID. The router guard requires a live I11 session and matching learning scope. On 401, only that exact session is invalidated. Profile and Settings never read Preview fixtures in local runtime; Preview routes stay separate. Errors do not silently fall back to Preview.

The scoped local handoff ceiling becomes **50 of the 107 B6 operations**: earlier 48 plus M01/M06. P04/P05 were already in the 48 Backend local ceiling and now have Flutter runtime binding. I01/I03/I04/I05 were in the original eight conditional Identity bootstrap routes, but remain adapter only pending D10 policy approval. Operation count is unchanged; no operation is Production Verified.

### D10D remaining Settings and Identity readiness

| Operation family | Current source/readiness | Recommendation for next approval |
| --- | --- | --- |
| I02/I06–I09, I15–I20b, I22–I23b | No approved HTTP route; proof, social sign-in, recovery and credential lifecycle depend on B3/B8. | Keep Blocked; decide proof carrier and user policy before Backend work. |
| I21 Account deletion | Internal coordinator only; public/status proof routes absent. | Keep HTTP and production Blocked under B8/retention; do not reuse the D9 disposable deletion approval. |
| M03 | Backend pending-name request route exists, but Owner explicitly skipped D10 submission. | Keep absent from Flutter runtime. M01 may privately show a pending name if already present. |
| M02/M04/M05/M07–M10 | Public Profile, Avatar, policy publication, Community Rules and age review lack required routes or security/media decisions. | Keep Blocked; age self-declaration alone never enables Community. |
| N01/N02 | Backend preferences HTTP exists but was not added to the D10 handoff; delivery/runtime consent gates remain. | Keep outside this Settings increment; evaluate with Notifications scope and Event Matrix later. |

## TDD, contract and visual evidence

- RED: adapter and provider tests initially failed because D10 Data/Domain providers did not exist. GREEN: registration 3/3, Profile 3/3, Calendar 3/3, scoped provider 2/2. A runtime Profile widget test and route guard cases were added after the binding. The initial widget test failed from a missing test `ProviderScope`; the test harness was corrected without weakening production guard.
- C7 baseline checker remains 30/30; D9D checker remains 2/2. [D10 OpenAPI overlay](PHASE_D10_LOCAL_OPENAPI_OVERLAY.json) and `node FE/scripts/check-d10-local-api-contract.cjs` check M01/M06/P04/P05 at 4/4. This does not imply that the historical 30/30 checker covers the newly handed-off M01/M06.
- Before application edits, captured Login, Register, Profile and Theme Settings Preview at 720×1600 physical pixels, DPR 2, light Theme and Vietnamese locale under `FE/artifacts/d10_visual/before/`. After edits, the same four captures under `after/` have identical SHA-256 image bytes for each matching screen. OTP had no pre-existing screen. Local differences are limited to Owner-approved policy/OTP **future** UI, hidden unavailable Profile fields, minimal age Dialog and timezone row/Dialog. No Theme or Design System changes.
- Flutter regression: default suite **202/202**, Preview suite **489/489**, Android local debug APK **built**. After those broad suites, the existing Profile edit callback was mapped to the age Dialog; its focused widget test and all four visual captures passed, and the debug APK was rebuilt. `dart format` completed and final `flutter analyze` found no issue. Backend `/api/v1/health/ready` returned HTTP 200; ADB saw `127.0.0.1:7555` and an existing `tcp:3000 → tcp:3000` reverse mapping. This is connectivity preflight, not D10 Android feature verification.
- Backend regression: Prisma validate Pass; dev and test databases each report **31 applied migrations/current** and schema diff **No difference detected**. Build and lint Pass. Unit **79/79**, PostgreSQL integration **155/155**, HTTP E2E **31/31**, with integration completed before E2E. These runs use test database synthetic data; no development Account or Vocabulary was deleted by D10. QG-01 historical timeout risk remains open despite this pass.

## Manual Android checklist (pending Owner)

1. In local Backend mode with a valid synthetic Account, open Home → Profile. Confirm own accepted name, email, XP/saved counts and owned EN/ZH/JA/KO Environment cards; no Preview handle, bio, achievements or Avatar. Switch Account and confirm no prior Profile data appears.
2. Tap the existing Profile edit control to open the age Dialog; cancel once, then declare an appropriate synthetic age. Confirm M01 reloads and Community remains unavailable. Do not use age declaration to bypass Community Rules.
3. Open Profile → Settings. Confirm P04 current zone. Enter an IANA zone such as `Asia/Ho_Chi_Minh`, confirm P05, then confirm pending zone and transition end. While transition is pending, the row must not offer a second change. Check Home/Study accepted XP/Goal/Streak unchanged by this action.
4. Turn off Backend before a read and confirm an error/retry, never Preview data. With an expired session, verify return to authentication. Logout and confirm Profile/Settings are inaccessible.
5. **Registration/OTP must not be tested yet through Flutter.** After the D10 local policy is approved, activate the exact version and separate human Terms/Privacy actions, then test I01/I03/I04/I05 through Mailpit with a new synthetic Account and the approved minimal OTP Dialog. This is a future gate, not a passed check.

Local Android command (physical device with ADB reverse and one Backend instance): `adb reverse tcp:3000 tcp:3000`, then from `FE/`: `flutter run -d <device-id> --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Do not set `LINGOLENS_ENABLE_UI_PREVIEW=true` in this run. Android runtime connectivity and this D10 checklist remain Pending until Owner executes them.

## Decision batch and remaining gates

1. **D10 local policy:** Owner to approve or revise the *entire* [Terms and Privacy proposal](PHASE_D10_LOCAL_POLICY_PROPOSAL.md), both exact version IDs and presentation flow. Recommendation: approve only after reviewing the full text; then implement the approved Registration/OTP runtime. The D9 policy remains the currently configured local version until that decision.
2. **Credential autofill:** Flutter platform autofill may offer OS password saving on disposal of the current Register `AutofillGroup`. Recommendation for D10 runtime: require an explicit B3 decision on OS password manager behavior before enabling registration; do not store password/OTP/flow secret in app storage or logs. See [official source notes](PHASE_D10_SOURCE_NOTES.md).
3. **Other Identity/Profile/Settings:** keep Social Login, recovery, proof carriers, Avatar, public policy/Community Rules and Account deletion HTTP gated. M03 remains skipped by Owner direction. No bypass or new staff/production route was added.

B3/B7/B8, QG-01 accepted risk, D07, V07 duplicate review, AI/TTS production, provider delivery and Manual Verification remain open. No Cloud AI/TTS, paid service, billing or database deletion was invoked for D10.
