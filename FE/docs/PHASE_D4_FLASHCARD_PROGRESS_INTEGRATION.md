# Phase D4 — Flashcard and Progress local integration

**Checked:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified; D4 Owner Review Pending. D3 is Owner Accepted — Scoped Local Verified; its Android Library/Collection Manual Verification remains Pending. B3/B8, QG-01 Accepted Risk, AI/TTS and production gates remain open.

## Contract and UI scope

The selected C7.2/C7.3 handoff includes S01/S02/S02a/S03–S07 and P01/P02 for local Flashcard. Quiz and the extra HTTP resume helper are outside this handoff. S01 uses `FLASHCARD`, Account-owned active Environment/context and one cryptographically generated intent key. S02 and S02a supply server-authorized question faces; S03 supplies accepted Assessment identity and Progress. Flutter does not calculate credit. S04 pause is sent when leaving an active session; S05 completes only after all valid questions have accepted assessments. S06 abandon and S07 redacted practice-history have strict adapter seams; no unapproved History UI or resume route is opened.

The pre-edit Flashcard widget SHA-256 was `52AC650F5A21A5BBF5F384506AFC2EEAA7208EA80AACFD4CF0C7F81BB31A2E33`. The pre-edit local Home file SHA-256 was `58477ED5443B7200A1BC6AA6F43337B08FE27810F3742BCE01EF19ECB65760D8`. `MASTER.md` §7.8 is the approved Flashcard visual baseline; no page override exists. Owner approved two narrow runtime exceptions: hide unavailable front-side pronunciation/part-of-speech until the Backend provides data, and show a minimal completion notice in the existing Flashcard composition. Preview continues to use its original fixture fields and interactions. No Theme, Design System token or shared visual component changed.

| Operation | D4 handling | Readiness |
| --- | --- | --- |
| S01 | Library Flashcard shortcut starts ALL or selected Collection; exact context and intent key | Local runtime, automated verified; Android authenticated Pending |
| S02 | Read-only reconciliation after uncertain write; verifies original Environment/session | Local adapter/controller |
| S02a | Exact question/version reveal before any back text or rating | Local runtime, automated verified |
| S03 | One guarded rating; fresh S02 confirms accepted status; Backend credit only; no automatic write retry | Local runtime, automated verified |
| S04/S05 | Pause on close; complete after all valid questions answered; minimal server count notice | Local runtime, automated verified |
| S06 | Versioned abandon adapter | No UI action in D4 |
| S07 | Scoped redacted history/cursor adapter | No approved History screen in D4 |
| P01/P02 | Re-read accepted Progress in original context; Home and Library use Backend values | Local runtime, automated verified |

The Home review button and its static Pending copy stay as the D2 baseline; the approved D4 entry point is Library's existing Flashcard shortcut. A selected Collection filter becomes S01 `sourceKind:COLLECTION`. The existing Review button is not silently redefined. The Preview result/completion screen design does not exist; Owner approved only the minimal count notice. A paused session cannot be resumed from the app because the extra resume endpoint is outside B6/C7.2 handoff; starting another session is a distinct new intent. Audio stays disabled in local runtime.

## Implementation and safety

- `features/flashcard/domain/study_repository.dart` defines server facts and the Study interface. `data/study_remote_repository.dart` validates IDs, source, question secrecy, versions, result/progress shapes, S07 redaction and cursor page bounds. It never logs raw payload or session token.
- `presentation/study_flow.dart` serializes an in-memory intent, ignores late response after scope loss, requires S02a before S03, prevents duplicate rating, and halts writes on an error. A read-only S02 reconciliation clears an unknown outcome only when a changed server status proves the write happened; no write is replayed. S01 with lost response remains unresolved because no approved lookup by intent key exists.
- `presentation/pages/local_study_page.dart` uses the D1/D2/D3 Account/session/Environment/context scope, creates a new local-only Flow, refreshes P01/P02 and invalidates scoped Library reads after accepted assessment, and invalidates D1 session on 401. Error and completion messages use the existing scaffold/snackbar pattern. The route is debug local API only and protected by `local_auth_route_guard.dart`.
- `flashcard_page.dart` uses one display-only model for Preview and runtime, preserving the original composition. Runtime starts with front only; back/example/reading arrive only after S02a. JA/KO badges reflect the active Environment. The runtime never draws Preview fixtures on Backend failure.
- `learning_scope_controller.dart` adds a scoped `refreshProgress()` read that preserves the active Environment while P01/P02 load and discards late results after a context change.

**Files changed in D4:** new Study Domain/Data/Presentation files above and focused tests under `test/features/flashcard/`; edits to `app/router/app_router.dart`, `local_auth_route_guard.dart`, `learning_environment/presentation/learning_scope_controller.dart`, `vocabulary/presentation/pages/local_library_page.dart`, `flashcard/presentation/pages/flashcard_page.dart`, `l10n/app_vi.arb` and generated localization, and the corresponding tests. Architecture, Project Map and Roadmap carry the handoff overlay. No Backend source or migration changed.

## TDD and verification

| Behavior | Test | RED evidence | GREEN evidence | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| S01 secrecy, exact S02a identity, S03 version, S04–S06 paths | `study_remote_repository_test.dart` | Study adapter/domain imports absent; focused test failed to compile | Focused adapter suite passed | Formatting only | TDD Verified |
| S01 Collection provenance | same | Wrong returned source was accepted | Mismatch rejected | None | TDD Verified |
| S02 invalid/redacted question | same | Mapper rejected valid redacted question | Scoped redacted question accepted with no content | None | TDD Verified |
| S07 redacted history | same | `history` method absent | Scoped page mapped without deleted content | None | TDD Verified |
| No double assessment; stale reveal; unknown write stop | `study_flow_test.dart` | Flow interface absent | Flow suite passed | Formatting only | TDD Verified |
| Known version conflict versus unknown outcome | same | Known 409 was labeled unknown | Known failure remains blocked but accurately classified | None | TDD Verified |
| Read-only reconciliation | same | `reconcile` method absent | Unknown clears only after accepted server status | None | TDD Verified |
| P01/P02 refresh after accepted Study | `learning_scope_controller_test.dart` | `refreshProgress` absent | Backend totals updated without context switch | None | TDD Verified |
| Protected local Flashcard route | `local_auth_route_guard_test.dart` | Signed-out Study path passed guard | Signed-out/stale scope denied | None | TDD Verified |
| Runtime front secrecy/JA badge | `flashcard_runtime_widget_test.dart` | JA badge claimed English | Correct active language badge; front/back controls passed | None | Mixed: JA TDD Verified; reveal widget Test-after |

**Final gate:** After the S07 addition, `dart format` completed, `flutter analyze` had zero issues, default `flutter test` passed **133/133**, official Preview matrix `flutter test test/features test/responsive_design_audit_test.dart --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` passed **363/363**, and Android local API debug APK build **Pass**. Host `/api/v1/health/live` and `/health/ready` returned 200; `127.0.0.1:7555` was attached, ADB reverse `tcp:3000` existed and the device TCP probe returned 0. Authenticated Android D4 study was not performed in this increment.

**Visual regression:** An ignored comparator rendered the original Flashcard widget from `HEAD` and current D4 widget with the same EN Preview fixture, Vietnamese locale, Light Theme and 360×800 logical viewport. Front and back each had **0 differing raw RGBA bytes out of 1,152,000**. Ignored screenshots: `FE/build/screenshots/d4_flashcard_{before,after}_{front,back}.png`. The Flutter test raster uses placeholder glyphs for text; this comparison proves structural/pixel parity inside that renderer, not Android font appearance or all runtime states. Runtime changes are limited to data-bound unavailable fields and Owner-approved count notice. `git check-ignore` confirmed image and comparator paths excluded from Git.

## Owner Android manual checklist

1. Keep local NestJS/PostgreSQL healthy; confirm `/api/v1/health/live` and `/health/ready` return 200. Use the approved synthetic adult test Account and owned saved Vocabulary. Do not record credential/token.
2. Run `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`, then in `FE/` run `flutter run -d 127.0.0.1:7555 --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Leave `LINGOLENS_ENABLE_UI_PREVIEW` unset.
3. Login, select the intended Environment, open **Học tập → Flashcard**. Before tapping, check only the front is visible. Tap once and check back/example comes from Backend. Rate once, move between cards, and verify the final notice count after accepted completion. Repeated taps must not add XP twice.
4. Return to Home/Library and compare Goal, XP, Streak, due count and Vocabulary status with Backend P01/P02/L01. Switch Environment or logout, then confirm old cards and totals disappear. Repeat using a selected Collection; check it contains only owned saved items.
5. Close an incomplete session: it pauses; app resume remains unavailable under the B6 gate. For a network or uncertain outcome, observe the error, use **Kiểm tra lại** for read-only S02 reconciliation, and do not repeat a write blindly. Record expected/actual state, screen, device and time without private payload. iOS remains Pending Verification.

## Gates

Manual Android Study, populated Progress and iOS verification remain Pending. The extra resume route, History UI, Home review CTA, Quiz, audio/TTS, Camera AI and production services remain outside D4 or under their existing gates. QG-01 stays Accepted Risk for Scoped Local Development. B3/B8, production Authentication, real AI, Manual Verification and all prior Deferred obligations stay open. D5 has not begun.
