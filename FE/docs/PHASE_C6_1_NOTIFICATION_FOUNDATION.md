# C6.1 — Notification Foundation

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. This document records the C6.1 snapshot; [C6.2 evidence](PHASE_C6_2_NOTIFICATION_SCHEDULING_DURABLE_JOBS.md) covers subsequent scheduling. C5.1–C5.4 are Owner Accepted — Scoped Local Verified. B3/B8, Manual Verification and the earlier Camera integration 71/72 observation retain their existing status. No external notification provider or Cloud service was called.

## C6 dependency plan and B6 readiness

| Increment / operation | C6.1 result | Next dependency |
| --- | --- | --- |
| C6.1 N01/N02 Preferences | HTTP `GET/PATCH /api/v1/me/notification-preferences` uses the opaque session Guard, Account ownership, strong `If-Match: "notification-preferences-N"`, default-off optional Learning/Community booleans and monotonic version. A missing row reads as version 0; first changed write creates version 1. Unknown or mandatory-security preference fields are rejected. | Opt-out cancellation of unsent optional delivery becomes testable only when optional intents/jobs exist. Device OS permission is separate. |
| C6.1 N03–N06 Inbox/read foundation | Internal PostgreSQL interface only. Account-owned safe `SECURITY_ACCOUNT` in-app records have one `(recipient,sourceEventKey)` identity, newest sequence cursor, unread count, idempotent Mark Read and signed fixed-set Read All watermark. Source event IDs and private details are absent from the response. The in-app intent method must be called inside the business owner's accepted transaction; no production caller is wired. | HTTP publication and other event kinds await source authorization/recheck, retention and navigation policy. N03–N06 paths remain 404. A security inbox record is not evidence that required Email was delivered. |
| C6.2 proposal: Learning digest and durable scheduling | Deferred | B1.7 logical day, 19:00/quiet-hour checks, one digest/day, source recheck, durable job/outbox and B8 runner operations. |
| C6.3 proposal: Community contribution and grouping | Blocked | Current Community Rules, accepted source/revision, reciprocal block, 10-minute coalescing, 19+1 rolling cap and invalidation on unlike/hide/delete. No Community intent is accepted or displayed in C6.1. |
| C6.4 proposal: delivery and device binding N07/N07a/N08 | Blocked | B8 protected Push address, key management, device/session binding, FCM/APNs or approved transport, retry/unknown outcome and required Email escalation. |
| C6 Data Lifecycle proposal | Blocked | B5/B8/D04 retention, Environment/Account deletion, backup/processor scope, V08/L07 and notification/source cleanup. |

## Model and module ownership

Notifications owns `notification_preference` and `notification_inbox`. Preferences are Account-scoped. Inbox rows are Account-owned with optional exact Environment and logical learning-day FKs; a foreign Account's Environment cannot be attached. A monotonic inbox sequence makes pagination and Read All watermark precise under a recipient Account lock. The database also enforces one recipient/source-event identity and a partial one-live-learning-digest-per-day key for the later digest increment. No raw email address, credential, Push address, OTP or provider payload is stored in these tables.

Identity supplies Account/session validity through its public access interface. `NotificationService.recordSecurityIntentInTransaction` is the internal handoff for an accepted, identified security action; it creates only an in-app record and has no runtime producer in C6.1. The service permits only bounded security event kinds and rejects inactive Accounts. Learning, Community and Moderation inbox rows are fail closed in C6.1 reads and counts, including a seeded blocked Community row in tests. Future owner modules must supply exact accepted-source and current-visibility checks before those kinds can be enabled. Notification delivery, Push binding, email and scheduler remain separate responsibilities.

## RED–GREEN evidence and verification

| Seam | RED observed | GREEN |
| --- | --- | --- |
| Preferences PostgreSQL | Notification module/interface absent. | Default-off virtual state, Account isolation, version conflict, rejected mandatory-setting field, concurrent CAS and revoked-session denial pass. |
| N01/N02 HTTP | Paths returned 404; after registration a valid optional PATCH was rejected because DTO transformation supplied an undefined optional field. | Opaque-session 401, required version 428, unknown-field 400, stale 412 and valid PATCH 200 pass. |
| Internal intent/Inbox | Intent method absent; a valid UUID was initially rejected by a malformed validator. | Concurrent same-event calls create one row; mandatory in-app record ignores optional preference flags; foreign owner cannot read or mark it. |
| Read lifecycle and source closure | Fixed-set behavior and optional-source denial were missing before the new interface. | Signed scoped cursor, owner-bound watermark, later arrival preserved unread, repeat Mark Read/Read All idempotent, inactive Account denial and Community fail-closed projection pass. |

**Automated verification:** Prisma validate PASS; dev/test PostgreSQL have 22 current migrations and no schema diff; build PASS; lint PASS; unit **61/61 PASS**; PostgreSQL integration **98/98 PASS**; HTTP E2E **23/23 PASS**. Integration and E2E ran sequentially. Gemini pilot remained `off`/`false` and CameraModule retained fixture detection. No Git index command that mutates the index was issued. The index listed staged C5 files at the start of this turn and was empty at final check; the cause of that change is undetermined, and the index was not restored.

**Status:** N01/N02 are Implemented and Scoped Local Verified. N03–N06 are Conditional internal foundation, with HTTP Blocked. Optional notification materialization, Community notifications, scheduling, transport, device binding and lifecycle deletion are Blocked or Deferred as above. No Notification delivery is claimed Verified.

**Owner gate:** review C6.1 before C6.2. C6.2 has not begun.
