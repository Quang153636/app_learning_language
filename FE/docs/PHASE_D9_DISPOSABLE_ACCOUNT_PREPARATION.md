# D9 disposable development Account preparation

**2026-12-21 target checkpoint:** The Owner-operated local seed runner completed. Read-only Prisma verification confirmed EN/ZH/JA, three fixture Vocabulary, two Collections/memberships, one EN accepted assessment/credit and one ZH paused unanswered question under only the disposable Account. The other Account's aggregate counts stayed unchanged. See [execution evidence](PHASE_D9_DISPOSABLE_LOCAL_EXECUTION.md). Exact IDs are in a Git-ignored manifest and presented separately for Manual Deletion Approval; no V08/L07/E05 development deletion has run.

**2026-12-21 registration update:** Owner personally completed I01/I03/I04/I05 and I10/I11 after an initial `400 PASSWORD_POLICY` rejection. Read-only PostgreSQL verification found the exact synthetic Account ACTIVE and empty, isolated from the existing Account. See [execution evidence](PHASE_D9_DISPOSABLE_LOCAL_EXECUTION.md). The approved seed plan is prepared but target creation and all deletion remain Pending.

**2026-12-21 approved local execution gate:** The Owner approved the amended local policy and version IDs. Ignored Backend `.env` now matches them; Backend started after the change and health/Mailpit checks passed. The owner-operated runner `BE/be-db/.temp/d9-registration/owner-register.ps1` (Git-ignored) displays the full policy, waits for separate Terms and Privacy actions and hidden password/OTP input, then uses I01/I03/I04/I05 and I10/I11. The prepared `owner-seed.cjs` in the same ignored folder requires the exact Account ID and empty Environment scope before creating EN/ZH/JA fixture targets. Both runners are syntax checked but **not yet run with a real Account**; no consent, I01 call or development data mutation was made by the agent. Earlier pending-policy wording below is historical.

**2026-12-21 policy gate:** [Final source review](PHASE_D9_LOCAL_POLICY_FINAL_REVIEW.md) found that normal I01 uses the free HIBP Pwned Passwords Internet range API. The [amended Terms/Privacy draft](PHASE_D9_LOCAL_TEST_POLICY_DRAFT.md) now discloses the five-character SHA-1 prefix and provider log possibility; this amendment needs explicit Owner approval before the local policy versions are activated or any I01 call is sent. The proposed IDs are not the versions currently confirmed in Backend local configuration. All Account and data creation steps below remain unexecuted.

**2026-12-20 · Prepared, not executed.** Owner requested a separate dev Account created through valid registration before any real development-database deletion. The current D5.1 Account and its 37 words/four Collections are excluded from deletion. No dev Account, consent, OTP or credential was created, sent or logged in this increment.

**D9 Completion decision material:** Review the unapproved [local Terms/Privacy draft](PHASE_D9_LOCAL_TEST_POLICY_DRAFT.md) and the exact Account, EN/ZH/JA fixture and deletion-target proposal in the [combined Owner Decision Batch](PHASE_D9_COMPLETION_OWNER_DECISION_BATCH.md). That batch supersedes the illustrative two-Environment example below. Policy/Account creation approval does not authorize a dev deletion; exact target approval is separate.

## Gate before creating the Account

I01/I03–I05 UI remains Blocked by B1.1-R1b/B3: current local Terms and Privacy text and versioned destinations have not been approved. Registration with arbitrary version strings or fabricated consent is prohibited. Owner must approve accessible local policy content and exact version values; the Backend should expose or confirm the active versions before the test operator accepts them. The operator must be an eligible adult and must personally accept the displayed content. This approval is separate from permission to delete any Account data.

## Valid local-only preparation sequence after policy approval

1. Choose a new synthetic email accessible through local Mailpit and a unique non-sensitive alias such as `d9-delete-sandbox-01`. Enter password and OTP only on the local device or local operator terminal; never put them in chat, a seed file, logs or evidence.
2. Run the existing I01 start, I03 verification request, I04 OTP confirmation and I05 completion against the local Backend with the exact approved policy versions. Use the Backend's normal continuation and OTP proof; no direct database insert, auth bypass, fake consent, production endpoint or provider call.
3. Sign in through I10 and verify I11 returns this new Account and a distinct Account ID from the D5.1 Account. Record only alias, local creation time and a one-way hash of the Account ID in an ignored local target manifest; do not record token or credential.
4. Create only the Environment, Vocabulary, Collection and Study targets approved in [D9-ACC-03](PHASE_D9_COMPLETION_OWNER_DECISION_BATCH.md#b-separate-synthetic-account-and-local-policy), through existing protected routes and the approved D7 synthetic fixture image. Record exact Account, Environment, Vocabulary, Collection and Study IDs plus versions in the ignored target manifest. Do not touch the D5.1 Account.
5. Present the alias, counts, language scopes and exact target manifest summary to Owner for approval **before** any V08/L07/E05 dev deletion. Automated destructive regression may continue in the isolated synthetic test database without this approval.

## Cleanup boundary

Only the approved disposable Account's explicit targets may be deleted through V08/L07/E05. Do not reset PostgreSQL, remove the volume or delete the existing learning Account. Account deletion I21 is not part of D9 and remains Blocked. Any leftover disposable Account requires a separate approved cleanup plan.
