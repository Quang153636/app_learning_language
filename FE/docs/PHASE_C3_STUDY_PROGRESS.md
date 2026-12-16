# Phase C3 — Study & Progress scoped implementation

**Later Authentication update (2026-12-16):** O-C-AUTH-01–03 approved Backend-owned Authentication, and the [first local Auth slice](PHASE_C_AUTHENTICATION_FOUNDATION.md) now supplies an `auth_session` table and a runtime guard for Auth routes. The earlier statements below about an absent Authentication session describe the C3 test snapshot at its acceptance date. Study persistence, assessment/credit and C3 business routes still have no end-to-end original-session binding and remain Blocked; C3 stays In Progress.

**Status (2026-12-16): Scoped Local Verified — Owner Accepted; C3 In Progress.** The owner accepted only the verified subset and its 19/19 unit, 28/28 real PostgreSQL integration and 3/3 HTTP E2E evidence. C2's verified subset is Owner Accepted while C2 remains In Progress. C0/C1 remain Completed — Owner Accepted (Local Verified). B3 Authentication and the final provider gate remain unresolved. This file records implementation evidence, not a claim that Study/Progress or C3 is complete. The [Authentication dependency review](PHASE_C_AUTHENTICATION_DEPENDENCY_REVIEW.md) proposes an owner decision and implementation order; no Authentication option is approved by that review.

## Dependency decision

B1.6/B1.7, B4 Study–Progress ownership, B5 `study_session.origin_session_id`, B6 S01–S07/P01–P05 and B8 require an actual LINGOLENS auth session, exact account/environment/context, and one transaction for accepted assessment and credit. C1's `AuthorizedAccountActor` is an internal, future-authentication seam; only tests construct fixtures. There is no production `auth_session` table or session verification yet. Therefore C3 does **not** create a persistent Study session, question, assessment, credit or Progress projection and does not expose business routes. A fake session FK or client-provided actor would weaken the approved gate. The scoped work below remains provider-independent and cannot award real XP or Goal credit.

## Implemented local scope

| Owner | Interface and invariant | Evidence and limit |
| --- | --- | --- |
| Progress | `LearningCalendarService.currentDay` opens an account-owned logical day under an Account row lock; server clock controls inclusive start/exclusive end. `changeTimezone` queues one change at old-zone midnight; the transition ends at the first new-zone midnight at least 24 real hours later. Ordinary DST days retain actual 23/25-hour duration. Historical rows are not relabeled. | New `learning_day` table and real PostgreSQL tests. A transition day is persisted even if no activity occurs. Missing ordinary inactive days receive ordered ordinal positions but no empty row. Calendar reads and timezone actions are internal only; full P04/P05 response and production session guard remain pending. |
| Progress | `changeGoal` checks Active Account and exact owned live Environment, 5/10/20, expected version, then stores next-logical-day pending value. Selecting current goal cancels pending change. Opening that day applies the last pending value; conflict and boundary activation are serialized. | Real PostgreSQL tests, including concurrent edits and stale version at day boundary. Internal E04 behavior only; no public route, historical `environment_day` Goal snapshots or Progress metrics yet. |
| Progress domain | `dailyCredit` computes distinct items/day, 5 XP each up to 100, and 5/10/20 completion from already accepted item identities. `projectItem` replays effective assessments in original learning order, four states, material-version reset and 1/2/7-day due. `projectStreak` counts consecutive completed logical ordinals and preserves yesterday's streak as at-risk on an incomplete current day. | Unit tests follow B1.7 worked examples and R2. These are pure policies over **trusted accepted facts**, not a write path, durable aggregate or authorization decision. They cannot be used for production credits until S03's real Study–Progress transaction exists. |
| Study domain | `planFlashcards` forms up to 20 frozen term/meaning/reading/example snapshots from complete same-Environment saved candidates, prioritizing never reviewed then oldest review with stable item-ID ties. | Unit tests. The caller must supply authorized live candidates and trusted review facts. This planner does not create a session, reveal proof, accepted rating or Quiz question. Semantic distractor safety cannot be inferred from string difference alone. |

**Migration:** `20261215223000_c3_learning_day` adds one B5-derived table with account FK, unique account/ordinal and account/start, interval and label checks, account/end index, and non-overlap exclusion. The `btree_gist` extension was installed on local PostgreSQL 18.7 test/development instances for the exclusion constraint. Managed deployment privilege/compatibility remains unverified. Existing C0–C2 tables were reused and no Authentication schema was invented.

## Test evidence and TDD classification

| Behavior | Focused RED | Focused GREEN | Class |
| --- | --- | --- | --- |
| Ordinary DST and east/west transition boundaries | `npm test -- --runInBand day-boundaries.spec.ts`: 2 assertions failed at `NOT_IMPLEMENTED` | Same command: 2/2 pass; later fall-DST case passed | TDD Verified for first two; fall-DST Test-after |
| Account day, pending Goal, timezone transition | `npm run test:int -- learning-calendar.int-spec.ts`: 2 assertions failed at application `NOT_IMPLEMENTED` after test migration/client setup | Same command: 2/2 pass | TDD Verified |
| Stale Goal version exactly at day boundary | Same focused integration command: stale version was incorrectly accepted | Same command: 3/3 pass after moving Goal read after day opening | TDD Verified regression |
| Concurrent Goal edit, foreign ownership and westward transition with pending Goal | Added after service behavior; focused integration command passed | Same command: 6/6 pass | Test-after |
| Distinct item/day XP, state/due and original-order replacement | `npm test -- --runInBand progress-policy.spec.ts`: 3 assertions failed at `NOT_IMPLEMENTED` | Same command: 3/3 pass | TDD Verified |
| Per-Environment Streak continuity | Same focused unit command: new assertion failed at `NOT_IMPLEMENTED` | Same command: 4/4 pass | TDD Verified |
| Flashcard plan selection and incomplete/cross-Environment rejection | `npm test -- --runInBand flashcard-plan.spec.ts`: 2 assertions failed at `NOT_IMPLEMENTED` | Same command: 2/2 pass | TDD Verified |
| Nest clock provider registration | `npm run test:e2e -- --runInBand`: 3 failures because Nest could not inject a bare function | Same command: 3/3 pass after explicit clock provider | Regression fixed; test-after |

Final checks: `npx prisma validate` passed; Prisma Client generation passed; the C3 migration deployed to separate development and test PostgreSQL databases; `npm run build` and `npm run lint` passed; unit **19/19**, real PostgreSQL integration **28/28** (22 pre-C3 + 6 C3), HTTP E2E **3/3** passed. Test fixtures never create a production login/session. No Flutter, Cloud AI/TTS, public business route, package dependency or Git structure was changed. The installed dependency advisory triage from C1/C2 remains open before external deployment.

## Acceptance and operation coverage

| Requirement / B6 operation | Verdict | Next owner or gate |
| --- | --- | --- |
| B1.7-R1 logical day boundary, east/west transition, DST; E04 pending Goal semantics | **Local Verified internal subset** | P04/P05/E04 public execution requires B3 session and B6 guard; environment-day snapshots and historical metrics join S03. Add wider IANA/timezone dataset and concurrency tests before production. |
| B1.6-04 Flashcard saved-item selection and frozen content preparation | **Local Verified pure subset** | Study session persistence, original-session binding, source membership and immutable question storage require B3 + C3 continuation. |
| S01–S07 Flashcard/Quiz session, reveal, assessment, replacement, lifecycle, history, receipt | **Blocked** | B3 real `auth_session`/provider-independent session verification and B5/B6 session FK/receipt. S03 must prove a single PostgreSQL transaction with Progress credit; D07 requires defensible four-language distractors. |
| P01/P02, Progress current state/due, XP, Streak, Home/Profile projections | **Blocked runtime; pure formula verified** | Study assessment source, `environment_day`, `daily_item_credit`, `vocabulary_progress`, rollback/race tests and auth guard. No displayed or stored reward is currently generated. |
| L01 state/`reviewDue` filters; V07/V08 material edit/delete; L07 Collection deletion | **Blocked** | Durable Progress/Study invalidation and B8 D04 history/redaction/deletion policy; current C2 membership removal remains locally verified. |
| V01–V05 production draft/generation/save | **Blocked** | C4 Camera provenance, real session/context and B7 provider/free-tier gate. |

**C3 verdict:** Scoped Local Verified — Owner Accepted, **C3 In Progress**, not full Local Verified or Completed. No full Study–Progress acceptance transaction, Quiz, persisted assessment, actual daily credit, cross-device session behavior, deletion/history or production Authorization has been verified. Keep C2 In Progress; pass the exact blockers to the next authorized C3 continuation. C4 may be planned using this handoff, but no C4 work begins under this task.
