# Phase D1 — Identity and session integration

**Owner acceptance update, 2026-12-20:** Owner reports completion of the D1/D2 manual Android session and accepts the tested scoped-local behavior. Individual checklist outcomes were not supplied, so this is not independent verification of every session/storage edge case. Registration I01/I03–I05, policy content, iOS, secure-storage lifecycle and production Authentication retain their gates. The original implementation verdict below is historical.

**Checked:** 2026-12-20. **Verdict: Conditional Pass for scoped local I10–I13 implementation; Owner review pending.** Registration I01/I03–I05 stays **Blocked** under B1.1-R1b because current local Terms/Privacy content and versioned destinations have not been approved. No production Authentication, Google/Apple, recovery, I14, learning runtime or policy publication is claimed. D0's 22 learning plus eight conditional Identity operation handoff is unchanged; this increment wires only four of those eight Identity operations.

## Owner decisions and implementation scope

[B3-D0-01–06 resolution](PHASE_D0_B3_SESSION_DECISION_BATCH.md) fixes a platform secure-store carrier for both normal and Remember Me sessions, preserving B1.1-17d restart behavior. The checkbox is sent as I10 `rememberMe`; only Backend sets the 7d/24h or 30d/7d limits. Flutter does not refresh or extend a session. I11 must return a live `ACTIVE` context before any local protected route is entered. Network uncertainty keeps a stored token protected but denies learning and offers explicit reconnect without Preview fallback. I12/I13 clear the local token before waiting for one remote revoke attempt. On an unknown remote result, the app reports unconfirmed revocation and does not retry with the discarded token. I12 401 establishes that the current token is invalid; I13 401 cannot prove revocation of other devices. I14's action-bound 300-second grant and password/OTP/proof persistence rules are policy decisions only; those flows are not implemented here.

| Layer | Implemented seam |
| --- | --- |
| Domain | `AuthRepository` models I10/I11/I12/I13 and validated session context; `SessionStore` holds only the Backend opaque token. Neither exposes a token in public authentication state. |
| Data | `AuthRemoteDataSource` maps the four selected Backend DTOs through D0 `BackendApiClient`, checks token, ID, date, context and status shapes, and sends the logout token once after secure local deletion. `SecureSessionStore` delegates to pinned `flutter_secure_storage 11.2.0`; native exceptions become a redacted storage failure. |
| Presentation | Riverpod `AuthSessionController` owns signed-out, checking, verified, unverified, logout-unknown and storage-failure states; a generation check discards late I11 results. Login keeps its approved visual form and uses I10 followed by I11 only in explicit debug local runtime. A local-only verified-session page exposes I12/I13 while D2 learning routes are absent; a reconnect page carries no private data. Router redirects require a live I11-verified context. |
| Platform | Android backup and device-transfer rules exclude the secure session namespace's data, wrapped-key and configuration preferences. The iOS adapter requests a device-only Keychain accessibility class. These are source/build controls; restore and deletion behavior need device evidence. |

The local runtime requires both D0 build declarations: `LINGOLENS_ENABLE_LOCAL_API=true` and a valid loopback `LINGOLENS_API_BASE_URL`. `LINGOLENS_ENABLE_UI_PREVIEW=true` keeps the Preview lane separate and prevents local Identity requests. There is no mock fallback after a local API error. The registration screen and Google/Apple/recovery controls retain their Pending behavior. No password, OTP, session token or provider secret is included in build declarations, state diagnostics or logs.

## TDD and verification

The agreed public test seams are `SessionStore`, `AuthRepository`, `AuthSessionController`, Login and router access. Tests use a fake store or `http.MockClient`; they make no Cloud call and use only synthetic identifiers. Native secure-storage behavior is outside widget tests.

| Behavior | Test | RED evidence | GREEN evidence | Refactor | Status |
| --- | --- | --- | --- | --- | --- |
| Secure token write/read/delete and malformed-token denial | `secure_session_store_test.dart` | Missing adapter module prevented focused test loading | 2 focused tests passed | Not required | TDD Verified for Dart adapter; native Pending |
| I10 explicit Remember Me, I11 context shape, I12 204 | `auth_remote_data_source_test.dart` | Missing remote module prevented focused test loading | Focused tests passed | Not required | TDD Verified |
| I13 exact logout-all route | Same | No observed pre-implementation RED | Focused test passed | Not required | Test-after |
| I11 restoration, network denial, I10 verified state and logout uncertainty | `auth_session_controller_test.dart` | Missing controller module prevented focused test loading | Focused tests passed | Not required | TDD Verified |
| Restore racing with logout | Same | In-flight logout allowed restore to reauthorize | Guarded restore passed | Not required | TDD Verified |
| Partial secure-store write failure | Same | A partially written token remained restorable | Best-effort local removal passed | Not required | TDD Verified; native failure cleanup Pending |
| Logout local deletion ordering | Same | Token remained in store while remote revoke was pending | Cleared before one I12/I13 attempt | Not required | TDD Verified |
| I12 401 versus unknown I13/timeout | Same | I12 401 was incorrectly marked unconfirmed | Current-token invalidity is distinct from unknown all-device result | Not required | TDD Verified |
| Guarded local route and Login action | `local_auth_route_guard_test.dart`, `local_identity_router_test.dart`, `login_page_runtime_test.dart` | Missing guard/page and unconnected login failed focused tests | Focused tests passed | Not required | TDD Verified |
| Unknown remote logout disclosure | `local_identity_router_test.dart` | Login displayed no unconfirmed-revocation notice | Persistent localized notice passed | Not required | TDD Verified |
| Startup I11 network failure | Same | No observed pre-implementation RED | Reconnect route passed without learning access | Not required | Test-after |
| Existing compact Login layout | `app_test.dart` | Direct widget harness lacked the newly required Riverpod scope | Harness gained `ProviderScope`; same layout assertion passed | Not required | Regression recovery; not a product RED |

**Automated result, final source:** `dart format` completed for the D1 Dart changes; `flutter analyze` passed with no issues; full `flutter test --reporter expanded` passed **78/78** after the logout-order fix. `flutter build apk --debug` passed with the explicit local API declarations and produced `build/app/outputs/flutter-apk/app-debug.apk`. `git diff --check` passed and `git diff --cached --stat` was empty; no index change was made. This final APK was rebuilt after the Android startup check below, which exercised the previous source revision. The intervening logout-order change does not affect startup, but its final APK has not been rerun on device.

## Platform and connectivity evidence

[Official secure-storage source notes](PHASE_D1_SECURE_STORAGE_SOURCE_NOTES.md) checked package 11.2.0 and the local Android/iOS project constraints. A debug APK built with the plugin and the Android backup XML. On 2026-12-20, `127.0.0.1:7555` (Android 15, model `SM-A546E`) installed and started the local-mode app; the default empty secure-store read left it on Welcome without a plugin exception. The existing Login form was visually inspected on that device against its approved reference; no credential was entered. The host Backend health endpoint returned HTTP 200. A temporary ADB reverse mapping was removed after the check. This is **Android startup verified**, not proof of Android secure-store write/read/delete across restart or Flutter-to-Backend I10/I11 connectivity. iOS build/device, Android backup restore/transfer and native Keychain behavior are Pending Verification; the checkout has no iOS Podfile/entitlement evidence.

No approved local Terms/Privacy documents or safe synthetic test-account credential was available, so the app did not call I01/I03–I05, I10 or Mailpit in live runtime. No real user Account or production data was touched. Backend QG-01 Notification Preferences timeout remains an Accepted Risk for Scoped Local Development and reopens on recurrence; no new occurrence was observed in Flutter tests.

## Owner review and D2 boundary

D1's local session lane is ready for review, with native storage lifecycle and live synthetic-account checks still Pending Verification. I01/I03–I05 need approved accessible Terms/Privacy content and exact versions before interactive registration. The four existing learning routes groups in [Phase D handoff](PHASE_D_BACKEND_HANDOFF.md) remain D2–D4 work. D2 must use the verified `SessionContext`, its exact active Environment ID and context generation, and discard late results after logout/switch. There is no authorized D2 code in this increment. Production B3/B8, Google/Apple, recovery, AI/Cloud delivery, Manual Verification and iOS/Android backup evidence retain their gates.
