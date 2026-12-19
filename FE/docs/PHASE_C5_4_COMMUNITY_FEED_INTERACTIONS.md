# C5.4 — Community Feed & Interactions

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. C5.1–C5.3 are Owner Accepted — Scoped Local Verified. Runtime Community Rules are unpublished; no public UGC route was opened. This slice used local PostgreSQL and fixture eligibility only.

## Operation readiness and ownership

| B6 operation | Local result | Publication gate |
| --- | --- | --- |
| U01 Feed | Internal Community interface lists accepted visible posts in the active language. Newest uses `(createdAt,id)`; Popular uses currently valid Likes and accepted Comments from the rolling seven days, then newest/id ties. `bookmarkedByMe` is private. `hasImage=true` returns empty because approved media does not exist. `topicId` is rejected pending D08. Limit 20/default, 50/max; signed cursor binds Account, Environment/context, sort and filters. | HTTP blocked by unpublished Rules, B8 screening/abuse, media and production query capacity. Popularity changes or moderation/block removal require a page refresh; a disappeared cursor anchor is rejected. |
| U02 Post Detail | Internal accepted projection includes public Profile name/avatar placeholder, valid counts, caller Like/Bookmark state and relation versions. The author alone can inspect their own pending/rejected revision, including an initial pending Post. | HTTP blocked by current Rules and B8. M02 public Profile remains blocked; only a minimal Profile-owned attribution is used. |
| U06 Comment Listing | Internal stable `(createdAt,id)` page shows accepted one-level visible comments; pending/rejected revision data is author-only. Hidden, deleted, blocked and invalid-origin comments are excluded. | HTTP blocked by current Rules, B8 moderation and abuse gates. |
| U10/U11 Like/Unlike and U12a/b Bookmark/Unbookmark | `community_interaction` has one `(post,Account,kind)` relation with active state, original Environment and monotonic version. Internal writes check original opaque session, active context, adult/current-rule fixture eligibility, visible exact Post version and relation version. Concurrent or immediately replayed same-state requests return one relation; older stale actions conflict after a later toggle. Bookmark is never counted as public engagement. | HTTP blocked by Rules, B8 relation tombstone retention, abuse limits and notification policy. No public interaction write exists. |
| U03–U05, U07–U09 | C5.2/C5.3 pending revision and Moderation interfaces remain available to test harness. | Submission receipts, media, report/appeal, deletion/retention and publication gates remain Blocked. No topic taxonomy was invented. |

Community owns visibility and interaction persistence. Moderation owns exact decisions and audit, and continues to call Community owner operations to publish or hide a revision. Profile owns public attribution; Identity and Environment own Account/session and live origin/context checks. The C5.4 migration adds the interaction table, composite Account–Environment FK, kind/version checks and unique relation key. It contains no content bytes or notifications. The runtime Rules adapter still returns no current version; `CommunityModule` registers only the existing Block controller. The E2E harness confirms U01/U02/U06/U10–U12 remain 404.

## RED–GREEN and verification

| Test seam | RED observed | GREEN |
| --- | --- | --- |
| Internal Feed/Detail PostgreSQL | Missing C5.4 service. | Accepted projection, Profile public attribution, author-only pending revision, language, visibility, origin, reciprocal block, signed cursor scope and private bookmark filters pass. |
| Interaction relation | Two concurrent same-state Like requests produced `VERSION_CONFLICT`; an inaccessible original Environment still appeared as an active own relation; a very old same-state request after Unlike/Like was accepted. | Concurrent and immediate replay calls resolve to one relation/version; stale opposite and older same-state actions conflict; invalid-origin relations are omitted from the public/own projection and cannot be reused; unlike removes the Like and Popular contribution. |
| Popular validity | Block between Post author and interactor still contributed Like/Comment points for a third viewer; revoked Rules acceptance still counted an old Like. | Those contributions and the Comment listing disappear; old Likes, hidden Comments and engagement from a no-longer-eligible Account stop contributing. |
| HTTP publication | Authenticated UGC paths exercised in E2E. | Feed, Detail, Comments, Like and Bookmark HTTP paths remain 404. |

**Final automated checks:** Prisma validate PASS; local dev/test have 21 current migrations and schema diff is empty; build PASS; lint PASS; unit **61/61 PASS**; PostgreSQL integration **93/93 PASS**; HTTP E2E **22/22 PASS**. Integration and E2E ran sequentially. The earlier Camera integration 71/72 observation remains unresolved evidence and is not marked fixed. Gemini pilot is `off`/`false`; CameraModule uses fixture detection. Git index was not changed.

## Coverage Check C5 and C6 handoff

| Area | Status at C5.4 | Remaining condition |
| --- | --- | --- |
| C5.1 Profile M01/M03/M06 | Owner Accepted — Scoped Local Verified; M01 Conditional | Policy/avatar/full M01 shape, M02 public Profile, M04/M05 media, M07–M10 and B3/B8. |
| C5.2 Community C policy, U13a/b/U14, pending Post/Comment persistence | Owner Accepted — Scoped Local Verified | Rules publication/acceptance, abuse/audit, relation retention, public UGC. |
| C5.3 Moderation/Report U15/U16/U18 internal | Owner Accepted — Scoped Local Verified, fixture staff only | Real staff authorization, operating policy, audit custody, U17 appeal, Avatar decision, public routes. |
| C5.4 U01/U02/U06/U10–U12 internal | Scoped Local Verified; HTTP Blocked | Current Rules, B8 moderation/abuse/media/retention, production query/cursor capacity and manual verification. |
| U03–U05/U07–U09, U19 | Blocked or Deferred by owner/policy | Submission receipts, content deletion and retention, media and Identity staff authority. |
| AI, TTS and device/Flutter | Deferred/Pending | Real AI Detection Quality, production TTS, B3/B8 and Manual Verification obligations remain unchanged. |

**C6 Notifications handoff:** Likes, accepted Comments, hides, unlike and reciprocal blocks may change future notification eligibility. C6 must define an owner-approved event/outbox contract, deduplication key, suppression rules, recipient/current Account and Environment checks, privacy projection, retry and retention before delivery. C5.4 emits no notification and creates no delivery state. C6 Data Lifecycle must also resolve V08/L07, interaction tombstones, Post/Comment deletion, Moderation evidence and media retention under B5/B8/D04.

**Owner gate history:** Owner accepted this scoped result and authorized C6.1. The current C6.1 status is in [C6.1 evidence](PHASE_C6_1_NOTIFICATION_FOUNDATION.md).
