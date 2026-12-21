# D9A — V09/V10 local fixture pronunciation integration

**Date:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified; Owner Review Gate. D8 remains Owner Accepted — Scoped Android Local Verified only for behavior actually exercised. D9 follows the approved D6 order. Profile/Identity/Settings is D10; M03 is skipped. This increment adds exactly V09/V10 to the local handoff. No Backend application source, migration, Cloud service, billing, Git index or real voice fixture was changed.

## Scope and contract

| Operation | Local Flutter behavior | Limit |
| --- | --- | --- |
| V09 `GET /api/v1/pronunciations` | Typed `itemId` or `draftId` plus exact `contentVersion`, opaque session and Environment context; validates four availability states, version and exact local playback reference. Existing Library word icon reads saved-item V09 and plays only `AVAILABLE` WAV from the guarded `/api/v1/pronunciations/audio` helper. | Draft target is adapter-only. Saved Detail and Vocabulary Result controls are unchanged. Helper is not an extra B6 business operation. |
| V10 `POST /api/v1/pronunciation-requests` | Existing Library icon at `UNAVAILABLE` opens an explicit minimal Dialog; confirmation sends one V10. Checks 202 and exact V09 `Location`; up to ten read-only V09 status checks follow, two seconds apart. | No automatic second V10 or mutation retry. `FAILED`, `PROCESSING`, missing evidence and stale scope keep playback disabled. Unknown V10 outcome hard-stops. |

The original C7.2 30 operations, D7 ten operations and D9A two operations form a **42-operation scoped local ceiling**, not 42 integrated screens or production APIs. [D9A OpenAPI overlay](PHASE_D9A_LOCAL_OPENAPI_OVERLAY.json) and `node FE/scripts/check-d9a-local-api-contract.cjs` cover V09/V10 separately from historical 30/30 and D7 10/10 checkers. B6 accepts exactly one target ID, current content version, and original session for a draft. Backend's default `FixtureTtsAdapter` map is empty. No WAV was registered or synthesized; V10 can therefore reach `FAILED` without producing audio. No fake tone or Preview data is used to claim pronunciation.

## Changed seams

- `lib/core/networking/backend_api_client.dart`: guarded binary WAV read through D0 session/context transport; 200, MIME, RIFF/WAVE and 44–1,000,000 byte checks; problem/error mapping does not retain payload or token.
- `lib/features/vocabulary/domain/pronunciation_repository.dart`, `data/pronunciation_remote_repository.dart`: exact DTO and playback URL validation for item/draft.
- `presentation/pronunciation_flow.dart`, `pronunciation_providers.dart`: original scope, bounded status reads, user-initiated V10 only, late-response invalidation. A changed Account, session, Environment, context or content version disposes the old flow.
- `data/local_pronunciation_playback.dart`: `audioplayers` 6.8.1 plays authenticated in-memory WAV bytes and serializes play/stop/dispose. This is the only new package; no direct provider URL is opened. Android playback was not exercised because no approved fixture exists. iOS actual playback and media retention are Pending.
- `pages/local_library_page.dart` and `vocabulary_library_page.dart`: saved-item V09 status binds to the existing icon. `UNAVAILABLE` enables the approved V10 Dialog; `AVAILABLE` enables play; `PROCESSING`/`FAILED`/error disable. Preview keeps its original preview-only pending action. The Dialog's three strings are in `app_vi.arb`; no Theme, shared component, layout or static screen copy changed.

## RED–GREEN and verification

| Behavior | RED observed before implementation | GREEN |
| --- | --- | --- |
| D0 binary WAV auth/context/validation | Focused transport test could not compile: `sendAudio` missing | 15/15 D0 transport tests pass after implementation |
| V09/V10 DTO, target/version and 202 Location | Focused repository test could not compile: pronunciation repository missing | 3/3 repository tests pass |
| One explicit V10, bounded reads, unknown outcome and stale result | Focused flow test could not compile: `PronunciationFlow` missing | 3/3 flow tests pass |
| Existing Library icon follows actual availability | Widget test could not compile: runtime audio fields/callback missing | 5/5 Library widget tests pass |

`dart format` completed; `flutter analyze` reported no issues. Default `flutter test --reporter compact` passed **178/178**. The 14 Preview-conditional test files selected by `rg -l 'LINGOLENS_ENABLE_UI_PREVIEW' test -g '*.dart'` passed **338/338** with the Preview define. Running that define across the *whole* tree yielded **465 pass / 6 fail**, reproducing the already documented D8 local-router guard incompatibility; it is not a whole-suite Preview Pass and no test was skipped to obtain the selected-file result. Android `flutter build apk --debug` built `build/app/outputs/flutter-apk/app-debug.apk`. `node FE/scripts/check-d9a-local-api-contract.cjs` passed **2/2** against B6, guarded Backend routes, DTO/Location, Flutter paths and OpenAPI. Backend application source was unchanged, so no new Backend regression claim is made.

## Visual regression

The before page was loaded from `HEAD:FE/lib/features/vocabulary/presentation/pages/vocabulary_library_page.dart` into a temporary test-only source, then the current page was rendered in the same widget test. Both used Preview EN data, Vietnamese locale, default Theme, a **412×915** logical viewport and pixel ratio 1. PNG bytes were identical: both SHA-256 `50ACB70CD0E3932885E67423AB3C043A9B328DF1A52590D93A8CBB74482255FF`. Ignored local artifacts: `BE/be-db/.temp/d9a-visual/before-preview.png` and `after-preview.png`. The temporary source/test were removed after the successful 1/1 comparison. The runtime Library widget test verifies the one approved visual state difference: an existing audio icon can become enabled based on V09. The confirmation Dialog is the other approved exception. Same-state Android visual and playback checks remain Pending Owner verification.

## Owner Android checklist

1. Keep Gemini pilot `off/false`; start the existing PostgreSQL and Backend local stack with the [Backend runbook](PHASE_C7_4_BACKEND_LOCAL_RUNBOOK.md). Check `http://127.0.0.1:3000/api/v1/health/ready` locally. Do not run a second Backend process on port 3000.
2. For the already authorized Android device, run `adb connect 127.0.0.1:7555` then `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`.
3. From `FE`, run `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Keep `LINGOLENS_ENABLE_UI_PREVIEW` unset. Use only the Owner-approved local synthetic Account.
4. Open Library in an Environment with a saved word. Initial V09 should return `UNAVAILABLE` with the default empty fixture map. Tap its existing audio icon: confirm the minimal Dialog appears; **Hủy** must send no V10. If you choose **Xác nhận**, exactly one request should be sent, then the icon should be disabled during PROCESSING and after the expected fixture failure. There must be no sound, Cloud request or automatic retry. Test Account/Environment switch and logout: prior audio state must not appear in the new scope.
5. To verify actual `AVAILABLE` playback later, first approve the exact rights-cleared WAV source and registration procedure in [offline fixture research](PHASE_D9A_OFFLINE_TTS_FIXTURE_RESEARCH.md); then perform a separate Android check. Do not treat an empty/default fixture as a playback test.

Do not log or share Account credential, token, raw audio or private response payload. When finished, `adb -s 127.0.0.1:7555 reverse --remove tcp:3000` removes the device binding.

## Open gates

Android playback, fixture rights, pronunciation quality, iOS media lifecycle and all real TTS/provider retention are Pending or Deferred. V08/L07/E05/P04/P05 require separate decisions; E05 production media deadline proof remains Blocked. B3/B7/B8, D07, QG-01, V07 collision review, Manual Verification and production gates remain unchanged. Do not start D9B, D10 or Phase D Final Quality Gate from this evidence alone.
