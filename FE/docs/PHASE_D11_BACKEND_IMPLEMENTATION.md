# D11 Backend-first — isolated harness evidence

D11 update • [D11 C12–C14 evidence and runbook](PHASE_D11_C12_C14.md) supersedes the prior C12–C14 decision batch and five-route checkpoint below. All three decisions were approved. Historical test results remain unchanged.

## D11 Combined Owner Review • 2026-12-22

**Conditional Pass for the isolated Backend harness.** The Owner approved the [Rules v1 text](PHASE_D11_LOCAL_COMMUNITY_RULES_DRAFT.md), [Terms and Privacy v3](PHASE_D11_LOCAL_TERMS_PRIVACY_PROPOSAL.md), C09–C11, the seven-day test appeal window and the design of U15a. No Community or staff runtime was enabled. No change to D10 v2, human consent, development data, Flutter UI, Preview or cloud configuration.

### What the tests establish

| Area | Evidence and boundary |
| --- | --- |
| M07/M08 • U01/U02/U06 | The isolated Nest harness reads the three approved texts from the Markdown quote blocks, normalizes line endings and checks their SHA-256 digests. The positive synthetic flow uses only test policy identifiers. There is no positive v3 consent record. Both M08 and Community access require matching Account registration evidence even when the Rules version stays the same. Contributors and viewers are checked. The author projection has only Account ID, accepted display name and nullable Avatar. Accepted Post/Comment projections expose the accepted revision ID separately from the mutable object version. |
| C09 • U15 | An observed Post or Comment identifies the subject of an Account report. Issuance requires an eligible reporter in the current context, an eligible author, live matching language, exact accepted revision, version and visible thread. A viewer cannot obtain a new reference for a blocked thread. A report on an Account cannot trigger a content decision or suspension. The private receipt contains only ID and status. The reporter and submission key identify a repeat per B6. Reusing a key with a changed intent conflicts. New evidence uses a new key. |
| C10 • U15a | [HTTP design](PHASE_D11_PROPOSED_OPENAPI_DELTA.json) only. The [internal service](../../BE/be-db/src/modules/moderation/moderation-safety.service.ts) generates 32 random bytes, persists a digest bound to the viewer Environment and context version, and checks the original reporter, subject, origin and accepted revision. The reference expires at 24 hours inclusive. A prior reference can be used after block or hide. It never returns the hidden text. Superseded or deleted evidence cannot restore a target. Expiry rejects use without waiting for a sweep. Physical expiry purge is explicit in the harness. No runtime scheduling or deadline SLA is claimed. |
| C11 • triage | The [triage service](../../BE/be-db/src/modules/moderation/moderation-appeal.service.ts) locks the report. The clock starts at report creation. Child safety and credible threats use 24 hours, other cases use 72 hours. The first classification and an escalation retain separate reviewer, authority, time and deadline records. A replay cannot relax a deadline. The overdue flag compares the recorded action with its due time. These tests do not prove staff capacity. |
| U16/U17 • appeal | The affected, signed-in Account can contest a rejection or hide decision in the harness. The configurable window is seven days from the decision, excluding the endpoint. The three test reason codes are provisional. A case lock and partial unique index keep OPEN and REVIEW_REQUIRED in the same unresolved set. Independent review rejects ordinary, conflicted and original reviewer authority. REVIEW_REQUIRED records routing and reviewer audit only. No final reversal, automatic reinstatement, website appeal or staff endpoint exists. U16 is a private individual lookup, not a complete paginated case list. |
| Cleanup | Test migrations `20261222190000_d11_report_reference`, `20261222191000_d11_appeal_harness` and `20261222192000_d11_triage_harness` add metadata without copying UGC. Revision removal cascades to live references. A deleted thread detaches Account cases by source revision even across authors. Triage follows case deletion and appeals follow decision deletion. The C6.4 clocks still apply, including the Account precedence rule. Tests cover deletion before reference expiry, triage purge at 90 days from a live undecided report and appeal removal with the decision. Production purge, backup and provider evidence remain open. |

### Regression and diagnostic record

The first focused PostgreSQL run failed 3 of 15 tests. A later ordinary triage relaxed the urgent deadline, an unresolved appeal could receive a second ID, and a pre-switch reference still created a report. After correction 15/15 passed. Adding the third-Account Comment test exposed new issuance behind a blocked parent Post. The HTTP projection test exposed the missing accepted revision. Both passed after correction. Private appeal lookup initially failed because the method was absent. The final Moderation run passed 16/16. The policy-change test failed when the old Rules action alone still admitted the viewer, then passed with independent Terms and Privacy checks, 4/4 HTTP harness tests.

Earlier setup evidence includes a teardown failure with a remaining block relation. The synthetic fixture removes its block relations before Account teardown and disconnects in a finally block. No global database reset, test skip, sleep or timeout increase.

| Local check | Result |
| --- | --- |
| Prisma generate, validate, status, schema diff | Pass on isolated `lingolens_test` at loopback port 55433. 34 migrations applied, schema diff empty. No development deployment. |
| Nest build, lint, Jest unit | Pass, 79/79 across 27 suites |
| PostgreSQL integration then HTTP E2E | Pass, 162/162 across 18 suites then 35/35 across 3 suites. The suites ran sequentially. |
| Static contract checks | [D11 checker](../../BE/be-db/scripts/check-d11-harness-contract.cjs) initially found 107 rather than 108. After the design amendment, B6 and D6 match all 108 unique IDs and method/path pairs. Harness 5/5, D11 local block adapter 3/3. C7.2, D7, D9A, D9B/C, D9D and D10 scoped checkers passed. The overlapping checks are not additive. |
| Flutter, Android, visual comparison | No Flutter edits in this continuation. No new visual comparison or Android Pass. Runtime Community is gated. Earlier adapter and Preview evidence remains historical. |

### Release boundary and next decisions

1. Keep the [scoped handoff](PHASE_D_BACKEND_HANDOFF.md) at 53 of 108 designs. U15a is a new Conditional design. The five [HTTP harness operations](PHASE_D11_HARNESS_OPENAPI.json) and [proposed safety routes](PHASE_D11_PROPOSED_OPENAPI_DELTA.json) are outside it. U13a/b/U14 remain adapter/test only.
2. The current I05 stores actions on the registration attempt and clears the pending claim link on completion. A runtime proof needs an authoritative Account binding. Recommended next decision is to authorize an Identity-owned, deletion-aware binding at successful I05 for the separate D11 instance, with no v2 backfill or inference from a matching email. Before connecting Flutter, require explicit v3 actions, separate M08, age and session validation, and a published Rules provider. No human registration or policy activation occurred here.
3. Keep U15a HTTP closed until B8 privacy, rate limits, redacted logs, cleanup scheduling and abuse controls have evidence. Use only a visible author projection and U14 relation version. Get a reference before blocking if the user intends to report. Do not make blocking depend on a successful report. Keep references in memory and discard them on logout, context change or expiry. Never populate targets from Preview.
4. Keep U17–U19 and real staff authority closed. Final disposition, grounds, independent review and notification delivery need separate authority and retention review. No learner staff screen. Flutter activation, Android testing, visual regression, QG-01 monitoring, B3/B7/B8, D9 pending cases and production obligations remain open. D12 has not started.

### Owner decision batch for the next D11 work

| Decision | Recommended boundary | If deferred |
| --- | --- | --- |
| C12 • Account-bound registration proof | Authorize a separate test-only Identity change. At successful I05, atomically link the completed registration evidence to the newly created Account. Verify Terms accepted and Privacy presented for the exact v3 pair through Identity. Rollback must leave no binding. Remove the link with Account cleanup. No lookup by email, migration of v2 consent or change to the Rules-only Profile table. | M07 read tests and negative authorization tests remain usable. Real v3 access stays closed. |
| C13 • D11 activation prerequisites | After C12, verify an isolated loopback instance with test DB, separate secrets and human registration actions for A/B/C. Keep public posting, staff and safety HTTP closed. Require explicit publication approval and B8 evidence before connecting Flutter. | Keep the five controllers in the automated harness only. |
| C14 • Safety follow-up | Approve a separate test-only HTTP and cleanup increment for U15a/U15/U16. Test expiry purge scheduling, rate limits, reference redaction and private pagination before any handoff. Keep appeal disposition, restriction changes and real staff authority subject to separate review. | Keep the internal safety interfaces and the existing manual reporting channel. |

## Historical C01–C08 checkpoint

The sections below preserve the earlier counts and pending decisions as they stood before C09–C11.

C01 approved Rules v1 text only; C02 direction approved, full Terms/Privacy v3 still awaiting text approval. C03 authorizes M07/M08 and U01/U02/U06 implementation/tests, not runtime activation. C04 approves visible Backend `author.accountId` after privacy review. C05 authorizes Post/Comment report tests and further safety design. C06 UI exceptions are conditional. C07 permits staff/triage/appeal/audit harness verification, keeps runtime deny-all. C08 permits synthetic A/B/C in test DB only.

### Earlier implementation

- Profile `CommunityPolicyService`: complete current policy read, unavailable-text fail closed, exact Rules version acceptance, original session required and rechecked under Account lock, same-version concurrent replay returns one receipt. Uses existing `ProfilePolicyAction`; no migration. Test-only actions represent simulated consent in isolated automated tests, never human consent or a development Account record.
- M07/M08 controllers and validated request DTO, plus U01/U02/U06 read controllers reusing Community/Environment public interfaces. Errors distinguish 401 session, 403 eligibility, 409 policy/context, 428 context precondition, 404 hidden target and 400 validation.
- Controllers are **not registered** in ProfileModule/CommunityModule/AppModule. Only the isolated HTTP harness registers them. D10 v2 config and runtime Rules `null` remain. No policy text is activated or copied into runtime.
- U02 author projection review: only Account ID, accepted display name and null Avatar; no email, age, private learning fields or staff/report evidence. HTTP test checks explicit projection and reciprocal blocking without affecting a third Account.
- [Harness OpenAPI](PHASE_D11_HARNESS_OPENAPI.json) is separate from the live U13 overlay. `node scripts/check-d11-harness-contract.cjs` checks five route signatures, session markers and absence from runtime registration. It is a scoped static checker, not complete semantic OpenAPI verification.

### Earlier RED–GREEN and limits

Policy integration initially failed because the new service was absent. Setup failures then exposed missing verified-email timestamp and exact seven-day session constraint; fixtures were corrected, without changing database constraints. Final focused policy tests: 3/3.

HTTP harness initially failed because controllers were absent. A setup failure exposed the age timestamp constraint, corrected in test fixture. Focused HTTP tests cover real AuthSessionGuard, explicit acceptance, stale version, Account/Environment isolation, minor rejection, missing context, hidden targets, accepted public author projection and block. A dedicated malformed Environment UUID assertion reproduced **500 instead of 400**; `ParseUUIDPipe` fixed the ingress validation. No timeout, sleep, skip or weakened assertion was added.

The existing C5/C6 report/moderation regression covers Post/Comment report dedup, no suspension from report, exact scoped staff proof, late/deleted revision rejection, concurrent decisions and retention. This does not implement triage operations or appeal U17; those still need approved deadline/grounds/authority contracts. Fixture staff proof exists only in tests.

No Flutter source changed in this increment. Existing layout/Theme/Preview therefore has no new UI delta to compare. Live Community Visual Regression and Android Manual Verification remain Pending until runtime is approved. No screenshot Pass is claimed.

### Earlier safety decision batch, superseded above

| ID | Proposed contract / recommendation | Gate |
|---|---|---|
| C09 Report Account | Extend U15 with `targetKind=ACCOUNT`, Backend-projected target Account ID plus the observed accepted Post/Comment reference/revision, approved reason and submission key. Resolve ownership/status server-side; one report never suspends. Reject self/unknown target, private evidence in response and arbitrary UUID discovery. U16 remains reporter-only. | Owner must approve target semantics and B8 evidence/retention before schema or HTTP changes. Existing POST/COMMENT tests continue independently. |
| C10 Report after Block/Hide | Prefer a purpose-bound, expiring Backend reference issued while the reporter could legitimately see the exact accepted revision. On intake, verify reporter binding, original visibility and revision without returning hidden text; block/hide alone must not erase the ability to report. Deleted/expired data follows retention and must not be resurrected. Alternative: manual support channel until a reference contract exists. | Need Owner/B8 decision on reference lifetime, issuance, replay and erasure. No reference or route implemented. |
| C11 Appeal/triage | Keep U17 runtime closed; approve eligible appellant, appeal window, allowed grounds, one-open-appeal rule, reviewer independence and audited disposition before implementation. Existing internal case/decision/retention tests do not prove this missing lifecycle. | No deadline or staff authority invented. Local harness for the eventual contract may use synthetic staff proof only. |

### Earlier handoff

Final verification (2026-12-22): Prisma validate Pass, test DB migration status 31 migrations/up to date, schema diff no difference, Backend build/lint Pass; unit 79/79, integration 158/158, then HTTP E2E 34/34. Integration/E2E ran sequentially. Harness contract checker 5/5 and existing U13 checker 3/3 Pass. Git index remains empty; no stage/commit/push. No test timeout or unclean worker exit occurred in these final runs; QG-01 and historic failures remain open/accepted risk as before. No Flutter change or new visual state was introduced, so no new Flutter build or visual Pass is claimed.

Full v3 text is in [Terms/Privacy proposal](PHASE_D11_LOCAL_TERMS_PRIVACY_PROPOSAL.md). Owner text approval does not silently modify the active D10 v2 configuration. Runtime activation still needs policy publication, explicit human consent, B8 abuse/age-review/moderation/retention gates and bounded feed work. UI exceptions remain conditional; no Flutter Community integration proceeds through a bypass. Runtime scoped handoff stays 53/107. D12 has not started.
