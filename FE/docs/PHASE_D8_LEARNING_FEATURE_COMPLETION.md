# D8 — Learning Feature Completion

**Owner Android acceptance, 2026-12-20:** The Owner reports that the D8 functions exercised on Android worked and accepts D8 as **Owner Accepted — Scoped Android Local Verified for the actually tested scope**. The report does not enumerate every checklist item below; unreported cases remain Pending. The V07 colliding-edit branch remains Blocked, and conditional Quiz quality, B3/B7/B8, QG-01 and production gates are unchanged. The earlier automated checkpoint and its limits remain historical evidence below.

**Checkpoint:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified, with limited developer Android smoke. **Owner Review Gate:** pending. Owner Manual Verification for D8 remains Pending; D9 and Phase D Final Quality Gate have not started. D7 is Owner Accepted — Scoped Android Local Verified only for behavior the Owner actually exercised; unreported D7 cases remain Pending.

## Scope and Owner decisions

The Owner moved Camera → Draft → Save into D7 and approved the remaining learning slice for D8. The 107-operation B6 catalog and scoped 40-route ceiling (30 C7.2 + ten D7 fixture routes) do not change. Quiz uses an already selected Study route in a newly approved **conditional synthetic-data-only mode**. Historical C7.3 OpenAPI and its 30/30 checker cover route signatures, but not the D8 Quiz mode payload; Flutter mocked-transport tests cover that payload. The D7 checker still covers only its ten fixture operations.

| ID | Method/path under `/api/v1` | D8 binding and limit |
| --- | --- | --- |
| V07 | PATCH `/vocabulary-items/{itemId}` | Saved-word edit Dialog, original scope, strong `If-Match`; non-colliding edits only. Collision review remains Blocked because candidate IDs/versions are absent. |
| S02 | GET `/study-sessions/{studySessionId}` | Session detail/reconciliation for Flashcard and Quiz. No separate detail screen. |
| S06 | DELETE `/study-sessions/{studySessionId}` | Explicit Quiz abandon; Flashcard typed adapter only. S06 is not session detail. |
| S07 | GET `/environments/{environmentId}/practice-history` | Scoped, redacted History screen with signed cursor from Home Progress. |
| S01/S02/S03/S05 | Existing Study paths | Conditional local Quiz start/read/assess/complete for approved synthetic data only; D07 distractor quality and production Pending. |

The Owner approved a minimal edit Dialog, minimal History and Quiz screens reusing Design System, and a History action in the Home Progress title row. The Library Quiz shortcut becomes available only in local runtime; Preview remains independent. Study resume remains outside B6/handoff. Backend alone scores Quiz and awards XP, Goal and Progress credit.

## Implementation

- V07 sends only changed term/meaning/example fields with the V06 ETag, current Account/session/Environment/context and an empty reviewed-candidate set. Backend rejects collisions with `DUPLICATE_REVIEW_REQUIRED`; Flutter shows that blocked condition instead of choosing for the user. Accepted edits invalidate Library/detail and refresh Backend P01/P02. Late responses cannot overwrite a changed scope.
- S07 retains Backend assessment ID, mode and accepted time for cursor deduplication. The screen shows redacted history metadata without old vocabulary text or internal IDs. Original scope is checked before every page is applied.
- Quiz S01 sends `mode: QUIZ`, an all-items or Collection source, and an idempotency key. S02 validation requires two to four unique frozen options and rejects answer keys on unanswered questions. S03 sends one option ID and expected version; only Backend response and subsequent S02 may disclose the answer. A duplicate tap cannot send a second S03. After accepted answers, S05 completes; S06 cancels explicitly. Unknown mutation outcomes halt input and offer read-only S02 reconciliation, without automatic mutation retry. Accepted assessment refreshes Library and P01/P02; Flutter never computes credit.
- Existing D0 transport, D1 session, D2 Environment context and D3/D4 repositories remain the shared boundaries. Backend application, schema and migrations were not changed. Gemini pilot is `off/false`; CameraModule still binds fixture detection.

## TDD and regression evidence

Focused RED tests preceded implementation of the listed behaviors; the focused pattern was `flutter test <test-file> --reporter expanded`, followed by GREEN on the same file. Environment/setup errors were not counted as RED. The full default suite was rerun after the last source change.

| Behavior | Test seam | Observed RED | GREEN / status |
| --- | --- | --- | --- |
| V07 changed fields and edit Dialog | `saved_vocabulary_edit_test.dart`, `local_vocabulary_detail_page_test.dart` | Missing builder/callback/Dialog | Focused tests pass; TDD Verified |
| V07 collision message | `library_error_message_test.dart` | Mapping omitted blocked collision | Focused test passes; TDD Verified |
| S07 metadata, cursor, stale scope | `study_remote_repository_test.dart`, `study_history_flow_test.dart` | Missing metadata/flow | Focused tests pass; TDD Verified |
| S07 redaction, route and Home action | `study_history_page_test.dart`, `local_auth_route_guard_test.dart`, `learning_scope_controller_test.dart` | Missing page/action/guard | Focused tests pass; TDD Verified |
| Quiz secrecy, one answer intent, stale scope and entry | `study_remote_repository_test.dart`, `quiz_flow_test.dart`, `quiz_page_test.dart`, `library_runtime_widget_test.dart` | Missing Quiz methods/flow/page/callback | Focused tests pass; TDD Verified |

V07 positive HTTP mapping, answered S02 projection and Quiz S06 cancellation assertions were **Test-after**. An existing small-height Home test failed after the first History placement; moving the action into the existing Progress title row made that same test GREEN. No timeout, sleep, fake result or Backend change was used to make it pass. Refactor was not required beyond this placement correction.

| Check | Result | Limit |
| --- | --- | --- |
| `dart format` changed Dart files; `flutter analyze` | Completed; no analyzer issues | Static check |
| `flutter test --reporter expanded` | **169/169 pass** | Default, non-Preview suite |
| Preview-conditional test files found by `rg -l 'LINGOLENS_ENABLE_UI_PREVIEW' test -g '*.dart'`, run with `--dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` | **338/338 pass** | Global Preview define on the whole suite yielded six local-route-guard assertion failures in `local_identity_router_test.dart`; it is not a whole-suite Preview Pass |
| Android debug build with `LINGOLENS_ENABLE_LOCAL_API=true` and loopback URL | Pass, `app-debug.apk` | Debug only |
| Backend `npm run contract:local`, `npm run contract:d7` | **30/30**, **10/10** | Route/schema scopes above; D8 Quiz payload checked by Flutter mocked transport |
| `GET /api/v1/health/ready` | `status: ready` | Backend/PostgreSQL readiness only |
| Android developer smoke on `127.0.0.1:7555`, ADB reverse | Synthetic ZH session restored; six-question Quiz rendered with no answer-key indicator; S06 cancel returned Library; History empty state rendered | No Android S03, XP sync, V07 edit or completed Quiz exercised |

The local flags were checked without exposing secrets: `GEMINI_PILOT_MODE=off`, `GEMINI_PILOT_OWNER_APPROVED=false`, local D7 fixture path configured, CameraModule uses `FixtureObjectDetectionAdapter`. No Cloud AI/TTS or paid provider was called.

## Visual regression

[Capture harness](../artifacts/d8_visual/capture_test.dart) rendered before/after at logical **360×800**, light AppTheme, Vietnamese locale and identical deterministic EN data. The Flutter test renderer substitutes fonts, so these captures establish controlled widget raster parity only. Android captures used the same `127.0.0.1:7555` device at 720×1280 pixels, light Theme, ZH Environment, six synthetic items, one Collection and 0/10 Goal; status-bar time differs.

| Surface | Before | After | Comparison |
| --- | --- | --- | --- |
| Flashcard front | [PNG](../artifacts/d8_visual/d8_visual/before/flashcard_front_en.png) | [PNG](../artifacts/d8_visual/d8_visual/after/flashcard_front_en.png) | Byte-identical SHA-256 |
| Flashcard back | [PNG](../artifacts/d8_visual/d8_visual/before/flashcard_back_en.png) | [PNG](../artifacts/d8_visual/d8_visual/after/flashcard_back_en.png) | Byte-identical SHA-256 |
| Saved Vocabulary Detail | [PNG](../artifacts/d8_visual/d8_visual/before/vocabulary_detail_en.png) | [PNG](../artifacts/d8_visual/d8_visual/after/vocabulary_detail_en.png) | Only approved Edit action differs |
| Home Progress | [before](../artifacts/d8_visual/android_home_before.png) | [after](../artifacts/d8_visual/android_home_after.png) | Only approved History icon and status-bar time differ |
| Library Quiz shortcut | [before](../artifacts/d8_visual/android_library_before.png) | [after](../artifacts/d8_visual/android_library_after.png) | Local availability badge changes; existing layout remains |
| New approved screens | — | [Quiz](../artifacts/d8_visual/android_quiz_local.png), [History](../artifacts/d8_visual/android_history_local.png) | Minimal surfaces; no prior runtime screen for pixel parity |

The edit Dialog, answer/completion states, 200% text scaling and every language/device have only the widget/adapter checks listed above. Android Owner visual and behavior checks remain Pending. Approved D7 UI exceptions and Preview presentation are unchanged.

## Owner Android checklist

Use only the approved synthetic Account and local EN/ZH/JA/KO seed. Keep one Backend process on loopback port 3000. In `BE/be-db`, run `npm run start:dev` only if no instance is already listening; confirm `http://127.0.0.1:3000/api/v1/health/ready`. Do not paste credentials, tokens, raw payloads or personal images into evidence. From `FE`:

```powershell
adb connect 127.0.0.1:7555
adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000
flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1
```

Leave `LINGOLENS_ENABLE_UI_PREVIEW` unset. Record Pass/Fail/Pending per item:

1. Edit a saved item to non-colliding text; confirm accepted version/content in Detail and Library. A collision must show the blocked message and preserve the old item. Confirm pending Study questions follow Backend content-version rules.
2. Open **Lịch sử học tập** from Home Progress; check Account/Environment isolation, order, pagination and redacted entries without deleted vocabulary text. Empty history should display its empty state.
3. Open Quiz from Library for all items and one Collection. Check two to four options, no answer disclosure before selection, one accepted choice per question, Backend result after S03, navigation, S05 completion and P01/P02/Library refresh. Repeated taps must not add credit.
4. Start another Quiz and cancel through confirmation; expect S06 abandon and no new credit. On unknown/network outcome, use read-only reconciliation rather than another answer intent.
5. Switch Environment/Account or log out with pending work; old Library, Quiz and History state must not appear in the new scope. A Backend error must never fall back to Preview.

This checklist requests Owner verification; it is not a Manual Verification Pass claim.

## Gates

**Blocked:** V07 collision review until Backend supplies candidate IDs/versions and a separately approved contract/UI; existing registration, production deletion and other B3/B8 routes. **Conditional:** synthetic local Quiz mode only; D07 multilingual distractor quality and production acceptance Pending. **Deferred/Pending:** Owner Android D8 checks, Study resume, Cloud AI/TTS, provider retention, QG-01 accepted-risk monitoring and production obligations. Reopen QG-01 if a timeout recurs with new evidence.

Stop at D8 Owner Review Gate. D9 and Phase D Final Quality Gate need separate authorization.
