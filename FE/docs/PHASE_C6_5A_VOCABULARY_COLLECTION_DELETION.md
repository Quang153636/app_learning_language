# C6.5A — Vocabulary & Collection Deletion (V08/L07)

**Checked:** 2026-12-19. **Verdict:** **Scoped Local Verified; Owner review pending.** C6.4 Batch A/B is Design Owner Accepted. This increment implements V08/L07 for the local Backend, PostgreSQL and fixture audio. Manual Verification and production B3/B8/D04 evidence remain open. E05 and Account Deletion have not begun.

## Contract and ownership

| Operation | Accepted boundary | Atomic effects | Preserved facts |
| --- | --- | --- | --- |
| V08 `POST /api/v1/vocabulary-items/:itemId/deletion-confirmations` | Opaque authenticated session, exact Account and active Environment/context, strong `If-Match` item content version, `{ "confirmDeletion": true }`; 204 on success. | Vocabulary coordinates module-owned Library membership removal, Study snapshot redaction and unanswered-question invalidation, Progress current-item removal, draft redaction, local audio/job invalidation and physical `vocabulary_item` deletion in one transaction. | Accepted Study outcome and valid XP/Goal/Streak/daily credit for the surviving Environment; opaque historic source UUID for one-credit-per-item/day. No deleted Vocabulary text is returned in Practice History. |
| L07 `POST /api/v1/collections/:collectionId/deletion-confirmations` | Same session/context/version/confirmation pattern for exact Collection; 204 on success. | Library invalidates active sourced Study work, removes memberships and physically deletes the Collection in one transaction. | Vocabulary rows, their valid Study snapshots and accepted earned history. |

Both routes reject missing or false confirmation, missing/stale preconditions, foreign Account, stale context and repeated deletion. A concurrent same-target request has one accepted winner. Neither operation grants new credit or changes prior day totals. Physical cleanup of scoped PostgreSQL rows occurs at the acceptance commit, inside the Owner-approved **≤24-hour** active deadline; no asynchronous deletion job or deletion receipt was needed for this synchronous slice. Local fixture audio keys are removed after commit and unusable immediately through deleted-item/version checks. External TTS/audio objects are Deferred and cannot be claimed deleted by this result.

## Referential integrity and late writes

`20261219190000_c65a_detach_deleted_learning_sources` removes four FKs from Study question/option, daily credit and sourced Study session to the physical Vocabulary/Collection rows. Historic UUIDs stay scoped to the surviving Environment as minimal dedupe/accepted-event identity; **there is no Vocabulary tombstone**. Deleted item content is cleared from nonnullable `study_question.front/back` and `study_option.text` using empty values, with reading/examples cleared; accepted credit and assessment numeric facts remain. Study and Progress projections hide deleted source identity/content. L07 does not redact snapshots of live Vocabulary.

`20261219191000_c65a_live_source_insert_guards` adds PostgreSQL triggers on new/changed source references in those four tables. They require a live same-Environment source and take a key-share lock, so a new historic row cannot refer to a deleted source while old references remain readable. Study start/assessment and V08/L07 also use an Environment-scoped transaction advisory lock to order acceptance against source deletion. Old questions, stale sessions, pronunciation jobs and draft links cannot restore deleted content. A later Account/Environment deletion must remove its own retained historical facts under its broader policy; V08/L07 are no exemption.

## RED–GREEN and verification

| Case | RED observation | GREEN evidence |
| --- | --- | --- |
| V08 source and accepted Study history | Missing delete method; required Study FK blocked physical deletion. | Physical row absent; membership/current progress removed; accepted credit/day/XP retained; question and option text redacted; unanswered question invalid; no new credit. |
| L07 scope | Missing delete method; required sourced-session FK blocked physical deletion. | Collection/membership absent, Vocabulary and valid snapshot remain; sourced unanswered work invalidated. |
| HTTP contract | Routes returned 404 before implementation. | 204 success; 412 stale version; 401 session guard; 428 missing version; malformed confirmation rejected. |
| Detached source integrity | Without new guards, PostgreSQL accepted a new question/session pointing to a deleted source. | Both targeted tests reject such inserts; all four historical source tables have live-source insert/update triggers. |
| Retry and concurrency | Same-target race or stale context could otherwise delete twice or revive state. | Foreign/stale/repeated requests rejected; concurrent requests yield one accepted delete; no item/Collection revival. |

Final regression on local isolated development/test databases: Prisma validate **PASS**; 26/26 migrations applied to each DB; Prisma schema diff **empty**; build **PASS**; lint **PASS**; unit **66/66**; PostgreSQL integration **132/132**; HTTP E2E **23/23**. Integration and E2E ran sequentially. Synthetic test Accounts only were created and removed on the dedicated test database; no development/user data rows were deleted by test runs. Test fixture warnings from the notification scheduler did not fail tests. No Cloud call, billing, Flutter edit or Git index change occurred. Gemini pilot remains off/false and CameraModule retains the fixture adapter.

## Limits and handoff

- **Verified:** V08/L07 local PostgreSQL transaction, local fixture audio invalidation, ownership/version/context checks, immediate scoped cleanup and historical credit preservation.
- **Conditional:** Production audio/media deletion, backup restore suppression, deletion receipt/status if asynchronous external cleanup is later introduced, operational monitoring and user-facing Manual Verification.
- **Blocked/Deferred:** E05, I21/I22a, UGC/Avatar deletion routes, provider retention, production TTS/AI/Push/Email, B3/B8/D04 policy publication and backup/provider proof. C4.2 real AI and historic Camera 71/72 integration and 22/23 HTTP E2E evidence stay assigned to their existing gates; this pass does not claim those observations fixed.

**Owner gate:** review the V08/L07 local implementation and retained opaque historic UUID design. Do not start E05 or Account Deletion as part of C6.5A.
