# D5.1 — Manual readiness and Home language binding

**Owner acceptance overlay, 2026-12-20:** The Owner confirmed that the D5.1 functions they exercised on Android worked and accepted that observed scope. No case-by-case MV-01-MV-14 results were supplied; unreported checklist cases, cross-Account/invalid-session/network cases, secure-storage lifecycle and iOS remain **Manual Verification Pending**. This acceptance does not start the Phase D Final Quality Gate or Phase E. The [D6 audit](PHASE_D6_REMAINING_FEATURE_INTEGRATION_AUDIT.md) plans the remaining MVP integrations without changing this evidence.

**Date:** 2026-12-20. **Scope:** local Android and synthetic PostgreSQL dev data. **Gate:** Owner Manual Verification Pending. D5 remains Owner Accepted — Conditional Pass / Scoped Local Automated Verified. Phase D Final Quality Gate and Phase E have not begun.

## Home defect and correction

The D5 Android capture showed the active KO Environment on Home while the Flashcard due caption still said “Tiếng Anh”. The runtime Home resolved the active language correctly for its header, chip and other labels. The Vietnamese localization entry `homeFlashcardReviewDescription` alone hardcoded “Tiếng Anh”; the shared Preview ReviewCard used the same entry when it had no custom description. This identifies a label-binding defect, not a stale Environment projection or Preview-data fallback.

The corrected entry is `{count} từ {language} đến hạn hôm nay`. Runtime Home passes the name derived from its active Environment; Preview passes its own fixture language name. The generated localization class was regenerated with `flutter gen-l10n`. EN text remains the same. ZH/JA/KO now display their active learning language. Layout, colors, typography, spacing, icons, components, animation, Theme and unrelated static copy were not changed.

| Behavior / seam | RED evidence | GREEN evidence | Status |
| --- | --- | --- | --- |
| Local Home Review caption for EN/ZH/JA/KO via `LocalHomePage` and `LearningScopeController` | Focused widget command: EN passed; ZH/JA/KO each failed to find the expected language caption | Focused 4/4 after binding correction | TDD Verified |
| Local Home caption after Environment switch | Focused widget command failed to find ZH after EN → ZH switch | Focused switch test passed; old EN caption absent | TDD Verified |

Focused command: `flutter test test/features/learning_environment/presentation/learning_scope_controller_test.dart --plain-name "local Home review label" --reporter expanded`. No test assertion was weakened. Existing Preview routes and fixture composition remain independent.

## Local seed identity, contents and safety

Read-only discovery found **one ACTIVE dev Account**, exactly one owned Environment for each EN/ZH/JA/KO, active KO, and initially **zero** saved Vocabulary and Collections. The Owner confirmed this sole Account is the approved synthetic test Account. `d5-test-01` is a **local documentation alias**, not an Account field or credential; no login details or Account ID are printed by the seed script.

`BE/be-db/scripts/d51-manual-seed.cjs` is a development-only fixture CLI; it creates no Account, session, production route or Authentication bypass in the app. It rejects targets other than `127.0.0.1:55432/lingolens_dev`, requires the single approved ACTIVE Account and the exact four owned Environments, and uses deterministic fixture IDs plus marker `D5.1_SYNTHETIC_LOCAL`. Each write is in one serializable transaction. Existing rows with those IDs are skipped, never overwritten; unexpected ownership or marker collisions stop the transaction. Reuse of a deleted seed ID with Study/credit history is refused. It does not grant XP or fake an AI candidate/draft.

| Environment | Synthetic saved words | Initial Collection | Initial membership | Manual purpose |
| --- | ---: | --- | ---: | --- |
| EN | 22, including `apple`, `book`, `cup`, `lamp`, `chair` | `D5.1 EN đồ vật` | 3 | Search/filter/sort, page 1→2 (UI page size 20), detail, Flashcard |
| ZH | 5, including `书`, `水`, `猫` | `D5.1 ZH đồ vật` | 3 | Language isolation, Collection and Flashcard |
| JA | 5, including `本`, `水`, `猫` | `D5.1 JA đồ vật` | 3 | Language isolation, Collection and Flashcard |
| KO | 5, including `책`, `물`, `고양이` | `D5.1 KO đồ vật` | 3 | Language isolation, Collection and Flashcard |

The first `plan` reported 0 existing seed items/Collections. The first `apply` attempt hit the database `updated_at NOT NULL` constraint; its transaction rolled back. After adding the required timestamp fields, `apply` created **37 items, 4 Collections and 12 memberships**. A second `apply` reported **0/0/0** creations. Read-only SQL confirmed EN 22, ZH/JA/KO 5 each, 4 Collections and 12 memberships. No migration or Backend application source changed. The seed-plan tests passed 2/2.

### Seed commands and scoped cleanup

Run from `BE/be-db/` only. The Owner's Account confirmation has already been recorded for this local database state. The script rechecks that state on each run.

```powershell
node scripts/with-db.cjs dev scripts/d51-manual-seed.cjs plan
node scripts/with-db.cjs dev scripts/d51-manual-seed.cjs apply --approved-account=d5-test-01
```

`apply` is repeatable and preserves existing rows and any manual edits to already seeded items. It never resets Assessment, XP, Goal or Streak. After Owner testing, `cleanup` is available **only for unstudied seed-owned rows** and only when their Collection has no non-seed membership:

```powershell
node scripts/with-db.cjs dev scripts/d51-manual-seed.cjs cleanup --approved-account=d5-test-01
```

Do not run cleanup while D5.1 manual testing is in progress. If StudySession, StudyQuestion, StudyOption, DailyItemCredit or VocabularyProgress references exist, cleanup fails closed with `D51_CLEANUP_NEEDS_APPROVED_V08_LIFECYCLE` and rolls back. That case requires the approved V08 redaction/deletion lifecycle and a separate operational handoff; direct SQL deletion would risk accepted credit or study history. This safe refusal is a **cleanup limitation**, not a claim that post-study cleanup has been verified. No cleanup was run in this increment.

## Owner Android walkthrough

Use [D5 local startup and base checklist](PHASE_D5_ANDROID_LOCAL_VERIFICATION.md#owner-android-runbook). Keep NestJS/PostgreSQL local healthy, ADB reverse on `tcp:3000`, and launch Flutter with `LINGOLENS_ENABLE_LOCAL_API=true`; leave UI Preview disabled. Use the existing approved Account on the device. Record each row as Pass/Fail/Pending, with local time, active language, action, expected/actual and a non-sensitive correlation ID if shown. Never record email, password, OTP, opaque session or Authorization header.

| ID | Owner action | Expected result |
| --- | --- | --- |
| MV-01 | On KO Home, inspect Flashcard due caption; switch KO → EN → ZH → JA → KO through the normal switcher | Caption says the active **Tiếng Hàn/Anh/Trung/Nhật** respectively; old language text disappears after each accepted switch. Other dashboard structure remains unchanged. |
| MV-02 | Open **Học tập** in EN | Exactly 22 seeded saved words and one initial seed Collection; no KO/ZH/JA item. Counts come from Backend, not Preview. |
| MV-03 | Search `apple`, then a non-matching query; clear search | Apple appears for matching search; truthful empty state for no match; original list returns on clear. |
| MV-04 | Switch newest/oldest, scroll and load next page | Order changes by saved time; first page has at most 20, remaining 2 EN items load without duplicates. |
| MV-05 | Apply available Vocabulary status/review filters | Counts and list reflect Backend P01/L01; initially all seed words are unstudied and review-due can be empty. |
| MV-06 | Open EN `apple` detail | Term, Vietnamese meaning and example match synthetic item; audio stays disabled; no Preview image is presented as real media. |
| MV-07 | Create a new synthetic Collection with a unique name; rename it | Only current EN list changes, once per accepted operation; version conflict is surfaced if a stale update occurs. |
| MV-08 | Add `apple` to the new Collection, then remove it | Membership/count update after Backend re-read; original `D5.1 EN đồ vật` stays intact. |
| MV-09 | Start Flashcard from all EN saved words, then from the three-item seed Collection | Only eligible owned items of the chosen source appear; the back is hidden before Reveal. |
| MV-10 | Reveal, assess once, tap assessment again, navigate and complete a valid session | One accepted Assessment per question; result count comes from S05; repeated tap does not award twice. |
| MV-11 | Return to Home/Library and refresh | XP, Daily Goal, Streak, due/status and Progress match Backend accepted state; no Flutter-calculated credit. Record observed values rather than assuming a fixed XP amount. |
| MV-12 | Switch to ZH, JA and KO, opening Library and one detail/Collection each | Respectively 5 seeded words and one seed Collection; EN assessment/progress and items do not leak. |
| MV-13 | Restart app, then logout and sign in through the approved flow | I11 verifies restored session before private screens; logout clears local private state; no Preview fallback. |
| MV-14 | Interrupt a read by removing ADB reverse, then restore it; avoid repeating an uncertain mutation | Visible network error/retry; old data is not mislabeled as new Environment data; no automatic write replay. |

**Manual Verification remains Pending** until the Owner returns observations. An unavailable safe path for invalid-session testing remains Pending under D5/B3. Registration, real AI/TTS, Community, iOS and production are outside this local walkthrough.

## Verification and visual regression

`dart format` completed; `flutter analyze` reported zero issues. Default `flutter test` passed **138/138**; the separate Preview matrix passed **368/368**. The local-API Android debug APK built and installed successfully. Backend seed-plan tests passed **2/2**; the corresponding PostgreSQL Library integration suite passed **15/15**. No Backend application source or migration changed. These automated results do not close Owner manual cases.

The pre-fix D5 KO Home capture is ignored at `FE/build/screenshots/d5_android_local_launch.png`; it shows the wrong “Tiếng Anh” caption. The post-fix capture is `FE/build/screenshots/d51_after.png`; it shows “Tiếng Hàn”. Both were taken on SM-A546E at 720×1280 physical pixels in the KO Home local lane. Pixel comparison found **0 differing pixels** in the header (y=55–349), Camera hero (350–699), upper Goal section (720–899) and bottom navigation (1145–1279). The visible Review strip (1050–1144) differed by **490 pixels**, consistent with the label correction. The saved-word count also changed from 0 to 5 because of the approved seed, so this is not a full-screen same-data comparison. The post-seed KO Library capture `FE/build/screenshots/d51_library.png` shows five Backend words and one Collection; a populated pre-seed comparison does not exist. All three captures are Git-ignored.

The only intended UI source change is the language-dependent caption. Preview EN retains the original wording and composition; ZH Preview uses its explicit custom description. Other Android language states require Owner manual review.

QG-01 remains an accepted monitored local risk. B3/B8, native secure storage lifecycle, Manual Verification, historical Camera evidence, Cloud providers, backup/deletion and production obligations remain open. Stop at Owner Manual Verification Gate before Final Phase D Quality Gate or Phase E.
