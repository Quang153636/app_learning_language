# C6.5C — Community, Media & Retention Cleanup

**Checked:** 2026-12-19. **Verdict:** **Scoped Local Verified; Owner review pending.** C6.5A and C6.5B are Owner Accepted — Scoped Local Verified. This increment verifies internal Community deletion, PostgreSQL retention sweeps and the local E05 private-media deadline guard. U05/U09 HTTP, staff routes, Community/Avatar media, production E05 and B3/B8/D04 remain **Blocked**. Manual Verification and historical Camera 71/72 and HTTP 22/23 observations remain open. Account Deletion has not begun.

## Owner decisions and scope

The C6.4 Batch A/B clocks remain authoritative: UGC/Avatar active cleanup within 24 hours after accepted deletion; eligible Inbox at most 30 days from event creation; completed deletion receipt at most 30 days after active completion; moderation audit by the earlier of 90 days after final decision or 180 days after target deletion. The Owner additionally approved **90 days from case creation** for an undecided live-target **REPORT** and **REVIEW** in this increment. At the boundary, a decision is rejected and the PostgreSQL retention sweep removes the case. These clocks do not extend V08/L07 history permission to Account Deletion. Backup TTL, provider deletion and user-facing notice still need production evidence.

| Operation/data | Local result | Runtime gate |
| --- | --- | --- |
| U05 author Post deletion | `CommunityDeletionFlow.deletePost` checks original Account/session/active Environment/context, exact author, version and final confirmation. One transaction deletes the whole post thread, replies, interactions, revision text and target notices; Moderation detaches content FKs and closes pending deleted-target cases first. No UGC text is copied to audit. | **HTTP Blocked** until Community Rules publication and B3/B8 readiness. Internal flow uses the test-only published-rules fixture; the runtime Community policy remains unpublished. |
| U09 author Comment deletion | Exact owner/context/version; the comment and dependent replies, revisions, target notices and target moderation links are removed in the transaction. The independent Post stays live. | **HTTP Blocked** with the same Community gate. |
| Report/review audit | Final decisions become purge-eligible at 90 days from `decidedAt`; deleted-target cases at 180 days from `targetDeletedAt`, using the earlier eligible clock. Undecided live-target REPORT/REVIEW cases become purge-eligible at 90 days from `createdAt`; `decide` rejects an overdue case even before the sweep. Worker runs locally every minute and uses PostgreSQL transactions. | Staff authority remains deny-all at runtime. Production needs measured purge timeliness, restricted access and backup/restore proof. |
| Inbox | A Notification-owned worker deletes rows once `createdAt + 30d` is reached, together with their delivery rows/jobs. PostgreSQL `FOR UPDATE SKIP LOCKED` prevents competing workers taking the same batch. Inbox reads hide expired rows before a delayed sweep. Source invalidation still hides an item immediately. | N03–N08 and external Push/Email gates remain as previously recorded. The timer needs production scheduling/alert and physical purge deadline evidence. |
| E05 receipt and private Camera media | Reuses C0 `durable_job` and the C6.5B worker. A job completed **after** its 24-hour deadline is now `FAILED` and cannot set `completedAt`, even if file removal itself succeeded. Three persistent failures, an expired lease, an already-overdue job and 30-day completed-receipt purge are exercised with synthetic local data and fake time. | Persistent failure needs escalation and measured completion before production E05. A pending receipt plus FAILED job is an incident, not an erasure claim. The original Camera 60m/1h/2h limits stay tighter. |
| UGC media / Avatar | Current Community revisions have a `mediaAction` marker but no accepted media object/key or local UGC media store. Profile projects `avatar: null` and has no Avatar persistence or M05 removal interface. No actual UGC/Avatar bytes exist to verify deletion against. | **Blocked** pending approved media intake, screening, protected storage, exact ownership/revision binding, cleanup key lifecycle and B7/B8 proof. No placeholder success route or fake media worker was added. |

`CommunityContentService` owns target planning and removal, Moderation owns decision redaction and case retention, Notifications owns target-notice removal and Inbox retention. `CommunityDeletionFlow` coordinates these public module operations in one PostgreSQL transaction. The target Post/Comment row is locked before planning; report/review intake takes a key-share lock so a late case cannot be inserted after target cleanup. No direct repository write into another module is introduced by the flow. No new schema or migration is needed. No Cloud provider, paid service, broker or external media endpoint is used.

## RED–GREEN evidence

| Behaviour | RED | GREEN |
| --- | --- | --- |
| U05 thread deletion | Internal flow returned `NOT_IMPLEMENTED`. | Authored thread, dependent reply, revision text and target notice are removed; unrelated Post remains; pending case becomes `TARGET_DELETED`; old decision cannot publish. |
| U05 validation/concurrency | Missing implementation accepted no safe outcome. | Foreign owner, stale context/version and absent confirmation fail; two concurrent requests produce one deletion effect. |
| U09 dependent Comment | Internal flow returned `NOT_IMPLEMENTED`. | Exact comment and reply are removed without removing the valid Post. |
| Live-target report/review retention | Case remained eligible after the approved 90-day boundary. | Decision rejects `CASE_EXPIRED`; sweep purges the undecided case at the boundary without publishing content. |
| Inbox retention | Worker returned `NOT_IMPLEMENTED`. | Exact 30-day row and delivery job disappear; one-millisecond-younger row from another Account remains; repeated sweep has no second effect. |
| E05 slow media cleanup | File removal finishing after deadline was reported complete and job removed. | Job is `FAILED`, receipt remains incomplete; bounded three-failure stop, lease recovery and completed-receipt expiry pass. |

**Verification:** Prisma validate **PASS**. Dev/test each have **30 migrations**, both schema diffs are **empty**; C6.5C adds no migration. Build and lint **PASS**; unit **66/66**; PostgreSQL integration **138/138**; HTTP E2E **26/26**. Integration and E2E ran sequentially. Tests used isolated synthetic Accounts and local fixture files only. Git index was not changed. Gemini pilot remains off/false; CameraModule still uses fixture.

## C6.5D handoff and remaining gates

- Reuse Community's transaction-scoped target planning/removal and Moderation/Notifications owner operations. Account Deletion must add an Account-scoped coordinator; it cannot borrow author U05/U09 session access after Account sessions are revoked. It must purge or detach reporter/subject Account FKs according to the seven-day active-data rule, with separate status for backup/provider copies.
- Add the missing Profile/Avatar and UGC media lifecycle only after media schema, protected access, screening and processor retention are approved. Keep public UGC/staff routes closed until Community Rules and B3/B8 gates pass.
- Production must prove the 24-hour active media deadline under persistent failure, alerting and restart, Inbox/audit/receipt purge and backup restore suppression. A `FAILED` job or incomplete receipt must never be represented to users as full deletion.
- A periodic worker and query-time hiding are not proof that physical Inbox or audit rows are removed by the exact policy deadline during an outage. Operations must measure lag and reconcile overdue rows before the production gate can pass.
- Preserve the earlier Camera failure evidence for C7 Quality Gate and all AI/TTS/Cloud/Manual Verification deferrals.

**Owner gate:** review this scoped local result and its blocked production obligations. Do not start C6.5D Account Deletion in this increment.
