# Phase D0 — Transport Foundation & B3 Session Decisions

**Checked:** 2026-12-19. **Verdict: Transport implemented and locally testable; B3 decisions Open for Owner review.** This increment adds a reusable local HTTP interface and Android debug-only connection policy. It does not connect a screen, open interactive Identity, supply a session token, replace UI Preview, verify Android/iOS runtime or enlarge the [Owner-accepted 30-operation handoff](PHASE_D_BACKEND_HANDOFF.md). QG-01 remains Accepted Risk for Scoped Local Development and reopens on recurrence or real functional impact.

## Implementation and contract seam

| Location | Responsibility |
| --- | --- |
| `lib/core/networking/backend_transport_config.dart` | Reads explicit non-secret build declarations lazily, permits only debug `http` on `127.0.0.1`, `localhost` or emulator `10.0.2.2`, port 3000 and `/api/v1`; default is disabled. A release/profile request for local cleartext fails configuration validation. The current per-request deadline is 15 seconds for the selected local non-AI transport. |
| `lib/core/networking/backend_api_client.dart` | Accepts an injected `http.Client`, attaches only typed Bearer/context/idempotency/strong ETag headers, encodes object DTOs, decodes JSON object/array or empty 204 and validates `application/problem+json`. It retains safe code/status/correlation metadata without raw payloads or credentials. Timeout aborts the request, returns an unknown outcome for commands and never retries automatically. Feature Data adapters remain responsible for operation DTOs and retry/reconciliation decisions. |
| `lib/core/networking/backend_api_provider.dart` | Lazy Riverpod DI. The session-reader provider defaults to `null`, so protected calls fail closed until B3 supplies an approved adapter. Nothing watches the transport from `main.dart`, router or Preview screens in D0. |
| `android/app/src/debug/` | Debug-only network security config permits local emulator/loopback HTTP. The main/profile manifests received no cleartext exception; Android production transport remains a separate B3/B8 gate. |

The one new direct dependency is `http 1.7.0` (plus its lockfile transitives). [Official source notes](PHASE_D0_TRANSPORT_SOURCE_NOTES.md) explain why the existing dependencies did not provide an appropriate direct HTTP interface and why no `RetryClient` is used. No password, OTP, provider key, Backend token or sample credential was embedded in Dart source, build declarations or logs. A Backend session token is read only at the injected session seam after a protected request is requested; no storage implementation exists yet.

## Local configuration and connectivity

The API remains **off by default**. For a later authorized Android debug integration with a running loopback Backend, pass both non-secret declarations:

```powershell
flutter run -d <emulator-serial> --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://10.0.2.2:3000/api/v1
```

For an explicitly selected physical Android test device, first use `adb -s <serial> reverse tcp:3000 tcp:3000`, then select `http://127.0.0.1:3000/api/v1`; remove the reverse mapping afterward. No LAN binding or Internet exposure is needed. The [Backend local runbook](PHASE_C7_4_BACKEND_LOCAL_RUNBOOK.md) owns startup and health paths. Build declarations are not a secret store. The existing `LINGOLENS_ENABLE_UI_PREVIEW` debug guard is independent of the local API flag; no automatic fixture fallback is provided if a real local request fails.

The host check of `GET http://127.0.0.1:3000/api/v1/health/live` returned **UNREACHABLE** because no Backend process was listening during this D0 check. `adb devices` listed no attached device. Therefore live Flutter-to-Backend connectivity and Android/iOS behavior are **Not Verified**; no Cloud or business operation was called. A later D0/D1 runtime check may use only approved health or selected local operations with synthetic data.

## TDD and verification evidence

The public test seams are config parsing, `BackendApiClient.send` with an injected HTTP client, and Riverpod provider overrides. No test asserts a private implementation method.

| Behavior | Test | RED evidence | GREEN evidence | Classification |
| --- | --- | --- | --- | --- |
| Explicit debug/loopback opt-in | `backend_transport_config_test.dart` | Focused test failed to load the missing config module | Focused test passed | RED–GREEN |
| Typed headers and JSON response | `backend_api_client_test.dart` | Focused test failed to load the missing transport module | Focused test passed with captured Bearer/X/K/M headers and ETag/correlation | RED–GREEN |
| Reject scalar success response | Same | Returned a successful `BackendResponse` for JSON scalar | `invalidResponse` | RED–GREEN |
| Validate problem metadata | Same | Malformed 409 became `conflict` with no code | `invalidResponse`; valid 412 retains stable code | RED–GREEN |
| Fail closed on storage-reader error | Same | Raw `StateError` reached caller | Redacted `sessionUnavailable`, zero HTTP sends | RED–GREEN |
| Reject scalar command body | Same | Sent a scalar and later reported a response error | `invalidRequest` before HTTP | RED–GREEN |
| Reject unsafe problem code | Same | Unsafe text entered exception `toString()` | `invalidResponse`, no raw text | RED–GREEN |
| Map account restriction | Same | 403 mapping did not exist | `forbidden` with stable code | RED–GREEN |
| Inject HTTP/session through Riverpod | `backend_api_provider_test.dart` | Focused test failed to load missing provider module | Injected mock client/session passed | RED–GREEN |
| Timeout, one attempt, unknown command outcome; 401; 204; absent session/flag | Networking tests | No observed pre-implementation RED for these assertions | Focused networking suite passed | Test-after |
| Debug Android network policy | Debug APK and merged manifest | Not a TDD behavior | `assembleDebug` passed; merged debug manifest references the scoped config | Not Applicable; build/source check |

**Verification:** `dart format` completed for changed Dart files; `flutter analyze` passed with no issues and full `flutter test` passed **58/58** after the last transport edit. Focused networking suite passed **14/14**. `flutter build apk --debug` with the local non-secret defines passed in 67.0 seconds; merged debug manifest contains `@xml/local_debug_network_security_config`. No Android or iOS runtime was exercised. `git diff --check` passed and the Git index remained empty.

## Owner Decision Gate and next increment

[B3 session decision batch](PHASE_D0_B3_SESSION_DECISION_BATCH.md) presents six independent policy-level choices for secure carrier storage, Remember Me handling, restoration, logout uncertainty, reauthentication material and transient credentials. B1.1/B6 deadlines and Backend authority remain fixed. Until Owner approval and platform verification, the default session reader remains absent and D1 interactive Identity is blocked. The next scoped sequence is D1 Identity after B3 decisions, then D2 Environment/Home, D3 seeded Library, D4 Flashcard/Progress and D5 local app quality. Camera/AI, Community public routes, notifications delivery, deletion production, Manual Verification and all other B3/B8 gates remain unchanged. No Flutter UI or Backend application source was changed in D0.
