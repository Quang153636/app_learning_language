# D9A.1 — reviewed offline WAV fixture and local playback

**Date:** 2026-12-20. **Verdict:** Conditional Pass — Scoped Local Automated Verified; Android V10 job completion observed for one ZH clip. Owner Review Gate. D9A remains Owner Accepted only within its earlier scope. Actual audible playback on the newly installed APK and production pronunciation quality remain Pending; D9B/D10 have not begun.

## Source and Owner decisions

The Owner approved the official eSpeak NG distribution for internal, non-distributed test WAVs and separately listened to/accepted all four clips for this narrow purpose. The [official Windows guide](https://github.com/espeak-ng/espeak-ng/blob/master/docs/guide.md), [1.52.0 release](https://github.com/espeak-ng/espeak-ng/releases/tag/1.52.0), [language list](https://github.com/espeak-ng/espeak-ng/blob/master/docs/languages.md) and [GPL license](https://github.com/espeak-ng/espeak-ng/blob/master/COPYING) were checked on 2026-12-20. These sources do not grant a blanket production redistribution verdict for generated audio. No Cloud TTS or paid service was used.

The official `espeak-ng-1.52.0.msi` was downloaded and SHA-256 checked as `7F673C709EA5DD579D3B5EBB98688CC575328A6AB7438D2BC405B88CEDAEAFB9`. Windows Authenticode reported `NotSigned`; the file was administratively extracted under ignored `BE/be-db/.temp/d9a1-espeak/`, not globally installed. The extracted executable required an explicit `--path` to its data directory; without it the local process crashed. The installed voices were checked as EN `en-us`, ZH `cmn`, JA `ja`, KO `ko`, using built-in voice files only. Japanese synthesis used Kana `ほん` for the seeded Kanji `本`. PowerShell native Unicode argv initially produced identical incorrect CJK clips; those were discarded and regenerated using UTF-8 input files with `-f` and `-b 1` before Owner review.

| Approved seeded term | Voice / synthesis input | WAV SHA-256 |
|---|---|---|
| EN `apple` | `en-us` / `apple` | `af264e497adc09f1494de857911961b9f1761c4cf7f2c2a4f7fa02166f628406` |
| ZH `书` | `cmn` / `书` | `b446e5c75a7b8d2c3c5cb12d0ed6121d3b34362b3a23498172cbf8a38c9d9a16` |
| JA `本` | `ja` / `ほん` | `2a3461395d6bd2ae4bfd4e5cc2b3bbf46f2d4b5262a4f23d94e77de42dd1e6ac` |
| KO `책` | `ko` / `책` | `5bb9f10583799b7b8101cc5179455412e9f9442d90afbec1624ce4ea96fbf639` |

All four are mono PCM, 22050 Hz, 16 bit. Local dev PostgreSQL was read only to confirm the four exact terms, languages, null `readingText` and `contentVersion=1`; no Account ID or credential was recorded. The clips and `manifest.json` are in ignored `BE/be-db/.temp/d9a1-audio/`. The manifest declares `INTERNAL_TEST_ONLY` and `pronunciationReviewed:true` on the basis of Owner's decisions. Its SHA-256 and exact `(sourceKind, sourceRef, language, term, readingText, contentVersion)` are checked at startup; unknown/version-changed text has no fixture. `D9A1_LOCAL_TTS_FIXTURE_MANIFEST=.temp/d9a1-audio/manifest.json` was added only to the ignored local `.env`; `.env.example` leaves it empty. Production AppConfig remains unavailable, and the TTS default fixture map remains empty without an explicit manifest. `GEMINI_PILOT_MODE=off`, `GEMINI_PILOT_OWNER_APPROVED=false` and the Camera fixture configuration were rechecked without printing secrets.

## RED–GREEN and regression

| Check | Evidence |
|---|---|
| Version/item-bound TTS lookup | The content-version test first failed `TTS_FIXTURE_UNAVAILABLE` against the old key; exact content-version key plus a later RED test for same-text/different-item isolation now pass 3/3. |
| Reviewed manifest | Test module missing at RED; checksum, review, traversal and duplicate checks pass 3/3. |
| Explicit config | New test first received `undefined`; parser/factory now load only the explicit local manifest. |
| Invalid audio payload | New Flutter test rejected fake RIFF-only bytes after tightening PCM chunk validation; valid bounded PCM still passes. |
| Preview router | Prior whole Preview suite reproduced six failures because a test file required `__local` routes under the Preview compile flag, which intentionally excludes them. The runtime tests still execute in default mode; the same file asserts the Preview exclusion in Preview mode. Production guard was not changed. |

Verification: Backend build, lint, 79/79 unit, 151/151 PostgreSQL integration, 28/28 HTTP E2E; run sequentially for integration/E2E. Flutter `dart format`, `flutter analyze` (no issues), 181/181 default tests, 468/468 full Preview tests and Android debug APK build passed. Contract checkers passed C7.3 30/30, D7 10/10 and D9A V09/V10 2/2. No migration or Cloud call occurred. The final manifest is also bound to four exact seed item IDs. Historical failures and QG-01 accepted local risk remain recorded; this cycle does not prove they can never recur.

## Android evidence and limit

Device `127.0.0.1:7555` had an Owner-approved synthetic Account session and `adb reverse tcp:3000 tcp:3000` initially. A second fixture Backend was started on host `:3001` and reverse changed to `tcp:3000 tcp:3001`. The first EN `apple` V10 attempt was claimed by the older `:3000` worker, whose fixture map was empty, and ended `FAILED/TTS_UNAVAILABLE`. The competing watch server was stopped. A fresh ZH `书` V10 then moved from UNAVAILABLE to durable-job `DONE` in one attempt with the reviewed fixture; no duplicate job or Cloud request was observed. This establishes local Backend V10 processing, not audible playback. The FAILED item remains visible as a negative case; no automatic retry or database cleanup was applied.

After this Android job, the fixture key was strengthened by a failing regression test followed by a passing fix to include exact seeded Vocabulary ID, so a different item with identical text cannot reuse an approved clip. The Backend was rebuilt/restarted, the ignored manifest was bound to four approved seed IDs without disclosing them, and full Backend regression passed again. The earlier ZH Android DONE observation predates that final identity binding; final Android V10/playback needs Owner verification. The updated APK was built with local API defines and installed. It opened the Welcome screen because the prior device session was no longer restored after replacement; no credentials were requested or bypassed. Therefore playback in the updated APK, pause on navigation/logout/switch, and EN/JA/KO Android cases remain **Pending Owner Manual Verification**. The prior Android V10 action used the already running D9A app; no claim that the new binary played audio is made. Owner's listening approval covers the four local WAV files only, not Android output or production quality.

Visual comparison: the same 720×1280 Android viewport, default Theme and static Welcome data were captured before and after the updated APK. Ignored PNGs `android-after-launch.png` and `android-runtime.png` differ only in the system status bar time; all pixels below y=50 are identical (0 differences). The existing D9A Library Preview before/after pair remains identical at SHA-256 `50ACB70CD0E3932885E67423AB3C043A9B328DF1A52590D93A8CBB74482255FF`. D9A.1 changed transport validation, route tests, fixture binding and stop-on-navigation callbacks; no widget layout, Theme, icons or static copy changed. A same-state Library audio control comparison after login remains Pending.

## Owner Android checklist

1. Keep exactly one Backend worker against the dev database. The current temporary local session has host `:3001`, `adb reverse tcp:3000 tcp:3001` and `GET http://127.0.0.1:3001/api/v1/health/ready` returned ready. If restarting normally on `:3000`, stop `:3001`, run `npm run start:dev` from `BE/be-db`, confirm ready, and restore `adb reverse tcp:3000 tcp:3000`. The ignored `.env` already points to the approved manifest. Never run both workers simultaneously.
2. From `FE`, run `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1 --dart-define=LINGOLENS_D7_DEBUG_SAMPLE=true`. Do not set UI Preview. Log in with the already approved synthetic Account; do not send credentials through chat.
3. In Library select ZH `书`, JA `本`, KO `책`, then EN `apple`. For a fresh UNAVAILABLE item, tap its existing speaker, cancel once and confirm no V10; tap again and confirm once, observe PROCESSING then AVAILABLE, and tap again to listen. Compare each sound with its approved local WAV. The earlier EN `apple` failed job may show FAILED, and ZH `?` may need one explicit re-request after the Backend restart because its in-memory audio cache was cleared and a disabled control; record this as the known competing-worker artifact, without bypassing the UI or retrying automatically.
4. Switch Environment, log out and leave the Library while playing: playback must stop, old status must not leak, and no audio from the old Account/Environment may play. For an unregistered word or changed content version, expect UNAVAILABLE then a clear FAILED/no-audio outcome after explicit V10; do not infer a voice. Inspect `adb reverse --list` if Backend becomes unavailable. Record screenshots/results and whether audio was actually audible; do not record credentials or raw audio in docs.

## Open gates

Android playback and stop lifecycle on the new APK, iOS, production TTS rights/quality/provider retention, B3/B7/B8, D07, QG-01, V07 collision review, Manual Verification and all previously Deferred work remain open. The in-memory `LocalAudioStore` does not preserve AVAILABLE audio across Backend restart; V09/V10 lifecycle behavior after restart needs separate review before production. No D9B/D10 or Final Phase D Quality Gate starts here.
