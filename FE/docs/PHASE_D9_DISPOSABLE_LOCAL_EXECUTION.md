# D9 disposable Account and target preparation — local execution evidence

**2026-12-21 post-Android read-only reconciliation: V08 observed in the learning Account; synthetic L07/V08/E05 still Pending.** The Owner reported testing Vocabulary deletion on Android and acknowledged that the active Account may have been the existing learning Account, not `d9-delete-sandbox-01`. A read-only snapshot at `2026-12-21T15:00:19Z` found all five approved synthetic targets still present: EN/ZH/JA Environments accessible, EN `mug` live, EN Collection live, zero E05 receipts, synthetic Account still ACTIVE with EN selected and context version 8. Its two Study sessions, answered EN question, paused ZH question, accepted assessment, 5 XP credit and day total are unchanged from the pre-deletion snapshot. The separate learning Account changed from 39 to 38 Vocabulary rows, while its Environment/Collection/Study/assessment counts stayed 4/4/18/2. The missing item ID is `9941a2b6-2d00-41f7-bdc4-acb17df18a56` in EN Environment `fffa9a7c-72d1-45fc-b806-e405da5071cb`. Ten Study questions referencing it are redacted and `INVALID`; none has an accepted assessment or credit. This is consistent with a V08 effect within that Account; the original word text, precise caller and operation time cannot be recovered from these read-only snapshots. There is no observed cross-Account write: the synthetic Account's data and unrelated Account counts other than this Vocabulary remained unchanged. The ignored `post-deletion-state.json` and `other-account-delta.json` contain metadata only. No Codex deletion request, restoration or further data change ran. The Owner authorized D10 continuation without claiming untested D9 steps Pass.

**2026-12-21 · Owner approved manual Android deletion of the exact five synthetic targets; execution and Manual Verification remain Pending.** Owner accepted the complete local-only Terms/Privacy with HIBP disclosure, the presentation process and `local-test-terms-2026-12-20-v1` / `local-test-privacy-2026-12-20-v1`. This document records actions separately from the historical [decision batch](PHASE_D9_COMPLETION_OWNER_DECISION_BATCH.md). Production policies, M07, B3/B8, QG-01 and provider deletion gates remain open. Codex may perform read-only reconciliation but may not send a deletion request.

## Scoped manual deletion approval and preflight

**Android login preflight finding, 2026-12-21:** An Owner screenshot showed the local login page's `loginSubmissionPending` message. Source inspection confirmed this message is emitted before I10 when `localIdentityRuntimeProvider` is false; that provider requires a debug build with `LINGOLENS_ENABLE_LOCAL_API=true` and `LINGOLENS_ENABLE_UI_PREVIEW` absent/false. Backend `/health/ready` returned 200 and ADB reverse `tcp:3000` remained present. The screenshot included a visible credential, so it is excluded from evidence artifacts; the credential should be rotated or the disposable Account replaced through an approved flow. No login request or deletion can be inferred from that screenshot. Manual deletion remains Pending. Stop the Preview app and launch the explicit local API debug command below as a fresh process; hot reload cannot change compile-time Dart defines.

The Owner approved only the synthetic Account `d9-delete-sandbox-01` and the ordered L07 EN Collection, V08 EN `mug`, E05 JA, E05 EN with ZH replacement, and E05 ZH. The exact Account/target IDs, sequence and explicit `codexMaySendDeletionRequests=false` are in the Git-ignored `BE/be-db/.temp/d9-registration/target-manifest.json`. Dependent cleanup is limited to the C6.4 Retention Matrix. Account deletion and every other target remain unapproved.

Before any Owner Android action, `verify-target.cjs` passed on the dev PostgreSQL database. A second read-only snapshot was saved to Git-ignored `BE/be-db/.temp/d9-registration/pre-deletion-state.json`: synthetic Account ACTIVE; 3 accessible Environments, 3 live Vocabulary, 2 live Collections with 2 memberships, 2 Study sessions, 1 accepted assessment/credit worth 5 XP, 1 paused unanswered ZH question, and 0 E05 receipts. The other Account had 4 Environments, 39 Vocabulary and 4 Collections. The snapshot records IDs, state, counts and whether Study snapshots contain text; it contains no credential or vocabulary content. This is a pre-deletion baseline, not deletion evidence.

## Configuration and environment evidence

| Check | Observed result |
| --- | --- |
| `BE/be-db/.env` | Git-ignored; exactly the two approved policy values replaced. Byte comparison after masking those two lines confirmed every other byte unchanged. No secret value printed. `APP_ENV=development`, SMTP loopback/1025, D7 fixture enabled, Gemini pilot off/false verified by boolean-only checks. |
| Backend startup | No Backend listener existed before startup. `npm run start:dev` compiled with zero errors and started one Nest instance on `127.0.0.1:3000` after the policy edit; `/api/v1/health/ready` returned HTTP 200. The runtime reads the two env values at module construction. |
| Mailpit and PostgreSQL | Loopback ports 1025, 8025 and PostgreSQL dev/test 55432/55433 listened. `http://127.0.0.1:8025/api/v1/info` returned 200. |
| Android transport | Device `127.0.0.1:7555` (SM A546E) was present. `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000` succeeded. This is a tunnel setup check, not an Android feature verdict. |
| Git | Both local helpers and their future ID manifest are ignored by `BE/be-db/.gitignore` rule `.temp`. No stage, commit, push, database reset or volume deletion. |

## Owner registration action

From workspace root in an interactive PowerShell terminal:

```powershell
powershell -NoProfile -File BE/be-db/.temp/d9-registration/owner-register.ps1
```

The ignored runner verifies local configuration, Backend health and Mailpit; displays the complete approved Terms and Privacy; waits for the operator to type `ACCEPT TERMS` and `READ PRIVACY` separately; reads a hidden password; performs I01 → I03 → I04 → I05 through normal Backend routes; instructs the operator to read the OTP from `http://127.0.0.1:8025`; then performs I10/I11 and writes only alias, Account ID, policy version and empty target arrays to an ignored local manifest. It neither bypasses HIBP nor retries automatically. Password, OTP, flow secret and session token stay in process memory and are not written to the manifest or output. The first Owner-run I01 was rejected with public `400 PASSWORD_POLICY`; Backend validates password before writing a registration attempt. A later script revision added local format feedback (15–256 Unicode code points, at most 1024 UTF-8 bytes, no control character). The revised runner passed PowerShell parse and nonmutating preflight; synthetic format probes passed 4/4. The Owner then completed I01–I05/I10–I11; the read-only database check below corroborates the created Account.

If I01 reports `PASSWORD_POLICY`, the operator chooses a different unique synthetic password; if it reports `DEPENDENCY_UNAVAILABLE`, stop until HIBP recovers. Do not send a credential through chat, shell history, documentation or screenshots. The script makes no automatic retry after a failed or unknown outcome. If I03/I04/I05 or I10/I11 fails, report only step and public error code; reconcile before another registration attempt.

**Observed Owner action:** The first I01 returned `400 PASSWORD_POLICY`; Backend did not persist an attempt from that failure. The Owner then deliberately reran the revised helper and reported I01/I03/I04/I05 plus I10/I11 successful. The ignored manifest appeared. A read-only Prisma check against the exact manifest Account ID confirmed the expected synthetic email, `ACTIVE`, and zero Environment/Vocabulary/Collection/Study rows. It also observed one other Account with 4 Environments, 39 Vocabulary and 4 Collections; this is the pre-seed comparison baseline, not a declaration that the other Account's content was inspected or changed. No credential value entered the agent's tools or documentation.

**Helper defect RED–GREEN:** Windows PowerShell 5.1 wrote `target-manifest.json` with a UTF-8 BOM. Direct Node `JSON.parse` failed with `Unexpected token` before any seed call. The Node helper now strips a leading BOM and the PowerShell helper writes future manifests without BOM. The same existing manifest parsed successfully afterward, with `deletionApproved=false` and empty target arrays. This fix changed only ignored local helpers.

**Test harness policy isolation RED–GREEN:** The first focused HTTP E2E after updating the dev `.env` failed 3/3 Registration/OTP/Session cases with `400 VALIDATION`, because test fixtures still send `dev-terms-v1`/`dev-privacy-v1` while the test process inherited the approved local versions. `scripts/with-db.cjs` now sets those fixed synthetic versions only when `target=test`; dev runtime remains on the Owner-approved local versions. The same focused E2E passed 3/3; the full PostgreSQL integration passed 155/155 and HTTP E2E passed 31/31 sequentially. These tests override HIBP and mail with fixtures; they are not a second live HIBP call.

## Synthetic data preparation after I10/I11

After `target-manifest.json` recorded the successful new Account, the Owner ran this second ignored helper from workspace root:

```powershell
node BE/be-db/.temp/d9-registration/owner-seed.cjs
```

It requested the same Account password in a hidden terminal prompt for a fresh I10, verified I11 Account ID against the manifest and required zero existing Environments before any mutation. It checked the approved D7 image source SHA-256, local fixture setting and Gemini off/false. It created three new Environments EN/ZH/JA, one fixture `mug` Vocabulary per Environment through C01/C02/C05/V01/V02/V05, EN and ZH Collections with one membership each, one accepted EN Flashcard assessment and one paused unanswered ZH question. It polled only status reads for the Camera/Vocabulary workers. It recorded accepted IDs/versions and Backend-derived EN XP in the ignored manifest. It performed **no deletion**. The Owner reported the runner finished successfully. Node syntax checks passed.

| Target type | Planned language/scope | Purpose | Exact ID/status |
| --- | --- | --- | --- |
| Account | `d9-delete-sandbox-01` | Isolated login and deletion scope | ACTIVE; exact ID is in the ignored local manifest and presented to Owner separately |
| Environments | EN, ZH, JA | EN accepted credit; ZH unanswered question; JA inactive E05 target | 3/3 active rows; EN selected |
| Vocabulary | One D7 fixture `mug` item in each Environment | V08 and E05 scope/redaction | 3/3 live items; content/material version 1 |
| Collections | One EN, one ZH, each containing its local item | L07 membership-only deletion test | 2/2 live Collections and 2/2 membership links |
| Study/Progress | EN accepted Flashcard; ZH paused unanswered Flashcard | Verify retained permitted credit and question invalidation | 1 completed EN session/positive assessment/credit of 5 XP; 1 paused ZH session with FROZEN question |

The ignored manifest was reconciled by a read-only Prisma check against the exact Account ID and every Environment, Vocabulary, Collection, membership, Study question and assessment ID. It confirmed the expected owner/scope, status, versions, one credit and selected EN Environment. It also found one other Account with 4 Environments, 39 Vocabulary and 4 Collections, identical to the pre-seed comparison counts. Backend and Mailpit health returned 200 after seed. Exact target IDs are in the ignored manifest. The later Owner approval is limited to the five ordered Android actions above. Existing D5.1 Account and all its learning data are excluded.

## Android checklist after target preparation

1. Confirm the disposable Account's exact ID table has been reviewed. Log out from the existing learning Account on Android, then sign in as the disposable Account. Verify Home and Library contain only its EN/ZH/JA data; do not share the password or session token.
2. Ensure Backend health remains 200 and ADB reverse is present. From `FE`, use `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1` with UI Preview unset. No UI code or Theme changes are part of this preparation.
3. Inspect the three Environments, three fixture words, EN/ZH Collection membership, EN accepted XP/History and ZH paused question. Verify the currently displayed Account is `d9-delete-sandbox-01` before every destructive action. Do not select a target if the screen's scope or ID is unclear.
4. **Owner action 1 — L07:** delete only the approved EN Collection. Its EN `mug` Vocabulary must remain available; ZH Collection must remain. Record success/error and whether the UI refreshed.
5. **Owner action 2 — V08:** delete only the approved EN `mug` item. It must disappear from Library/current Collection results; History must not expose deleted word content; the previously accepted 5 XP must not be awarded again or withdrawn merely because of V08. Record success/error.
6. **Owner action 3 — E05 JA:** delete the inactive JA Environment with the purpose-bound reauthentication and confirmation Dialog. EN/ZH must remain accessible. Record receipt status and any cleanup deadline shown.
7. **Owner action 4 — E05 EN:** delete EN and deliberately choose ZH as replacement. Confirm the app now uses ZH context and EN content cannot reappear. Record receipt status.
8. **Owner action 5 — E05 ZH:** delete the last Environment, confirm reauthentication, and expect Choose Language. Record receipt status. Do not delete the Account.
9. Stop on an unknown outcome, wrong target, unexpected scope, or overdue/failed cleanup. Do not blindly retry the deletion. Report each completed step and its visible result without sending password, token or raw payload. Codex will then use `read-deletion-state.cjs` for read-only PostgreSQL, receipt, Study/Progress and other-Account reconciliation. A `PENDING_ACTIVE_CLEANUP` receipt is not completion; production backup/provider obligations remain open.

Manual Android deletion verification is Pending. This preparation does not mark D9 combined review, Account deletion, retention at provider/backup or production readiness complete.
