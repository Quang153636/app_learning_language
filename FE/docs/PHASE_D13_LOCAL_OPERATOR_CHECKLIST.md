# D13 local test instance and Owner checklist

## Notifications on 3011 after the second Owner approval

Use `serve-inbox` for the Notifications test. The normal `serve` command below starts the Community onboarding lane instead. Stop the previous process on port 3011 with Ctrl+C before changing modes. The Inbox routes return 404 until the isolated database has a completed security-email job from the synthetic I18 smoke.

```powershell
cd BE/be-db
npm run build
node scripts/d11-sandbox.cjs setup
node scripts/d11-sandbox.cjs serve-inbox
```

The standalone check already passed on the current database. For a fresh database, run `node scripts/d13-notifications-smoke.cjs` in another terminal from `BE/be-db`. It creates independent synthetic verification fixtures and uses the real HIBP range screen and Mailpit. A 503 stops the smoke. Keep the original failure output and diagnose connectivity before starting a new verification.

1. Start a separate PowerShell terminal in `FE` and run the commands below. This debug configuration goes directly to Notifications after a verified sign-in, since the 3011 allowlist does not include the full learning dashboard. It does not need an Environment or Community eligibility.
2. Sign in with a synthetic Account you control on 3011. If using an existing D11 test Account, keep its age declaration as-is. Record the starting unread count and leave a second session open if you want to check revocation.
3. Choose **Đổi mật khẩu**, enter the current and new passwords, and submit once. Expect **Đã đổi mật khẩu**. The initiating session should stay open, the other session should be rejected on its next protected call, and the old password should fail on a new sign-in.
4. Refresh if needed. Expect one new **Hoạt động bảo mật** card and one new message for that Account in Mailpit. Switch to **Chưa đọc**, open the card and close the security Dialog. The count should decrease and the card should remain visible in **Tất cả**. **Đánh dấu đã đọc** applies to the Inbox snapshot the screen received.
5. Sign out and sign in with a different synthetic Account. Verify the first Account's notice is absent. If a password request loses its response, sign out and verify with a new sign-in before attempting any change. Share only statuses and message counts.

```powershell
powershell -NoProfile -File .\scripts\run-d13-notifications.ps1
```

From `FE`, add `-Install` to build and install the same debug configuration without keeping a `flutter run` session open. Exit any previous `flutter run` before launching the command. The script keeps the URL and the D11/D13 flags together. Changing Dart defines requires a fresh run or rebuild. Hot reload does not apply them.

If startup displays `LOCAL_API_BASE_URL_INVALID`, restart using this script. The Android incident used the correct 3011 URL with both D11 and D13 flags missing. The startup screen now reports the configuration problem and leaves the saved session untouched.

## Previous checkpoint and Community onboarding

Run these commands from `BE/be-db` in PowerShell. The sandbox uses PostgreSQL on `127.0.0.1:55434`, SMTP on port 1026 and the [Mailpit web UI](http://127.0.0.1:8026/). Port 3011 serves the isolated application.

```powershell
npm run build
node scripts/d11-sandbox.cjs setup
node scripts/d11-sandbox.cjs serve
```

Keep the server terminal open. In another terminal from the same directory, use the read-only health and cohort checks.

```powershell
Invoke-RestMethod http://127.0.0.1:3011/api/v1/health/ready
node scripts/d11-community-readiness.cjs
```

## Notifications

For a Cloud-free verification now, run the focused harness while Mailpit is up. It writes only synthetic test data to the isolated integration database on port 55433 and sends a single test notice to Mailpit. Password breach screening is simulated inside Jest only. The 3011 allowlist still excludes I14, I18 and N03–N06.

```powershell
$env:D13_VERIFY_MAILPIT = '1'
$env:AUTH_SMTP_HOST = '127.0.0.1'
$env:AUTH_SMTP_PORT = '1026'
npm run test:e2e -- --runInBand password-change-http.e2e-spec.ts -t 'delivers one accepted'
Remove-Item Env:D13_VERIFY_MAILPIT,Env:AUTH_SMTP_HOST,Env:AUTH_SMTP_PORT
```

Use a fresh test terminal for this command. Run it by itself. A new Mailpit message with subject **Thông báo bảo mật tài khoản LINGOLENS** is expected. The test asserts one matching message for its own synthetic recipient, an Account-scoped unread Inbox row, one completed durable job and no duplicate after replay.

The Owner steps below apply after the I14/I18 gate passes on 3011. I18 currently uses the existing external HIBP screening dependency. This increment has no authorization to call it. The runtime gate also requires the approved abuse controls and a delivery/reconciliation check on the standalone process.

1. Sign in to the explicitly approved synthetic Account on 3011 via I10. Confirm the Account and current session via I11. Use another session of the same Account to check revocation.
2. In a private local HTTP client, request `POST /api/v1/me/reauthentications` with the opaque session and `password` and `operationScope: PASSWORD_CHANGE` in the JSON request. Keep the returned grant in memory and use it within 300 seconds.
3. Submit `POST /api/v1/me/password-changes` with the same bearer session, the grant in `X-Reauthentication-Grant` and only `currentPassword` and `newPassword` in JSON. Expect a bodyless 204. If the result is unknown, clear the form and verify with a new manual sign-in. Do not retry the mutation automatically.
4. Check the current and other session results, check for one Mailpit message and report only the HTTP statuses and message count. Inspect the Inbox through N03–N06 only after publication. Then verify All/Unread, unread count, own-item mark read, the generic security dialog and read-all from the approved visible set.

## Community

The A/B/C test Accounts remain under 18. An eligible adult operator can run the following registration commands only once external HIBP screening for I01 is allowed within the operating scope. The runner shows the approved v3 texts and requests separate confirmations, the synthetic account password and the Mailpit OTP. The operator personally enters their accurate age declaration and confirms Rules v1. Where registration already reached I05, the `continue` argument resumes via sign-in.

```powershell
node scripts/d11-owner.cjs D
node scripts/d11-owner.cjs E
node scripts/d11-owner.cjs F
# Example resume after a completed I05:
node scripts/d11-owner.cjs D continue
```

The runner finishes after M08. To create an owned Environment for each approved D/E/F Account, use the existing Android learning bootstrap against 3011. From `FE`, use the project test device and the scoped debug flags.

```powershell
adb connect 127.0.0.1:7555
adb -s 127.0.0.1:7555 reverse tcp:3011 tcp:3011
flutter run -d 127.0.0.1:7555 --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_D11_TEST_INSTANCE=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3011/api/v1 --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=false
```

Sign in as each operator-created synthetic Account, use Choose Language to create its Environment, then sign out. Rerun the read-only cohort check. A ready cohort is one input to the B8 check. The standalone process still needs denial and isolation proof, approved accepted-text provenance and lifecycle controls before read and block routes. Check interaction/mutation and private reporting groups separately before each handoff. Keep staff deny-all.
