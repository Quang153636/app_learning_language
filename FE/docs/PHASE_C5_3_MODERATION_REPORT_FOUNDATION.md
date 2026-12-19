# C5.3 — Moderation & Report Foundation

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. C5.1 and C5.2 are Owner Accepted — Scoped Local Verified; M01 remains Conditional. Community Rules, public UGC, B3/B8 and Manual Verification retain their previous gates. No Cloud Moderation, AI or paid service was called.

## B6 operation readiness

| Operation | Local foundation | Runtime gate |
| --- | --- | --- |
| U15 report | Internal intake validates adult/current-rule fixture eligibility, original session/context, exact visible Post/Comment ID, accepted revision and version. Reporter+submission key is unique; matching replay returns the existing case, changed intent conflicts. | No HTTP route. Runtime Rules publication is absent; B8 abuse, reporter privacy, retention, reason UI and operating capacity remain open. User reporting and user targets need a later approved slice. |
| U16 own case status | Internal owner-only report status interface; another Account receives unavailable. | No HTTP route or cursor page. Website recovery and B8 visibility remain open. |
| U17 appeal | Not implemented. | B8 grounds, deadline, authority, website ownership and retention decisions are missing. |
| U18 staff decision | Internal transaction accepts an exact review/report case version, target/revision/version and a scope-specific fixture staff proof. Decision audit and Community/Profile owner projection update commit together. Runtime authority adapter denies every proof. | No staff route. B8 real staff identity, roles, audit custody, triage, appeal, screening and retention are required before exposure. |
| U19 account status | Not implemented in Moderation. Report/decision never suspends an Account. | Identity governance and B1.1-R4/B8 authority remain open. |

Post and Comment revisions, plus Profile Name revisions, have test-harness decisions. Avatar remains **Blocked**: there is no approved `avatar_media` lifecycle or safe bytes/storage/retention path. No placeholder Avatar decision is accepted. Optional Community topic taxonomy remains unavailable under D08.

## Ownership, lifecycle and audit

Moderation owns `moderation_case` and append-only `moderation_decision`. Case rows bind reporter/subject Account, origin Environment when applicable, target kind/ID, exact accepted or pending revision and target version. The database enforces report/review shape, allowed states, one review per revision, one decision per case and revision FKs for audit. A decision records reviewer reference, scoped authority reference, action, reason and time; these fixture references do not assert a production staff role.

Moderation resolves and applies targets only through Community and Profile module interfaces inside the same PostgreSQL transaction. Community owns accepted Post/Comment text, visibility and revision status; Profile owns accepted display name and name revision status. Accepted-revision pointers carry composite same-target/account FKs. A pending edit leaves the old accepted projection unchanged; a rejected edit also leaves it unchanged. Target version, live origin and status are rechecked at decision time. Closed cases, stale versions and deleted or hidden targets cannot publish. The Account remains `ACTIVE` after a report and a content-hide decision.

The runtime Moderation authority adapter is deny-all. The scope-specific proof in integration tests exists only in a constructed test harness. `AppModule` registers `ModerationModule` without a controller; U15–U18, public Profile and UGC routes remain absent. Community's runtime Rules publication adapter also remains unpublished, so application users cannot reach the test publication path.

## RED–GREEN evidence and verification

| Seam | RED | GREEN |
| --- | --- | --- |
| Moderation PostgreSQL | Missing Moderation module/service. | Exact Post review publishes only after scoped fixture staff decision; wrong scope and deny-all runtime authority reject; one audit row is written. |
| Report intake/status | Missing report/status interfaces. | Pending target rejects; visible target/version/revision binds subject; matching and simultaneous same-key requests reconcile, changed intent conflicts, wrong version rejects; reporter-only status works and report does not suspend. |
| Revision decisions | Pending Profile name stays private; stale Profile version, wrong target kind, deleted Post and competing staff decisions were negative test inputs. | Exact Profile Name and Comment decisions apply through owners; rejected edits preserve accepted values; stale/deleted decisions roll back; concurrent decisions yield one winner and one audit row. |
| HTTP closure | Existing authenticated sessions exercised U15, U16 and U18 paths. | All remain 404; no staff or report route was opened. |

**Final automated checks:** Prisma validate PASS; 20 migrations current on local dev/test PostgreSQL with no schema diff; build PASS; lint PASS; unit **61/61 PASS**; PostgreSQL integration **83/83 PASS**; HTTP E2E **22/22 PASS**. Integration and E2E ran sequentially. The earlier Camera integration 71/72 observation remains unresolved evidence; these passing regressions do not mark it fixed. Gemini pilot remained `off`/`false`, CameraModule still uses fixture detection, and Git index was not changed.

## Conditional, Deferred and Blocked

- **Verified in scoped local tests:** Case and decision persistence, exact target/revision binding, owner-applied atomic projection, report deduplication, audit row uniqueness, stale/deleted denial and no automatic Account suspension.
- **Conditional:** The report/status and decision interfaces use fixture rules and staff proof. Production authority, audit custody, abuse thresholds, human screening/triage and evidence retention remain B8 obligations. M01 remains Conditional.
- **Blocked:** U15–U18 HTTP, U17 appeals, Avatar decisions, public UGC/Profile, policy acceptance/publication and any moderation-induced Account status route. U19 belongs to Identity. Media and deletion lifecycle remain B8/D04/C6 gates.
- **Deferred/Pending:** B3 completion, Manual/device verification, real AI, production TTS, external storage/moderation and Flutter integration. V08/L07 remain Blocked for C6 Data Lifecycle review.

**Owner gate history:** Owner accepted this scoped result and authorized C5.4. Current status is recorded in [C5.4 evidence](PHASE_C5_4_COMMUNITY_FEED_INTERACTIONS.md).
