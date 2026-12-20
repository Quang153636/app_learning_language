# D1/D2 Android manual verification — local Backend

**Owner report, 2026-12-20:** Owner states the D1/D2 Android manual session is complete and accepts the tested scoped-local behavior. No per-case result sheet, credential, token or extra screenshot was supplied for this update; independent verification of each checklist item, secure-storage lifecycle and iOS remains Pending Verification. The prepared/checkpoint statements below are historical snapshots and are not evidence that every listed edge case passed.

**Prepared:** 2026-12-20. **Status:** Ready to attempt with the existing synthetic local account, provided its Owner knows its credentials. No authenticated phone operation has been verified in this preparation. D3 remains paused.

**Later Android checkpoint, 2026-12-20:** The Owner reached local EN Home after the first setup. A read-only dev database count now shows **one Learning Environment and one active selection**. The zero-Environment count below is the earlier preflight snapshot; on a subsequent login, expect Home rather than Choose Language. The complete D1/D2 manual checklist and native secure-storage lifecycle still need Owner review. [D2 Home visual correction](PHASE_D2_LEARNING_ENVIRONMENT_HOME_INTEGRATION.md#android-home-visual-correction) restored the approved dashboard structure while preserving Backend values and pending feature gates.

## Preflight evidence

- Docker has healthy `postgres-dev` (`127.0.0.1:55432`), `postgres-test` (`127.0.0.1:55433`) and Mailpit (`127.0.0.1:1025`, UI `:8025`) containers. Both PostgreSQL containers accept connections; the dev schema reports 31 migrations and is up to date.
- Backend `/api/v1/health/live` and `/api/v1/health/ready` each returned HTTP 200 on host loopback port 3000. This proves process/database readiness, not Identity behavior.
- Preferred ADB device `127.0.0.1:7555` (`SM_A546E`) is connected. `adb reverse tcp:3000 tcp:3000` is active; a device-side TCP probe to `127.0.0.1:3000` returned exit code 0. A second device `emulator-5554` is present and must not be selected implicitly.
- Read-only aggregate from the **dev** database: one Account, one active/verified Account with password credential, one Account email claim, one completed registration, four registration policy actions, zero Learning Environments. The Account uses the synthetic `@example.test` domain. This does not reveal the account identity or prove that the Owner has its password. The test database is separate and is not an account source for this manual run.

## Start the local app

Keep the Backend process and Docker running. In PowerShell:

```powershell
cd C:\Flutter-Project\app_learning_language
adb connect 127.0.0.1:7555
adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000
adb -s 127.0.0.1:7555 reverse --list
cd FE
flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1
```

Use neither `LINGOLENS_ENABLE_UI_PREVIEW=true` nor a Preview entry. The selected physical device uses `127.0.0.1` **through ADB reverse**; the Backend remains bound to host loopback. The Flutter transport is debug-only and uses a 15-second request timeout. If the reverse tunnel disappears after reconnecting the device, rerun the two `adb reverse` commands before retrying a read. Keep credentials in the phone's Login form; do not pass them to CLI commands or capture token-bearing network logs.

The existing Account may be used only if its Owner recognizes the test identity and knows its password. If it cannot be used, stop the authenticated steps. A replacement synthetic adult Account requires approved accessible local Terms/Privacy content and exact versions before the normal I01/I03–I05 registration/OTP flow; registration remains Blocked until then. Do not insert an Account directly into PostgreSQL or fabricate consent.

## D1 phone checklist

Record each row as Pass, Fail, Blocked or Pending with a time and a short observation. Enter email/password only on the phone.

| ID | Phone action | Expected observation | Result / time / note |
| --- | --- | --- | --- |
| D1-01 | From Welcome open Login; enter the recognized synthetic Account and its password with **Remember Me on**; submit once. | I10 followed by I11 verifies the opaque session. With the current empty dev Account, the app enters Choose Language. No Preview figures appear. | Pending |
| D1-02 | Before creating an Environment, close the app from recent apps, reopen it with the Backend reachable. | Secure storage restores the token, I11 verifies it, then Choose Language returns without another password prompt. | Pending |
| D1-03 | On Choose Language use Back, confirm Logout. Reopen the app. | Local private state/token is cleared and protected screens are denied. Remote revocation is reported as confirmed only if the Backend response was known. | Pending |
| D1-04 | Sign in again with **Remember Me off**, close and reopen the app. | The valid session still restores from secure storage; only Backend lifetime differs. The app does not create a refresh session. | Pending |
| D1-05 | While signed in and before Environment creation, remove ADB reverse with `adb -s 127.0.0.1:7555 reverse --remove tcp:3000`; close/reopen the app. Restore the tunnel and tap **Thử kết nối lại**. | Offline restoration shows **Chưa thể xác minh phiên** and no learning data; after the tunnel returns, I11 can verify the same still-valid session. Do not use this action during an in-flight mutation. | Pending |
| D1-06 | If a test session is independently revoked/expired through an approved normal flow, reopen or perform a protected read. | A 401/expiry removes local session access and does not enter Preview. This case is Pending if no legitimate revocation/expiry path is available; do not edit session rows directly. | Pending |

Perform D1-03 before D2 Environment creation: the D2 Home currently has no visible Logout control. This is a manual-test coverage limit to record, not evidence that Logout is broken. `Logout all devices` is likewise not exposed from the D2 Home. Do not use a hidden route or direct database mutation to manufacture a Pass.

## D2 phone checklist

First restore the ADB tunnel and sign in. The Account had no Environment at the initial preflight, but the Owner has since created EN; expect Home on subsequent sign-ins. D2-01/D2-02 below describe the original first-creation check and should be recorded from that attempt, not repeated to manufacture a second Environment. A first E02 request requires a manually entered IANA learning zone; `Asia/Ho_Chi_Minh` is appropriate only if the Owner confirms that is the intended zone. The Backend owns the resulting day and context.

| ID | Phone action | Expected observation | Result / time / note |
| --- | --- | --- | --- |
| D2-01 | Observe the post-I11 route for the existing Account. | Zero Environments leads to Choose Language, never a fixture Home. | Pending |
| D2-02 | Choose EN (or another desired language), Goal 5/10/20, enter and confirm the intended IANA zone, then submit once. | E02 succeeds, I11/E01 reconciliation selects the new Environment and Home opens. If outcome is unknown, use read-only reconciliation; do not blindly submit the same mutation again. | Pending |
| D2-03 | On Home note language, current Goal/day progress, Streak, due count, XP, saved and practiced counts. Pull to refresh. | Values come from P01/P02 for the active Environment. Rank, Camera, Community and later learning actions remain pending/disabled; no Preview numbers appear. | Pending |
| D2-04 | Tap the language chip, add a different language using its card and a Goal; select/switch to it. | E02 creates an owned Environment; E03 accepts the selection. Home shows the new language and its own Goal/Progress. Old-language data does not flash or overwrite it. | Pending |
| D2-05 | Switch back and forth between the two owned Environments. | Each Home uses the correct active Environment and context version; no cross-Environment totals or stale response appears. | Pending |
| D2-06 | Tap the Goal edit icon on Home and select 5, 10 or 20. | E04 uses the server ETag. The app shows the accepted pending Goal; today's P01 target remains unchanged until the Backend's next logical learning day. | Pending |
| D2-07 | Turn off the tunnel only for a read/refresh, then restore it and retry. | A visible error/retry state appears; no Preview fallback or invented Progress. | Pending |

## Result capture and stop conditions

For each Fail, record **ID, local time, device model/Android version, visible screen, tapped action, expected/actual text, whether the tunnel and Backend health were available, and any non-sensitive correlation ID**. A screenshot may include test Account data; redact the email and any private content before sharing. Never record password, OTP, opaque session, Authorization header or raw response payload. If a 15-second timeout or QG-01-like behavior recurs, stop that case and preserve the timing/evidence for diagnosis. Keep network uncertainty separate from a definitive rejection; do not automatically repeat a mutation with an unknown outcome.

After the session, remove only the temporary tunnel:

```powershell
adb -s 127.0.0.1:7555 reverse --remove tcp:3000
```

The Owner reviews the completed table before any D3 work. Android native secure-storage lifecycle beyond this restart check, Android backup/transfer, iOS, Registration policy, B3/B8, QG-01 and production verification retain their existing gates.
