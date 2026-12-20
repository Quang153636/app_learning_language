# D7 — Camera → Vocabulary Draft → Save, local fixture lane

**Owner Android acceptance, 2026-12-20:** The Owner reports that the D7 functions they exercised on Android worked and accepts D7 as **Owner Accepted — Scoped Android Local Verified for the actually tested scope**. The Owner did not provide a per-step Pass list for the checklist below; unreported cases remain Pending. This acceptance does not verify real object detection, production AI, cross-Account/Environment cases not individually confirmed, or any B3/B7/B8/QG-01 production gate. The earlier Conditional Pass checkpoint and its historical evidence remain below.

**Checkpoint:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified, at D7 Owner Review Gate; Android manual verification remains Pending. This is an internal development/debug lane, not user-facing Camera AI readiness, Detection Quality Verification or production AI integration. D7 replaces the proposed D7 learning slice with the proposed D8 Camera slice by explicit Owner decision. V07/S06/S07/Quiz move to a later decision; no scope is silently carried over.

## Owner-approved scope and gates

The Owner expanded the C7.2 local handoff by exactly **C01–C05/V01–V05** for a fixture-only debug flow, in addition to the original 22 learning + eight conditional Identity routes. B3/B8, QG-01, Camera historical failures, Gemini real inference, provider retention, AI quality, TTS production, registration policy, publication and Manual Verification remain open. The Gemini pilot stays `off/false`; CameraModule binds `FixtureObjectDetectionAdapter`. No Cloud AI/TTS, billing or paid fallback is used.

The Owner approved one separate C01 multipart flag `localFixturePurposeAccepted=true` only when `D7_LOCAL_AI_FIXTURE_MANIFEST` is configured for development/test. The local consent Dialog states that the image goes to Backend local and no Cloud. Cancel produces no C01 request. The original `cloudPurposeAccepted` remains a separate choice for any future Cloud lane. Local acceptance never implies Cloud acceptance.

## Operation coverage

| ID | Method and path under `/api/v1` | D7 status |
| --- | --- | --- |
| C01 | POST `/environments/{environmentId}/camera-requests` | Runtime: JPEG/PNG multipart, explicit local consent, idempotency key |
| C02 | GET `/camera-requests/{requestId}` | Runtime: polling/read reconciliation |
| C03 | POST `/camera-requests/{requestId}/detection-retries` | Runtime: explicit retry after definitive FAILED, never OUTCOME_UNKNOWN |
| C04 | DELETE `/camera-requests/{requestId}` | Runtime: explicit close/replace cleanup request; Backend TTL remains authoritative if cancellation fails |
| C05 | POST `/camera-requests/{requestId}/selections` | Runtime: exact candidate ID and expected version |
| V01 | POST `/camera-requests/{requestId}/candidates/{candidateId}/drafts` | Runtime: original selection provenance |
| V02 | GET `/vocabulary-drafts/{draftId}` | Runtime: generation status and content |
| V03 | PATCH `/vocabulary-drafts/{draftId}` | Runtime: minimal approved edit Dialog for term, meaning and examples |
| V04 | POST `/vocabulary-drafts/{draftId}/regenerations` | Typed adapter only; no UI action in approved D7 screen exception |
| V05 | POST `/vocabulary-drafts/{draftId}/save` | Runtime: explicit duplicate review, scoped idempotency key, save to Library |

All operations require the existing opaque session and active Environment context header; C01/V05 require an idempotency key. The baseline C7.3 OpenAPI artifact is historical for the prior 30-route handoff. This document is the D7 local contract overlay. No production route is opened by it.

## Fixture and data lifecycle

`BE/be-db/scripts/fixtures/d7-local-ai-fixture.json` registers the Owner-approved synthetic `01_single.jpg` by source SHA-256 and post-auto-orient SHA-256. The fixture loader validates the actual image and its canonical oriented digest before it can bind. Detection has stable `mug-1` instance identity and a normalized box. Vocabulary fixture content is supplied for EN/ZH/JA/KO and validated against the Backend content policy. An unregistered oriented digest fails with `DEVELOPMENT_FIXTURE_UNAVAILABLE`; no candidate is invented. C05 still uses the exact per-request public candidate UUID, while generation fixture lookup uses the original oriented image digest and stable instance key.

`FE/assets/images/d7_synthetic_fixture.jpg` is the matching approved synthetic image. `LINGOLENS_D7_DEBUG_SAMPLE=true` exposes a **debug-only** source choice: the fixed sample for end-to-end fixture testing, or device capture to verify upload and the clear unregistered-image error. The sample mode is disabled by `kDebugMode` in release. The capture source rejects unsupported files and images over 8 MiB, and removes the picker temporary file. The flow holds image bytes only in memory, evicts their Flutter image cache entry on exit/context invalidation, and delegates Backend media cleanup to the existing Camera TTL/worker. Camera image limits and 60-minute/1-hour/2-hour retention baseline are unchanged.

The flow captures original Account, Session, Environment and context version. It discards late replies after any of them changes, clears image bytes and exits the route. Unknown mutation outcomes stop further mutation without automatic replay. V05 uses the original source request and candidate IDs, Backend version and idempotency key; duplicates require an explicit Owner-visible choice. Save navigates to a fresh scoped Library read and requests Backend Progress refresh.

## Files changed by D7

Backend: `src/modules/camera/d7-fixtures.ts` and its spec; Camera controller/service/module and controller spec; Vocabulary generation port/worker/module and spec; AppConfig parser/spec; `scripts/fixtures/d7-local-ai-fixture.json`; `.env.example`. No Prisma schema or migration changed.

Flutter: `lib/features/camera/{domain,data,presentation}` and their tests; `lib/features/vocabulary/{domain,data}` draft client and tests; Camera/Vocabulary Result pages; local router/guard, Home and Library navigation, multipart transport, `pubspec.yaml`/`pubspec.lock`, and the approved synthetic sample asset. No Theme or Design System file changed. The ignored Backend `.env` received only the D7 manifest path; its existing secret value was not read or rewritten.

Documentation: this report, D6 107-row coverage overlay, Phase D Backend Handoff, Architecture, Project Map and Roadmap. Historical C7.3 OpenAPI and prior evidence remain intact.

## UI preservation and visual check

The existing Camera and Vocabulary Result composition, spacing, tokens, controls, route order and Preview fixture routes remain the baseline. Runtime branches replace the preview image with an actual capture or neutral surface, render boxes on the contained oriented image rectangle, hide absent confidence/part of speech, show only actual reading, and disable audio without an available playback source. The Owner approved the local consent/source Dialog and minimal V03/duplicate review Dialog. No screen or Theme was redesigned. The local Home AI Camera hero remains unavailable because real AI is still blocked; the bottom navigation Camera action opens the debug lane.

Preview widget/navigation comparison: before D7, existing preview tests passed; after D7, the four affected Camera/Vocabulary Preview suites pass **27/27** at their fixed viewport and responsive checks. One real candidate-selection regression was caught RED (four navigation assertions) and corrected GREEN **6/6**. Runtime view tests cover same-label candidate identities, no confidence/preview image leakage, KO content and disabled audio. A pixel-diff against a pre-change captured image was unavailable; Android owner visual review is Pending. Do not call this pixel-perfect verification.

## Verification and manual Android checklist

**Owner local startup observation, 2026-12-20 17:25:** The Owner's Nest watch output compiled with zero errors and initialized Camera/Vocabulary modules, then a second watcher failed to bind `127.0.0.1:3000` with `EADDRINUSE`. Read-only process inspection found two Backend watch processes; the existing watcher owned a healthy listener (ready HTTP 200). Only the newly started duplicate watcher was stopped; the listener and PostgreSQL were left running. Health confirms availability, but does not by itself prove the live process loaded D7 fixture configuration. The first approved synthetic-image manual flow remains Pending.

**Android connectivity observation, 2026-12-20 17:45:** The Owner's SM A546E showed the D1 `Chưa thể xác minh phiên` state. Backend `/health/ready` returned HTTP 200, while `adb -s 127.0.0.1:7555 reverse --list` was empty. The missing ADB reverse mapping was added as `tcp:3000 tcp:3000` and verified present. The Owner must tap **Thử kết nối lại**; session restoration and the D7 flow remain Manual Verification Pending until the visible outcome is reported. The Android frame-skip/resource warnings alone do not establish a D7 performance defect.

Automated checks at this checkpoint:

| Check | Actual result |
| --- | --- |
| Backend build, lint, Prisma validate | Pass |
| C7 local contract checker | Pass 30/30 historical handoff; D7 ten-route overlay verified via adapters/controller tests, not yet merged into that checker |
| Backend unit | Pass 73/73 |
| PostgreSQL integration, then HTTP E2E | Pass 150/150, then 28/28 with D7 manifest parsed as enabled; E2E reported a Jest worker force-exit warning after passing, so QG-01/open-handle risk remains monitored |
| Real approved fixture load | Pass one oriented image; EN/ZH/JA/KO content policy valid |
| Dart format, Flutter analyze, full default Flutter tests | Pass; 150/150 Flutter tests and no analyzer issues |
| Affected Camera/Vocabulary UI Preview suites | Pass 27/27 after correcting an observed candidate-selection regression |
| Android local-API debug APK with sample define | Pass build; device install, live camera flow and screenshot comparison Pending Owner Manual Verification |
| Local Backend health | `/health/live` and `/health/ready` both HTTP 200 at check time; process was not restarted after adding D7 fixture config |

Backend PostgreSQL integration and HTTP E2E use synthetic test data and fixture adapters. No automated test calls Cloud.

**Observed failed/intermediate checks retained:** the first affected Preview run was 23 pass / four fail because an immediate chip tap followed by Create used a stale callback selection; the unchanged navigation tests reproduced it and passed 27/27 after the fix. A whole-suite run with `LINGOLENS_ENABLE_UI_PREVIEW=true` was stopped at 129 pass / six fail because local-API router tests were incorrectly executed under Preview mode; the affected Preview suites were then run with the correct flag and all passed. The initial local `.env` append lacked a separating newline, so an earlier 150/150 integration and 28/28 E2E cycle did not exercise the D7 manifest; the line was separated without reading the secret and the complete sequential 150/150 + 28/28 cycle passed with `manifest_enabled=true`. These intermediate outcomes are not counted as final passes.

Local setup:

1. Confirm `GEMINI_PILOT_MODE=off` and `GEMINI_PILOT_OWNER_APPROVED=false` without exposing secrets. In ignored `BE/be-db/.env`, set `D7_LOCAL_AI_FIXTURE_MANIFEST=scripts/fixtures/d7-local-ai-fixture.json`. Stop the existing local Backend process in its own terminal, then start it from `BE/be-db` with `npm run start:dev` so it loads the new manifest. Confirm `http://127.0.0.1:3000/api/v1/health/ready` returns 200.
2. On the authorized Android device `127.0.0.1:7555`, run `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`.
3. From `FE`, run `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1 --dart-define=LINGOLENS_D7_DEBUG_SAMPLE=true`. Keep `LINGOLENS_ENABLE_UI_PREVIEW` unset.
4. With the approved synthetic local test Account and active EN/ZH/JA/KO Environment, tap the center Camera navigation action, then the existing **Chụp lại** control. Choose **Ảnh mẫu local**; cancel the consent Dialog and verify no request is sent, then repeat and confirm. Select the mug candidate, review the draft in the active language, optionally edit, and save. Verify the actual term appears in Library for only that Environment. Repeat in another Environment; expect its own language content and no cross-Environment leakage.
5. Repeat with **Chụp ảnh** of an approved non-sensitive synthetic subject. The upload may succeed, but the fixture must return a clear unregistered-image error and no fake candidate. Close to request cancellation/cleanup. Test logout or Environment switch while a request is pending; the old result must not populate the new scope.
6. If Backend is unavailable, a response is malformed, or a mutation outcome is unknown, record the visible error and stop mutation. Never retry an uncertain request. Redact account details, image contents and tokens from screenshots/logs.

Record Pass/Fail/Pending per step, device/build, viewport, Account alias, active Environment and non-sensitive correlation ID only. Manual Verification remains Pending until the Owner reports exact observed cases. No Android/iOS, real detection quality or production AI verdict follows from automated tests.

## TDD and limits

| Behavior | Seam | RED | GREEN | Status |
| --- | --- | --- | --- | --- |
| D7 fixture digest and four language map | Backend fixture loader | Assertion RED after stub, plus missing-file compile attempt excluded | Focused Jest 2/2, actual approved manifest content EN/ZH/JA/KO valid | TDD Verified for loader |
| Local consent separate from Cloud choice | Camera controller HTTP method | Assertion RED | Focused Jest 2/2 | TDD Verified |
| Camera/Vocabulary transport DTO and image source | FE repository/source seams | Assertion RED | Focused Flutter tests | TDD Verified |
| Original Account/Session/Environment/context | FE flow scope seam | Assertion RED after stub (expected false, got true) | Focused Flutter test 1/1 | TDD Verified |
| Immediate selected-candidate callback | Camera Preview navigation | Four existing assertions RED | Navigation tests 6/6 | Regression RED–GREEN |
| Runtime UI optional data and audio | Camera/Result widget | Test-after | Runtime view tests 2/2 | Test-after |

The runtime end-to-end flow remains **Android Manual Verification Pending**. V04 has a typed client but no approved regeneration UI. The preserved Camera flash toggle remains a Preview control; the external platform camera app controls actual device flash, so its D7 hardware behavior is unverified and any UI correction needs separate Owner approval. Production feature release remains blocked on B7/B8, real AI evidence, privacy and quality gates. This increment does not start the next D increment or Phase D Final Quality Gate.

## Android device capture diagnosis, 2026-12-20

The Owner selected **Chụp ảnh** on the device. The resulting Camera request had an oriented image digest different from the sole approved D7 synthetic sample. The request reached the local Backend and ended with zero candidates. This is the expected fixture limit: hardware capture verifies upload and the unregistered-image path, while **Ảnh mẫu local** is required to exercise detection, draft and save. The Camera image surface in the screenshot was gray; the captured bytes are no longer available after cancellation/cleanup, so this screenshot alone does not establish an image rendering defect.

A separate confirmed error-classification defect made this known fixture rejection appear as `PROVIDER_UNAVAILABLE`. At the public Camera read seam, a new PostgreSQL integration test failed RED (`expected DEVELOPMENT_FIXTURE_UNAVAILABLE`, `received PROVIDER_UNAVAILABLE`) and passed GREEN after the fixture adapter emitted a typed `DetectionProviderError`; the full Camera integration file passed 11/11. At the Flutter status-mapping seam, a new test failed RED with the raw code and passed GREEN with the approved dynamic Vietnamese explanation. Existing status wording for all other outcomes is preserved. Backend build, lint and unit 73/73 passed; Flutter analyze, full test 152/152 and local-API Android debug APK build passed after the final source change. Backend health was HTTP 200 and the device ADB reverse `tcp:3000 tcp:3000` was present. No Cloud inference was used. The status text is the only UI difference expected from this fix; a new on-device screenshot comparison is Pending Owner retest.

Manual Android retest remains **Pending**: restart/reload the updated local Backend and Flutter app; from the Camera source Dialog choose **Ảnh mẫu local**, confirm local processing, then select the mug candidate, review and save. A hardware capture should now show the explicit fixture message and no candidate. The test Account, active Environment, session, fixture manifest and debug sample build flag are still required. This does not verify real detection quality or production Camera.

The same device failure exposed a second local flow defect: the **Chụp lại** control treated every definitive FAILED result as a detection retry, including an unregistered fixture image that cannot succeed on retry. A focused Flutter test failed RED (expected a new capture choice; received retry) and passed GREEN after routing only `DEVELOPMENT_FIXTURE_UNAVAILABLE` back to the existing capture/source Dialog. Other known FAILED outcomes retain their explicit C03 retry path. This changes no layout or static copy. On-device verification of both fixes remains Pending.

## D7 Owner Review evidence completion, 2026-12-20

**Verdict remains Conditional Pass — Scoped Local Automated Verified.** This checkpoint adds visual, contract and Jest diagnostics. It does not convert Android Manual Verification, Detection Quality or real AI to Verified.

### Controlled visual regression

The before source is D6 commit `3639b57` (`HEAD^` of D7); the after source is D7 commit `a1d5dc9`. Both were rendered by the same [capture harness](../artifacts/d7_visual/capture_test.dart) at logical **360×800**, device scale 2, `AppTheme.light`, Vietnamese locale and the same EN Preview fixtures. The test runner produced 360×800 PNG files. The Camera image asset was warmed before capture. No Backend or Cloud call was involved.

| Screen/state and data | Before | After | PNG comparison |
| --- | --- | --- | --- |
| Camera EN, Cup selected, three Preview objects | [before](../artifacts/d7_visual/before_camera_en.png) | [after](../artifacts/d7_visual/after_camera_en.png) | Byte-identical SHA-256 `AE3259DF90841855B5F252AE6047C8F17E07C31F42F2361A512EB4E9F854221B` |
| Detection EN, Laptop selected, same image and objects | [before](../artifacts/d7_visual/before_detection_laptop_en.png) | [after](../artifacts/d7_visual/after_detection_laptop_en.png) | Byte-identical SHA-256 `DAD78A534BBA49656751B0728D980EA27010319D75E2C4E87720AB5B9849FF09` |
| Vocabulary Result EN, Cup Preview content | [before](../artifacts/d7_visual/before_vocabulary_result_en.png) | [after](../artifacts/d7_visual/after_vocabulary_result_en.png) | Byte-identical SHA-256 `8B9F05F12F19686825639FC3A4866959E15567CAABEB070E5E363DDC02873D1A` |

The two three-state capture runs each passed 2/2. This closes the earlier missing Preview pixel comparison at this controlled viewport; it does not close Android visual review. Source review from D6 to D7 found no Theme or Design System file change. The runtime branches introduce only the Owner-approved local source/consent Dialogs, data-bound oriented image and candidate boxes, absent-confidence/optional-field handling, disabled audio, minimal draft edit/duplicate Dialogs and the dynamic fixture error text. Camera/Detection/Result Preview compositions stayed identical in the controlled raster check. The Flutter test renderer displays placeholder glyph boxes for some text, so these PNGs establish widget raster parity under this harness, not Android font fidelity or real runtime content parity. The Android fixture flow and its visual review remain **Manual Verification Pending**.

### D7 OpenAPI and contract check

The historical [C7.3 OpenAPI](PHASE_C7_3_LOCAL_OPENAPI.json) and `npm run contract:local` still cover **30/30** original operations only. The separate [D7 OpenAPI overlay](PHASE_D7_LOCAL_OPENAPI_OVERLAY.json) contains exactly **C01–C05/V01–V05**; `npm run contract:d7` passed **10/10**. The new checker compares each operation ID/method/path with B6, Backend controller decorator, opaque-session guard, context header, local success status, Flutter path and OpenAPI request/response shape. It compiles component schemas and checks C01 multipart local-purpose consent, C04 versioned DELETE body, C01/V01 Location, V05 idempotency and 200 replay. This is a local contract artifact, not a production API publication.

**V04 = Adapter Only.** `VocabularyDraftRemoteRepository.regenerate` has a typed request/response path and appears in the D7 OpenAPI overlay because the Backend operation is in the approved ten. The D7 Camera/Result runtime page has no regeneration action, button or automatic invocation. No V04 Android UI or manual outcome is Verified; adding that UI needs a later Owner-approved scope.

### Jest worker warning diagnosis

The earlier D7 E2E 28/28 run emitted a Jest worker force-exit warning; that historical result remains recorded above. Targeted checks on the current source: `npm run test:e2e -- --runInBand --detectOpenHandles` passed **28/28 in 36.772 s**, and two default-worker runs passed **28/28 in 24.802 s and 21.949 s**. None emitted a worker force-exit warning or a reported open handle. Both E2E suites call `app.close()` in `afterAll`; Camera, Vocabulary and Notification runtime workers own timers and implement shutdown hooks. This inspection does not prove that an in-flight asynchronous cycle cannot race teardown. **Confirmed:** historical warning occurred, current three runs did not reproduce it, all test bodies completed. **Unconfirmed hypotheses:** worker-cycle/Prisma teardown race or Jest parallel-worker timing. No timeout, sleep, retry, skip or source workaround was added. QG-01 remains open as Accepted Risk for Scoped Local Development; reopen active diagnosis if the warning recurs with a failing test, hanging process or Android symptom.

### Exact Android debug fixture run and Owner checklist

1. Use the Owner-approved synthetic local Account. Keep only one Backend process listening on `127.0.0.1:3000`. In ignored `BE/be-db/.env`, verify `D7_LOCAL_AI_FIXTURE_MANIFEST=scripts/fixtures/d7-local-ai-fixture.json`, `GEMINI_PILOT_MODE=off` and `GEMINI_PILOT_OWNER_APPROVED=false`; do not expose or change the API key. From `BE/be-db`, run `npm run start:dev` only if no Backend instance is already running. Confirm `http://127.0.0.1:3000/api/v1/health/ready` returns HTTP 200.
2. On the authorized Android device, run `adb connect 127.0.0.1:7555` if disconnected, then `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`. Confirm with `adb -s 127.0.0.1:7555 reverse --list`.
3. Stop the old Flutter run in its own terminal. From `FE`, run exactly `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1 --dart-define=LINGOLENS_D7_DEBUG_SAMPLE=true`. Leave `LINGOLENS_ENABLE_UI_PREVIEW` unset. The source Dialog must offer **Ảnh mẫu local**; if it does not, stop and check the build flags.
4. In Camera, tap **Chụp lại → Ảnh mẫu local**. Cancel local processing consent once: expect no upload. Repeat and confirm: expect one mug candidate with a box, no fabricated confidence, then select the candidate and create a draft in the active EN/ZH/JA/KO Environment. Review actual text, optionally use the approved edit Dialog, and explicitly resolve any duplicate choice. Save once; expect the word in the same Environment Library, with no second item from repeated navigation/reconciliation.
5. Separately choose **Chụp ảnh** only for an Owner-approved non-sensitive synthetic subject. Expect upload followed by “Ảnh chưa đăng ký trong fixture local”, zero candidate and no draft. **Chụp lại** should reopen the source Dialog so the approved sample can be selected. No hardware photo should be treated as a successful fixture detection.
6. Change Environment or log out during a pending request and confirm the old image, candidate and draft do not appear in the new scope. If the network or Backend fails, expect an explicit error without Preview fallback. Stop on an unknown mutation outcome; do not send a new mutation intent until reconciled. Record Pass/Fail/Pending per step with device/build, Environment and non-sensitive correlation ID; exclude credentials, tokens and personal image content.

The Owner subsequently reported that the D7 functions exercised on Android worked and accepted that actual scope on 2026-12-20. Individual checklist cases without a reported result remain Pending; this report does not verify every case below. The Phase D Final Quality Gate has not started.
