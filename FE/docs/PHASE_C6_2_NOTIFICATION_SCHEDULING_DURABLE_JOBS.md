# C6.2 — Notification Scheduling & Durable Jobs

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. This is the C6.2 snapshot; [C6.3 evidence](PHASE_C6_3_NOTIFICATION_DELIVERY_DEVICE_MANAGEMENT.md) records later device/delivery work. C6.1 is Owner Accepted — Scoped Local Verified. Manual Verification, N03–N06 HTTP, B3/B8 and all external delivery remain open. No Cloud service or paid provider was used.

## Scope and dependency decision

C6.2 implements the B1.10 Learning digest only. The 19:00 digest has one Account/logical-day identity and independent Daily Goal, Review Due and Streak reasons. Community aggregation still needs current Community Rules, source invalidation, block and B8 policy; security Email and Moderation delivery still need authorized channel policy. They are not enabled by this increment. N01/N02 HTTP remains C6.1; N03–N06 HTTP remains closed. The 107-operation B6 catalog is unchanged.

Notifications reuses C0 `durable_job`. No second queue, Redis, RabbitMQ, external scheduler or schema migration was added. `NotificationDigestScheduler` scans opted-in Accounts in 1000-row pages at startup and every 60 seconds. It checks active Account, at least one currently valid Backend session, current preference, exact active Environment/context and Progress logical learning day. It creates a single `LEARNING_DIGEST:{accountId}:{learningDayId}` PENDING job for the first 19:00 in that day; a missing or already elapsed 19:00 is skipped. The job stores only Account/Environment/context identifiers, due and expiry. It deliberately does not freeze reminder reasons before 19:00: Progress may change until processing.

`NotificationDigestWorker` runs at startup and every 10 seconds. PostgreSQL conditional update atomically claims a due job with a two-minute lease and increments attempt count. A second worker cannot claim the same active lease. An expired lease can be reclaimed after process restart; three failed attempts stop the job. Retry backoff is two then four minutes, bounded by the exact logical day. Expired jobs cancel. Under the Account lock, processing rechecks Account status, valid session, optional preference, exact Environment/context and logical day, then asks Progress for current Goal, due and Streak reasons independently. When all reasons are gone, it cancels. One transaction writes the Account-owned LEARNING Inbox row, a local optional Push delivery intent when eligible, and DONE. Unique recipient/source/day constraints and the final lease compare-and-set protect retry and concurrent processing.

Optional Push intent is prepared only at 08:00–21:00 in the learning timezone. If processing is in quiet hours, the intent is deferred to the next 08:00 within the **same** logical day; otherwise it is omitted. A valid late in-app digest can still be recorded within the current day. `NOTIFICATION_DELIVERY` is an unconsumed `durable_job` placeholder, not a send or delivered receipt. No device token, Push provider call, FCM/APNs or Email is involved. Opt-out cancels unsent Learning jobs and pending delivery intents under the Account lock; mandatory security in-app intent remains independent of optional preferences. An opt-in before the same day's 19:00 may re-arm only an unattempted job cancelled specifically by opt-out; it does not backfill an elapsed 19:00 or reset consumed attempts.

LEARNING Inbox rows remain fail closed in the C6.1 N03–N06 read projection. C6.3/B8 must approve live source checks, retention, navigation and any HTTP exposure; a persisted row is not a user-visible notification. Delivery workers, device binding, unknown external outcome, quiet-hour recheck at actual send and required-channel escalation belong to later gates. Scheduler load, failures and recovery require B8 operations review before production.

## RED–GREEN evidence

| Seam | RED | GREEN |
| --- | --- | --- |
| Durable 19:00 digest | PostgreSQL integration failed because `NotificationDigestScheduler` did not exist. | Account-zone 19:00, duplicate schedule suppression and two separate workers yield one Inbox item and one local delivery intent. |
| Time and transition | No C6.2 19:00/quiet-hour function existed. | Unit checks UTC, 45-minute offset, first 19:00 in a long transition day, missing 19:00, quiet hours and same-day 08:00. |
| Send-time eligibility | No Processing recheck existed. | Goal completion cancels if no reason remains; a still-due item retains the independent Review reason. Revoked session, stale context and opt-out cancel without Inbox. |
| Preference re-arm | Opt-out followed by opt-in before 19:00 left a cancelled dedupe key and failed to schedule. | The same unattempted job is re-armed before 19:00, while the unique key and no-backfill rule remain intact. |
| Recovery and bounds | No Learning job claimant existed. | Expired lease recovers after a new worker instance; injected transient failure retries, persistent failure stops after attempt 3; no duplicate Inbox. |

## Verification and limits

Prisma validate PASS. Dev/test PostgreSQL each report 22 applied migrations and no schema diff; C6.2 required no migration. Build PASS, lint PASS, unit **64/64 PASS**, PostgreSQL integration **111/111 PASS**. HTTP E2E first run **22/23 FAIL** at the prior Camera candidate timing area (HTTP 200 with zero candidates instead of two); immediate rerun and final post-fix run **23/23 PASS**. This is not evidence that Camera 71/72 is fixed. Camera has a background worker and the test also explicitly calls `tick`; a concurrent tick is a plausible race, but no runtime trace proved that cause. No Camera code was changed. Integration and E2E ran sequentially.

CameraModule still binds `FixtureObjectDetectionAdapter` in development/test; Gemini pilot variables remain `off`/`false`. No Cloud AI, TTS, FCM, APNs or external Email call was made. Git index remained empty; no stage, commit or push was performed.

**Git preflight:** HEAD is `8cb74e956ef2e1694c642047db6355c070c89f2c`, a C5 commit dated 2026-12-19 16:54:47 +0700. Reflog and tracked-file inspection show the C5 staged files became part of this commit; this explains why the index was empty in C6.1. Git metadata does not establish who created the commit. C5 source was present. C6.1 work remained in the working tree and was preserved.

## C6.3 handoff and owner gate

Owner review is required before C6.3. Keep N03–N06 HTTP, Community notifications, Push binding and delivery, security Email, Moderation delivery, source retention and Account/Environment deletion Blocked or Deferred under B3/B8. C6.3 must decide exact source recheck and visibility for Learning Inbox, Community event eligibility/coalescing, reciprocal block invalidation, and lifecycle cleanup before enabling those routes. Manual Verification and the Camera 71/72 observation remain open.
