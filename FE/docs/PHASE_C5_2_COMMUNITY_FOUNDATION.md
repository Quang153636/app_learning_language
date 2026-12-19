# C5.2 — Community Foundation

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. C5.1 M01/M03/M06 is Owner Accepted — Scoped Local Verified; M01 remains Conditional. Manual Verification and B3/B8 obligations remain Pending. This slice uses local PostgreSQL and fixture rules only; it has no Cloud AI, Cloud Moderation, paid storage or production Community exposure.

## Readiness and operation boundary

| B6 operation | C5.2 result | Remaining gate |
| --- | --- | --- |
| U13a/U13b block and unblock; U14 own block state | Implemented via real opaque-session HTTP, account-level relation and version precondition. Reciprocal block lookup applies across all Environment IDs. U14 exact query returns the caller's own active/inactive relation version; default list is a bounded 20-item cursor page. | Scoped local only. B8 abuse thresholds, audit, tombstone retention and deletion/notification reconciliation remain Conditional before production. |
| Community access `C` policy | Implemented as an internal policy: active Account, original valid session, owned active Environment/context, adult declaration and acceptance of the **current published** Community Rules version are all required. | Runtime publication adapter returns no current version. M07/M08 policy publication/acceptance are Blocked, so all runtime UGC reads/writes are denied. Test fixture supplies a version solely in PostgreSQL tests. Adult self-declaration alone grants no access. |
| U01–U12 Feed/Post/Comment/Interactions and M02 public Profile | Not exposed. Post, Comment and immutable Content Revision have pending-only internal persistence and real FK/unique/CHECK constraints. No public read, submission, edit, interaction or publication controller exists. | B8 published rules, screening, authorized Moderation decision/audit/appeal, abuse controls, media lifecycle, accepted-revision pointer, retention and Environment/Account deletion propagation. U03/U07 receipt and unknown-outcome reconciliation must be complete before exposure. D08 optional topic list remains unavailable. |
| U15–U19 Moderation | Blocked; no staff decision route, automatic approval or account suspension. | B8 staff authority, reason/evidence, triage, appeal, retention and operating capacity. Identity owns U19 account status. |

## Implemented seams and invariants

`CommunityModule` owns `account_block`, `community_post`, `community_comment` and `community_content_revision`. Profile owns `profile_policy_action` and supplies private age/current-rule-action facts through its interface; Identity supplies Account/session status, and Environment supplies exact origin language/context through their interfaces. Moderation will own decisions; Community will apply accepted visibility in a later authorized slice. There is no cross-owner repository read in the Community implementation.

The C5.2 migration adds account and exact Account–Environment FKs, a composite author/origin FK from revisions to their Post or Comment, one pending revision per target, parent same-post FK, self-block rejection, positive versions and visibility/status checks. The internal interface checks reply depth of one. Initial text exists only in a `PENDING` revision; public projection columns remain null until an authorized future decision. A pending Post/Comment cannot be read through HTTP. The internal fixture test deliberately constructs a visible accepted state to verify filtering; that fixture does not create a runtime publication route or Moderation authority.

Block operations use `If-Match: "block-N"` (`N=0` for an absent relation), return a monotonic relation version, and reject stale opposite actions with 412. The relation belongs to Account IDs, so switching language or Environment cannot bypass it. Both directions are checked for content visibility and commenting. Inactive relation state remains a minimal local tombstone for lost-response reconciliation; B8 retention/deletion approval is still required.

## RED–GREEN evidence

| Seam | RED | GREEN |
| --- | --- | --- |
| Community policy unit | Missing policy module. | Adult/current-rules/session/account/context conjunction passes; each missing fact denies. |
| PostgreSQL Community | Missing access/block/content modules. | Unknown/underage/old or missing rules deny; runtime unpublished adapter denies even after fixture acceptance; stale session/context deny. Reciprocal block, self-block and stale version pass. Pending Post/Comment text stays out of public projection, wrong owner/origin FK rejects, blocked pair cannot comment/read, and stale/pending Post/Comment revisions cannot overwrite accepted text. |
| HTTP block contract | U13 route returned 404 before implementation. | Real-session U13a/U13b/U14 status, precondition, self-block, own reconciliation, stale replay and closed UGC routes pass. |
| Existing C4 E2E worker test | One full E2E run observed pronunciation `PROCESSING` after manual `tick()` (21/22); timer and manual ticks can overlap. | The test now waits up to three seconds for the terminal asynchronous result. Targeted test passes; final full E2E result is recorded below. This does **not** diagnose or close the earlier Camera integration 71/72 observation from C5.1. |

**Final checks:** Prisma validate PASS; dev/test PostgreSQL have 18 current migrations and no schema diff; build PASS; lint PASS; unit **61/61 PASS**; PostgreSQL integration **76/76 PASS**; HTTP E2E **22/22 PASS**. Integration and E2E were run sequentially. The C5.1 overlapping-suite Camera result of 71/72 remains historical unresolved evidence; its isolated 72/72 rerun and this C5.2 regression do not prove the race is fixed. No Cloud service was called. Gemini pilot remained `off`/`false`, CameraModule remained on fixture, and Git index was not changed.

## Conditional, Deferred and Blocked

- **Conditional:** U13/U14 local relation behavior is verified; B8 source/Account/purpose/global throttles, audit and account-block tombstone retention/deletion are not approved for production. M01 remains Conditional from C5.1.
- **Blocked:** UGC HTTP access, public Profile, Post/Comment publication, image/media, screening, Moderation decisions/appeals, policy text/acceptance, notifications and deletion propagation until their named B8/B3/D03/D04/D09 gates are met. The schema is a foundation, not an authorized publishing pipeline.
- **Deferred/Pending:** Manual/device verification, real AI and production TTS, Cloud moderation/storage, production safety operations, Flutter integration. V08/L07 remain Blocked for C6 Data Lifecycle review under B5/B8/D04.

**Next Owner gate:** review the C5.2 scoped result and B8 dependencies before C5.3. No C5.3 operation is started here.
