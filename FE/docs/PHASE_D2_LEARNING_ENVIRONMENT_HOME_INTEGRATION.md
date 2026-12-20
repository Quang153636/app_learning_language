# Phase D2 — Learning Environment and Home integration

**Owner acceptance update, 2026-12-20:** Owner reports D1/D2 manual Android testing complete and accepts the exercised scoped-local range. The exact per-case checklist and iOS/storage lifecycle evidence were not supplied; they remain Pending Verification where separately required. This does not clear E02 `Location`, registration, B3/B8, QG-01 or production gates. The original review-pending verdict below records the earlier checkpoint.

**Android manual run sheet:** [D1/D2 local Backend verification](PHASE_D1_D2_ANDROID_MANUAL_VERIFICATION.md) records the 2026-12-20 service/device preflight and the pending phone checks. It does not change the D2 automated verdict below.

**Checked:** 2026-12-20. **Verdict:** Conditional Pass for scoped local E01–E04/P01/P02 implementation, pending Owner review and Android authenticated-runtime verification. D1 is Owner Accepted — Conditional Pass / Scoped Local Verified. The 22 learning + eight conditional Identity handoff remains the ceiling; D2 wires six learning operations and reuses I11. No production operation is verified.

## Scope and contract

| Surface | D2 behavior and authority |
| --- | --- |
| E01 | Map the owned `EnvironmentSummary[]` with exact IDs, active flag, Goal ETag and per-Environment Progress. Reject a foreign Progress ID, duplicate Environment ID or multiple active records. No preview record enters the local provider. |
| E02 | Send language, Goal 5/10/20 and one intent key. The first creation requires an explicit IANA learning-zone confirmation; the Backend validates the zone. Re-read I11 after accepted first creation before Home. Additional creation uses E02 then E03, because E02 does not switch an existing active Environment. An unknown mutation outcome opens read-only reconciliation; no automatic mutation retry. |
| E03 | Send the exact owned Environment ID and prior decimal context version. On acceptance, clear old screen data before fetching under the returned generation. A stale response cannot repopulate the new Account or Environment. |
| E04 | Send `If-Match` from E01 and a 5/10/20 Goal. Reload Backend current/pending Goal; the current day's P01 target remains authoritative. A 409/412 or unknown result is surfaced without automatic overwrite. |
| P01/P02 | Read under the active Environment ID and context version. Home shows P01 day Goal/Streak/due and P02 overall XP/saved/practiced totals. It does not calculate XP or credits in Flutter. |

`lib/features/learning_environment/domain/learning_repository.dart` is the feature interface; `data/learning_remote_repository.dart` owns wire mapping. `presentation/learning_scope_controller.dart` owns one Account/session/context projection and invalidates it on logout, expired session and protected 401. The router admits local Home/Switch/Choose only after D1's verified I11 state and matching Account/session. `presentation/pages/local_learning_pages.dart` uses the approved page composition and shared tokens while showing actual Backend figures. The original Preview fixtures and routes remain explicitly debug Preview only. There is no route to Camera, Community, League, Notifications, Profile or D3/D4 learning functions from local Home; their controls show a pending/disabled state without fixture counts.

The initial-zone dialog asks for an IANA identifier typed and confirmed by the learner. **Device-zone prefill is not yet implemented**, so B1.7's preferred detect-and-review experience remains a local UX gap. Backend zone validation and its logical-day authority are preserved; a local successful create depends on entering a valid IANA zone. No inferred `DateTime.timeZoneName` abbreviation is sent. E02 `Location` remains the accepted local exception; the client reconciles with E01/I11 and does not invent a resource GET URI.

## TDD and verification

Tests use `http.MockClient` and synthetic Account/Environment IDs. The agreed seams are repository mapping, Riverpod scope, router guard and existing UI routes.

| Behavior | Test | RED evidence | GREEN evidence | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| E01/E02/E03/E04/P01 DTO and headers | `learning_remote_repository_test.dart` | Repository import absent; focused load failed | Focused mapping tests passed | Not required | TDD Verified |
| E01 required version and exact E04 ETag | Same | Missing version was accepted; `goal-13` was accepted as version 3 | Both malformed responses rejected | Not required | TDD Verified |
| Account/context state and late result | `learning_scope_controller_test.dart` | Controller import absent; focused load failed | Empty, active, 401, switch/logout tests passed | Not required | TDD Verified |
| Owned Environment without active selection | Same | `needsSelection` phase absent | E03 selection reaches Home | Not required | TDD Verified |
| Unknown and corrected E02 idempotency | Same | Corrected request reused the old key; changed intent reused the unknown key | Fresh key for a changed/definitively rejected intent; no automatic retry | Not required | TDD Verified |
| Choose accepts JA/KO in local mode and preselects Add language | `choose_language_page_test.dart` | `allowAllLanguages` and `initialLanguageCode` absent | Focused widget tests passed | Not required | TDD Verified |
| Guard blocks unauthenticated or mismatched Home | `local_auth_route_guard_test.dart` | Scope argument absent | Matching verified scope admits Home | Not required | TDD Verified |
| Home at 320 logical px and 200% text | `local_identity_router_test.dart` | Header overflowed by 386 px | Compact header test passed | Not required | TDD Verified |
| Switch and first creation navigate to real Home | Same | Switch remained on the selection page; zone controller was disposed during dialog exit and Choose remained visible | Both flows reached Home without Preview | Not required | TDD Verified |
| P02 mapping, first-create zone, E04 next-day pending Goal | Data/scope tests | No observed pre-implementation RED for these assertions | Focused tests passed | Not required | Test-after |

Final format/analyze/test/build commands and counts are recorded in the completion checkpoint below. Widget checks cover standard viewport and a 320 × 640 logical viewport at 200% text. The four approved Figma references inspected were Choose Language 05, Home EN 06, Switch Environment 07 and Home ZH 08. Runtime Home deliberately uses pending cards where the local handoff has no real data, so visual parity with Preview screenshots is limited. An authenticated Android Home screenshot and iOS visual review remain pending.

## Gates and handoff

- I01/I03–I05 registration is Blocked pending approved local Terms/Privacy content and exact versions. There is no approved synthetic login credential in this checkout, so live Android I10/I11 and E01–E04/P01/P02 remain Pending Verification.
- D1 secure-storage write/read/delete across restart, Android backup/transfer and iOS behavior remain Pending Verification. D2 adds no token or private-data persistence.
- QG-01 Notification Preferences timeout remains Accepted Risk for Scoped Local Development. Reopen on recurrence or real user-visible impact.
- P04/P05, E02 `Location`, public/Cloud features, B3/B8 and Manual Verification retain their gates. No Cloud or billing operation is used.
- D3 should consume `LearningScopeState`'s exact Account, Environment ID and context version, recheck them on every response, and invalidate its feature cache on scope change. No D3 implementation is included here.

**Completion checkpoint (2026-12-20):** `dart format` on D2 Dart files passed; `flutter analyze` passed with no issues; full `flutter test --reporter expanded` passed **101/101**; `flutter build apk --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1` passed and produced `build/app/outputs/flutter-apk/app-debug.apk`. Backend host `/api/v1/health/live` returned HTTP 200. On the preferred Android device `127.0.0.1:7555` (SM A546E), `adb reverse tcp:3000 tcp:3000` succeeded and `flutter run -d 127.0.0.1:7555 --debug --no-resident` with the same Dart defines exited 0; `MainActivity` was the resumed activity. This verifies debug startup only. No approved local test credential or approved registration policy content was available, so authenticated Android I10/I11, Environment/Home API calls and visual review remain **Pending Verification**. iOS remains **Pending Verification**. `git diff --cached --name-only` was empty; no Git index operation was performed.

## Android Home visual correction

**Observed, 2026-12-20:** The Owner's first authenticated Home screenshot exposed a visual regression against the approved 06 EN Home reference and the existing Preview composition: the language chip dropped under the greeting at the device width, the violet Camera hero collapsed into a plain message card, and the two lower league/community cards were absent. The separate local composition in `local_learning_pages.dart` caused this; no Backend data or contract defect was identified. The original screenshot evidence remains in the Owner conversation.

The local Home now uses the same Camera hero surface as Preview, restores the single-row header at normal phone width, the three metric card colors, teal Goal progress, the review icon treatment and two lower cards. Camera, Review, League and Community stay disabled/pending; no fixture rank, member count, XP or learned-word value is copied into local runtime. The Camera disabled action has an explicit readable white/ink style and label. The daily Goal edit action and real P01/P02 values remain available.

| Behavior | Test | RED | GREEN | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| Local Home matches the approved dashboard structure at 393×851 and retains real figures | `local_identity_router_test.dart`, verified active Environment case | `EN Tiếng Anh` was absent; local page lacked `CameraHero` and two `CommunityCard` widgets | Focused test passed with those sections, no Preview name/club and a disabled Camera action | Shared `CameraHero` accepts a runtime language code and pending state | TDD Verified |

`flutter analyze` passed with no issues; full Flutter regression passed **101/101** after the structural correction. Following the final disabled-color adjustment, the focused local router plus Preview Home tests passed **8/8**, and a debug APK built successfully with the exact local Backend declarations. The final APK was installed on `127.0.0.1:7555` without clearing app data. Android captures `FE/build/screenshots/local-home-final.png` and `local-home-bottom.png` show the restored layout, real EN zero state and the lower pending cards; these are ignored build artifacts and contain no credential. A read-only dev database count shows one Environment and one active selection after the Owner's setup. This establishes **Android visual/runtime evidence for this local Home state**, not completion of the full D1/D2 manual checklist, iOS or production readiness.
