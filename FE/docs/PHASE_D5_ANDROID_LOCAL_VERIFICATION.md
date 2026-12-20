# Phase D5 — Android local integration verification

**Checked:** 2026-12-20. **Verdict:** Conditional Pass for automated gates and local Android startup; **Manual Verification Pending** for populated D3/D4 and cross-account flows. Stop at D5 Owner Review Gate. D1/D2 Owner Acceptance and D3/D4 scoped acceptance remain unchanged.

**D5.1 follow-up, 2026-12-20:** Owner accepted this D5 automated scope. [D5.1 evidence, seed commands and updated Android checklist](PHASE_D5_1_MANUAL_READINESS_LANGUAGE_BINDING.md) correct the KO Home language label with RED–GREEN tests, seed 37 synthetic saved words across EN/ZH/JA/KO for the sole Owner-confirmed dev Account, and stop at Owner Manual Verification Gate. This historical D5 report retains its original empty-Library observation and limits.

## Scope and observed results

The handoff ceiling remains **22 learning APIs** (E01–E04, L01–L06, V06/V07, S01/S02/S02a/S03–S07, P01/P02) and **eight conditional Identity APIs** (I01, I03–I05, I10–I13). Registration I01/I03–I05 remains Blocked by policy content/version; V07 and S06/S07 have adapter coverage without new UI actions. Study resume, History UI, real AI/TTS and other excluded routes remain closed.

The Owner confirmed the approved test Account has a live session on `127.0.0.1:7555` and will provide a non-sensitive alias. The alias has not arrived, so Account identity and seeded-data provenance were not independently matched. D5 did not create development database records or inspect credentials/tokens.

| Gate | Actual evidence | Status |
| --- | --- | --- |
| Services | Docker PostgreSQL dev/test and Mailpit healthy; ports 55432/55433/8025 available; restarted NestJS `/health/live` and `/health/ready` each returned 200 | Pass at check time |
| Schema/contract | 31 migrations applied in dev and test; Prisma validate, both schema diffs, local contract checker 30/30 | Pass |
| Backend | Build, lint, unit 67/67 | Pass |
| Integration | First full run **139/150**, 11 Notification Delivery fixture failures; isolated RED. After test-only correction, focused 14/14 and full **150/150** | Pass after correction; original Fail retained |
| HTTP E2E | Run after integration, sequentially, **28/28** | Pass |
| Flutter | `dart format` check 123 files / 0 changes after one test-file formatting correction; analyze 0 issues; default test **133/133**; Preview matrix **363/363** | Pass |
| Android | Local-API debug APK built/installed/launched on SM-A546E, Android 15; ADB reverse `tcp:3000`; device TCP probe reached local host port | Startup/transport Pass |
| Read-only app path | Existing session reached KO Home after reinstall; **Học tập** reached KO Library with 0 saved words/Collections | Observed; populated D3/D4 Pending |

NestJS was temporarily not listening at one check after build/test; `npm run start:dev` restored health 200. This is a process-availability observation, not a QG-01 timeout. The older unexplained Notification Preferences timeout remains **Accepted Risk for Scoped Local Development**.

### Notification fixture RED–GREEN

`notification-delivery.int-spec.ts` issued its synthetic session at real `new Date()` but simulated scheduling at fixed `2026-12-19T18:00:00Z`. On 2026-12-20, `AccountAccessService` correctly required `issuedAt <= simulated now`; scheduling returned 0. The isolated test reproduced RED. The test fixture now chooses the next 19:00 UTC, schedules one hour earlier, and keeps session issuance/expiry within the database's seven-day and 24-hour constraints. The quiet-hours assertion uses the derived due time. An intermediate 48-hour idle fixture failed the database constraint and was discarded. Final focused 14/14 and full 150/150 are GREEN evidence. No Backend application source or migration changed. This does not diagnose historical Camera failures or QG-01.

## Owner Android runbook

Use PowerShell from the workspace root. Keep Backend bound to host loopback; ADB reverse supplies the phone path. Never paste password, OTP or token into a command or evidence file.

```powershell
cd BE/be-db
docker compose --env-file .env ps
npm run db:migrate:dev
npm run start:dev
```

Leave NestJS running. In another PowerShell window:

```powershell
Invoke-WebRequest -UseBasicParsing http://127.0.0.1:3000/api/v1/health/live
Invoke-WebRequest -UseBasicParsing http://127.0.0.1:3000/api/v1/health/ready
adb devices
adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000
adb -s 127.0.0.1:7555 reverse --list
cd FE
flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1
```

Leave `LINGOLENS_ENABLE_UI_PREVIEW` unset. Reapply ADB reverse after reconnect. Do not expose NestJS to the Internet. Mailpit is loopback-only at `http://127.0.0.1:8025`; registration/OTP is not in this walkthrough.

### Preconditions and evidence rule

Use only the approved synthetic adult Account and its owned Environment/Vocabulary. Record its non-sensitive alias, intended language and approved saved-item/Collection counts. KO was empty in the observed run. For populated D3/D4 checks, select an already approved owned dataset or arrange an explicitly approved local synthetic seed; do not fabricate consent, bypass Authentication or use another Account's rows.

For each row, record **Pass / Fail / Pending**, local time, device/build, Environment, action and visible result. On Fail, add expected/actual, Backend health, ADB reverse status and a non-sensitive correlation ID if shown. Redact email/private content in screenshots. Never collect Authorization headers, password, OTP or tokens. If a mutation's outcome is uncertain, reconcile with a read-only screen before any distinct new intent; never blindly replay it.

### D1/D2 manual checklist

| ID | Action | Expected | D5 status |
| --- | --- | --- | --- |
| D5-01 | Fully stop/reopen app with existing session | I11 verifies session before Home; invalid session denied | Home observed after reinstall; explicit restart Pending |
| D5-02 | Logout and sign in with Remember Me off | Local private state clears; valid login works; Backend lifetime governs session | Pending |
| D5-03 | Stop/reopen; repeat with Remember Me on | Valid session restored after Backend check; no client-side lifetime extension | Pending |
| D5-04 | Logout while Backend healthy | Local token cleared; remote revoke claimed only on definitive response | Pending |
| D5-05 | Test natural expiry/revocation if an approved path exists | 401 removes private access; no Preview fallback; do not edit session rows | Pending |
| D5-06 | Interrupt ADB reverse for a read, restore and retry | Visible network error, no fake data or write replay | Pending |
| D5-07 | Sign in to a separate approved Account without Environment | Choose Language appears; do not delete current Environment for this test | Pending |
| D5-08 | Select language/zone/Goal and create Environment once | E02 accepted; E01/E03 projection routes to Home | Pending |
| D5-09 | Switch between two owned Environments and refresh Home | Language, Goal, XP, Streak/counts follow active context only | Pending |
| D5-10 | Change Goal using current version | Backend pending/current Goal semantics; stale version rejected | Pending |

### D3/D4 manual checklist

| ID | Action | Expected | D5 status |
| --- | --- | --- | --- |
| D5-11 | Open **Học tập** in empty owned Environment | Truthful 0 counts/empty state, no Preview word | Observed KO empty |
| D5-12 | Search, filter, sort and page approved populated Library | L01 scoped results/counts, no duplicate/cross-Environment item | Pending data |
| D5-13 | Open owned saved item | V06 detail/content version match; unavailable audio disabled | Pending data |
| D5-14 | Create/rename one synthetic Collection | L03/L04 update once; stale version surfaced | Pending data |
| D5-15 | Add/remove owned item in Collection | L05/L06 membership/counts reconcile once | Pending data |
| D5-16 | Start Flashcard from all saved items, then selected Collection | S01 source and scope correct; only front visible | Pending data |
| D5-17 | Reveal, rate once, tap again, navigate | S02a controls back; S03 accepts one assessment, no duplicate XP | Pending data |
| D5-18 | Leave unfinished session; finish fresh valid session | S04 pauses; S05 shows accepted count; resume remains gated | Pending data |
| D5-19 | Reopen Home/Library after accepted assessment | P01/P02/L01 reflect server XP, Goal, Streak, due/status | Pending data |
| D5-20 | Switch Environment and Account through normal flows | Old Library/Study/Progress data disappears; late responses ignored | Pending second scope |
| D5-21 | Interrupt read/network during Study; inspect uncertain write | Honest error, no Preview fallback or automatic write replay | Pending |

Owner should return row IDs and short observations. **Manual Verification Pass is not inferred** from automated tests or the two read-only Android screens.

## Visual and open gates

No Flutter application UI source, Theme, Design System, component, layout or localization changed in D5. D4's matched EN Preview Flashcard comparison showed 0 different RGBA bytes at one 360×800 viewport; that is historical evidence only. Ignored local captures `FE/build/screenshots/d5_android_local_launch.png` and `d5_library_read.png` show KO Home and empty KO Library. A matched same-data before/after Android capture and populated D3/D4 visual check were unavailable, so Android visual parity is **Pending**. Captures are Git-ignored and require review before sharing.

The KO Home capture displays a Flashcard due caption containing fixed **“Tiếng Anh”**. `app_vi.arb` hardcodes it. This is a pre-existing UI-copy defect candidate; changing static text requires Owner review under the D5 UI-preservation rule. No UI change was made.

`GEMINI_PILOT_MODE=off`, `GEMINI_PILOT_OWNER_APPROVED=false`; key presence was checked without printing its value. CameraModule still binds `FixtureObjectDetectionAdapter`. No Cloud AI/TTS, FCM/APNs, paid service or external email was called. QG-01, historical Camera evidence, B3/B8, registration policy, Android secure-storage lifecycle, iOS, Manual Verification and production obligations remain open. D5 Owner review precedes the Phase D Final Quality Gate and Phase E.
