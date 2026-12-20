# Phase D3 — Library and Collection local integration

**Checked:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified; D3 Owner Review Pending. D1 and D2 were Owner Accepted for the manually exercised local Android scope reported in the conversation on 2026-12-20; no individual manual checklist result or iOS proof was supplied. Their registration, policy, B3/B8, secure-storage lifecycle, QG-01 and production gates remain open.

## Scope and UI baseline

**Owner acceptance update, 2026-12-20:** D3 is Owner Accepted — Scoped Local Verified. Manual Android Library/Collection verification remains Pending; the earlier review-pending wording above is the historical submission verdict. All B3/B8, QG-01 and production gates remain open.

The pre-edit Library widget was `lib/features/vocabulary/presentation/pages/vocabulary_library_page.dart` at SHA-256 `BB34F0DEB57C9CCDC3D1E57D3A5FC6EF2203CF0B745062D91FA2E3DF425E907C`; the pre-edit Vocabulary Result widget was `62FAEE03224C59B9558338B0E11F124C8B886E91736CEA55BA6940657B735BBC`. The existing ignored Preview screenshot `build/screenshots/stage91_library_en_final.png` was `6F9E427423E75953F64FF4F574C63B9D9398873CA6FBB4FEAEFE432715E6EA07C`. No page override exists. The approved MASTER, existing widget structure, and this captured source state form the UI baseline.

Owner explicitly approved minimal UI for a missing saved-item detail view and Collection create/rename/membership controls. Owner also approved a neutral 48×48 image placeholder and disabled audio for runtime items because L01/V06 return neither image nor playable audio. The existing Preview route still uses its original fixture image/audio. The local runtime uses the same Library widget for header, shortcuts, search, filter chips, Collection cards, word cards and bottom navigation. New controls are restricted to sorting, Collection creation/rename/filter, pagination and item detail/membership. Static new copy is in Vietnamese ARB. No Theme, Design System token or shared component was modified.

## Integrated contract

| Operation | Local runtime use | Boundary |
| --- | --- | --- |
| L01 | List/search, newest/oldest, status, Collection filter and cursor page | Account + active Environment/context header; query key includes all filters; reject duplicate/out-of-scope items. P01 supplies exact chip counts. |
| L02 | Bounded Collection list | Reject unexpected cursor, duplicate IDs and over-50 result. |
| L03/L04 | Create and rename Collection | Local modal, nonempty name; L04 uses body version as strong `"collection-N"` If-Match. No mutation retry after uncertain outcome. |
| L05/L06 | Add/remove one saved item to/from Collection | Pass exact item/Collection IDs, context and expected Collection version/ETag. Re-read after accepted mutation; never infer current membership from count alone. |
| V06 | Owned saved-item detail and content | Verify requested item ID, Environment ID and `"vocabulary-N"` ETag. `nextDueOrdinal` is a decimal string in the actual Backend DTO. |
| V07 | Adapter maps approved If-Match edit contract; no D3 editing control | Duplicate-review decision and candidate presentation are not part of this minimal UI scope. No silent `CREATE_NEW` decision is submitted. |

`LibraryRepository` is the feature Domain seam, `LibraryRemoteRepository` owns strict wire mapping, and `library_providers.dart` supplies account/session/environment/context-keyed Riverpod reads. `LocalLibraryPage` and `LocalVocabularyDetailPage` own screen state only. A mismatched or expired D1 session is denied by the route guard and page scope; protected 401 invalidates the accepted session. New Account, session, Environment or context keys discard old search/cursor/Collection state. Mutations check the original scope again on completion; timeout or network uncertainty is reported and is never automatically replayed. Errors distinguish network, stale context, stale version, input and unknown outcome. No preview record is used as a runtime fallback.

**Files changed:** New Vocabulary Domain/Data/Presentation files are `lib/features/vocabulary/domain/library_repository.dart`, `data/library_remote_repository.dart`, `presentation/library_providers.dart`, `presentation/library_error_message.dart`, `presentation/pages/local_library_page.dart` and `local_vocabulary_detail_page.dart`. The existing `vocabulary_library_page.dart` gained an optional runtime view model. `lib/app/router/app_router.dart` and `local_auth_route_guard.dart` gained protected local routes; `learning_environment/presentation/pages/local_learning_pages.dart` links Home to Library. `learning_environment/domain/learning_repository.dart` and `data/learning_remote_repository.dart` map exact P01 status counts. `lib/l10n/app_vi.arb` and generated localization files supply new copy. Tests live under `test/features/vocabulary/`, with the corresponding route/Progress tests and one Community Preview test-only reachability correction. This report and the D1/D2 evidence, Architecture, Project Map, Roadmap and Phase D handoff documents were updated. No Backend, Flutter Theme, Design System token or shared visual component changed.

The runtime Home Learning tab opens `/__local/library`; item cards open `/__local/vocabulary/:itemId`. Both routes exist only in the explicit debug local API lane. The Preview Library route and its fixtures remain independent. Camera, Cloud AI/TTS, saved-item deletion, Collection deletion and all other excluded operations remain outside D3.

| D3 acceptance item | Result |
| --- | --- |
| Backend rather than Preview data in explicit local mode; no silent fixture fallback | Pass in scoped widget/provider tests; authenticated Android populated state Pending Verification |
| Account/Environment/context isolation, stale read guard and protected route | Pass in adapter/provider/route tests; manual cross-account/Environment scenario Pending Verification |
| Search, sort, filter, page, detail, Collection create/rename/membership | Implemented in local route; adapter mapping and selected UI paths tested; full populated Android walkthrough Pending Verification |
| Session, network, validation, context/version and unknown-outcome handling | Pass in transport/mapper/message tests; no automatic mutation replay |
| Preview and visual parity | 347/347 official Preview matrix; 0 raw RGBA byte difference at one matched EN Preview viewport/state |
| Production/Cloud, V07 edit review, audio, deletion and excluded APIs | Deferred/Blocked under existing gates; no readiness claim |

## TDD and verification record

| Behavior | Test | RED evidence | GREEN evidence | Status |
| --- | --- | --- | --- | --- |
| L01 scoped query/map | `library_remote_repository_test.dart` | Adapter/Domain imports absent; test could not compile | Focused L01 passed | TDD Verified |
| V06 decimal ordinal | Same | `LibraryContractException` on actual string shape | Focused V06 passed after mapping correction | TDD Verified |
| L01 duplicate IDs | Same | Duplicate list was accepted | Duplicate list rejected | TDD Verified |
| L01 review-due query | Same | Explicit sort was sent despite Backend prohibition | Sort omitted for review-due mode | TDD Verified |
| L05 response identity | Same | Missing updated Collection was accepted | Response rejected | TDD Verified |
| Scope-keyed late result | `library_scope_provider_test.dart` | Provider import absent | New-scope result remained separate from old late result | TDD Verified |
| Local route guard | `local_auth_route_guard_test.dart` | Signed-out Library route returned no redirect | Redirect to Login/session gate | TDD Verified |
| Runtime visual data | `library_runtime_widget_test.dart` | Runtime view seam absent | Backend text, neutral placeholder and disabled audio rendered | TDD Verified |
| Saved detail/membership control | `local_vocabulary_detail_page_test.dart` | Detail content absent | V06 content and explicit Collection action rendered | TDD Verified |
| Error categories | `library_error_message_test.dart` | Mapping absent | Unknown, version, context and network messages passed | TDD Verified |
| Malformed mutation outcome | Same | Mutation-specific message seam absent | Malformed success payload and invalid response are disclosed as unknown; no write replay | TDD Verified |
| Runtime notification/Quiz data isolation | `library_runtime_widget_test.dart` | Preview `NotificationBell` and static `10 câu` rendered in local mode | Neutral bell and unavailable Quiz marker; Preview branch unchanged | TDD Verified |
| JA/KO Environment label | `library_runtime_widget_test.dart` | JA runtime header displayed English | JA label mapped from active Environment | TDD Verified |
| V07 DTO field boundary | `library_remote_repository_test.dart` | Unsupported `partOfSpeech` edit reached transport | Field rejected before transport | TDD Verified |
| Community 320px/200% Preview test reachability | `join_study_group_page_test.dart` | Whole-file and full-matrix runs missed QR button tap and later field lookup failed; isolated case passed | Test scrolls QR button into view before tap; whole file 13/13 | Test-only correction; Community source/UI unchanged |

Other adapter assertions and UI callbacks added after the initial slice are Test-after, not retroactively RED–GREEN. The renderer and mapper tests use `http.MockClient` and synthetic IDs. No Cloud call, secret or real user data was used.

**Verification checkpoint:** `flutter analyze` passed with zero issues and final default `flutter test` passed **117/117**. An earlier Android local-API debug APK built successfully before the last mutation-outcome guard; final build is recorded below. The Library-only Preview suite passed 22/22 before those runtime-only changes. Preview matrix failures were retained: first 341 pass/1 fail, then 342 pass/2 fail after the deliberate JA RED, then 343 pass/1 fail after the new runtime-isolation RED. The Community failure was reproduced in its whole-file suite and corrected in the test only, without a Community source edit. Final Preview matrix result is recorded below.

**Final verification:** `dart format` completed; `flutter analyze` **0 issues**; default `flutter test` **117/117**; official Preview matrix `flutter test test/features test/responsive_design_audit_test.dart --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` **347/347**; `flutter build apk --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1` **Pass**. Host `/api/v1/health/live` and `/health/ready` returned 200. `127.0.0.1:7555` remained attached; ADB reverse `tcp:3000` existed and a device-side TCP probe to the local Backend returned exit code 0. These prove connectivity, build and mocked-contract behavior; authenticated D3 Android API behavior and populated data were not exercised in this turn. `git diff --cached --name-only` remained empty. No Backend, Cloud or Flutter production configuration was changed.

The historical combined Preview command produced seven failures in D1/D2 local router tests because Preview mode disables the local Identity runtime by design. The [test runbook](TEST_EXECUTION.md) now states the correct two-matrix gate. Those mode-conflict failures and the Community Preview tap failures above remain recorded; the final accepted matrices were rerun after the test-only reachability correction and after all D3 source changes.

## Visual check

`build/screenshots/d3_preview_library_after.png` captures the EN Library Preview on `127.0.0.1:7555` (SM A546E), Android debug, 720×1280 physical / 360×640 logical, font scale 1.0, after D3. It shows the preexisting header, two shortcut cards, search, filter chips, Collection cards, recent word cards and bottom navigation with fixture data. The older `stage91_library_en_final.png` baseline has a different raster size and historical header treatment; it is a structural reference only.

A deterministic **same-viewport Preview comparison** then rendered the pre-edit widget from `HEAD` and the D3 widget at 360×640 logical px with the same Light theme, Vietnamese locale and fixture data. After warming the asynchronous image asset cache, `build/screenshots/d3_library_before_360x640.png` and `d3_library_after_360x640.png` had **0 differing bytes of 921,600 raw RGBA bytes**. The first un-warmed capture differed only because the baseline image had not loaded; that trial is not counted as visual parity evidence. The one-off comparator and images live under ignored `FE/build/`, and `git check-ignore` confirmed they are not tracked. This proves parity for that one Preview viewport/state, not every responsive/runtime state. The 22 Library Preview widget tests passed, including 320/390/480 logical widths, 100%/200% text and keyboard conditions. A populated Android Backend Library view remains Pending Verification.

## Owner Android check

1. Keep Docker PostgreSQL and NestJS local healthy. Confirm host `http://127.0.0.1:3000/api/v1/health/live` and `/health/ready` return 200. Use the previously registered synthetic local adult account; do not paste credentials into logs or documentation.
2. Run `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`. In `FE/`, run `flutter run -d 127.0.0.1:7555 --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Leave `LINGOLENS_ENABLE_UI_PREVIEW` unset. Use the same explicit serial for all ADB actions.
3. Login, confirm active Environment, tap **Học tập**. Verify empty state truthfully if the dev Account has no saved Vocabulary. For a populated check, use only an owned item created by an approved local flow or existing approved synthetic seed; do not bypass provenance or Authentication.
4. Search by term/meaning, switch sort and status, open a Collection filter, paginate if more than 20 items exist. Confirm that switching Environment, logging out or losing session clears the old list and detail.
5. Create a Collection, rename it, open a saved item, add it to and remove it from that Collection; verify new count and contents after reload. Test stale version with two clients only if safe synthetic records are available. An uncertain mutation result requires read-only reconciliation, not an automatic second write.
6. Record device, build command, Account test alias (no credential), Environment language, expected/actual data and screenshots without token or sensitive content. Remove the reverse mapping with `adb -s 127.0.0.1:7555 reverse --remove tcp:3000` when done.

## Gates and D4 handoff

Android authenticated Library/Collection runtime, populated data, secure storage lifecycle and iOS remain Pending Verification. D1 registration I01/I03–I05 and policy publication remain Blocked. V07 review UI, Camera recognition/generation, pronunciation audio, V08/L07 deletion and operations outside the 30-route handoff remain Conditional/Blocked as previously recorded. QG-01 Notification Preferences timeout is Accepted Risk for Scoped Local Development; reopen on recurrence. B3/B8, Manual Verification, real AI, production Community/delivery and other production obligations remain open. D4 has not begun.
