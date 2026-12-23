# D11 — Community and Moderation scoped local evidence

D11 C12–C14 • [D11 C12–C14 evidence and runbook](PHASE_D11_C12_C14.md) supersedes the earlier preconditions and contains the current readiness matrix. D10 and Preview are unchanged.

D11 C01–C11 • [D11 harness evidence](PHASE_D11_BACKEND_IMPLEMENTATION.md) supersedes the earlier decision requests below. The Owner approved Rules v1 and D11-only v3 texts. Five routes remain test-only. Account reports, pre-hide references, triage and independent appeal intake run inside PostgreSQL tests. U15a brings the design catalog to 108 and leaves the scoped handoff at 53. No live Community or staff release.

**D11 Backend-first review package, 2026-12-22:** The Owner requested the complete policy texts and one decision batch before any new runtime work. [Rules v1 full draft](PHASE_D11_LOCAL_COMMUNITY_RULES_DRAFT.md), [Terms/Privacy v3 full proposal](PHASE_D11_LOCAL_TERMS_PRIVACY_PROPOSAL.md), [C01–C08 decision batch](PHASE_D11_COMPLETION_OWNER_DECISION_BATCH.md), [Backend-first dependency plan](PHASE_D11_BACKEND_FIRST_PLAN.md) and [design-only OpenAPI delta](PHASE_D11_PROPOSED_OPENAPI_DELTA.json) are the review artifacts. The v3 proposal limits Community text sharing to separate synthetic Accounts in a loopback test instance and PostgreSQL test database; it does not permit Internet/public posting. D10 v2 continues to run, Rules version remains `null`, no consent was recorded, and staff runtime remains deny-all. No Backend/Flutter source, migration, database data, policy configuration, UGC or Git index was changed in this pass. The existing U13a/b/U14 adapter/test handoff remains 53/107; no further HTTP operation is handed off. RED–GREEN and full regression await approved implementation scope; prior results below are historical, not a rerun claim.

**D11 Completion design overlay, 2026-12-22:** [Full local Community Rules draft](PHASE_D11_LOCAL_COMMUNITY_RULES_DRAFT.md) and the [readiness/Owner Decision Batch](PHASE_D11_COMPLETION_OWNER_DECISION_BATCH.md) now cover B1/B6/B8, the D10 Terms/Privacy posting conflict, missing UGC/report/staff HTTP contracts, a legitimate block-target Account ID, minimal UI exceptions and isolated synthetic tests. This is a design review, not publication or new runtime verification. The D11B adapter/test result below stays intact; no additional HTTP route, Flutter UI, policy version, fixture data or staff authority was activated. D11 remains at Owner Decision/Combined Review Gate; D12 has not begun.

**Completion verification:** The D6 Backend–Flutter matrix still has **107 rows and 107 distinct operation IDs**. `node FE/scripts/check-d11-local-api-contract.cjs` passed 3/3; read-only source inspection confirms runtime Rules version remains `null` and Moderation authority remains deny-all. `git diff --check` passed and `git diff --cached --name-only` was empty. No application source, migration or test was changed in this design completion, so TDD and a new full regression are not applicable; the prior D11 regression below remains historical evidence, not a rerun claim.

**Date:** 2026-12-22. **Gate:** D11 Combined Owner Review. D10 is Owner Accepted — Scoped Android Local Verified only for behavior the Owner exercised. The Owner moved Community/Moderation from D6's proposed D12 slot to D11; Notifications remains for a later decision. The B6 inventory stays at 107 operations.

## Increment and coverage

| Slice | Operations | Result | Gate |
|---|---|---|---|
| D11A readiness | M06/M07/M08, U01–U12 | Backend runtime has no published Community Rules. Feed/detail/comment/interaction services are fixture-only internal interfaces. Flutter Community is Preview-only; no public UGC route was opened. | Blocked by Rules, age acceptance, B8 abuse/media/moderation/retention. |
| D11B Account blocks | U13a/U13b/U14 | Owner approved exactly three existing HTTP routes for a typed Flutter repository and mocked transport tests. No runtime button or target Account discovery was added. | Adapter/test Verified; UI and Android Pending; production B8 Conditional. |
| D11C reporting | U15/U16/U17 | U15/U16 are internal only; U17 absent. No report UI/runtime or publication. | Blocked by HTTP, Rules, reason/proof/privacy policy, B8. |
| D11D staff | U18/U19 | U18 is internal fixture only; runtime staff authority denies all. U19 absent. | Blocked by staff authorization/audit, HTTP, B8. |

## Contract and implementation

U13a `PUT /api/v1/me/blocked-accounts/{accountId}` returns `BlockState` and `ETag`; U13b `DELETE` returns 204 and `ETag`; U14 `GET /api/v1/me/blocked-accounts` lists active own relations or reconciles an exact target. The controller requires opaque session and `"block-N"` `If-Match` for mutations. The Community module owns account-wide reciprocal block policy and relation versioning. The Flutter `CommunityBlockRepository` seam and its remote adapter validate target IDs, pagination, response shape and ETag, propagate 412, and do not retry mutations or cache Account data. The `204` transport decoder now preserves ETag so U13b can validate it.

[D11 OpenAPI overlay](PHASE_D11_LOCAL_OPENAPI_OVERLAY.json) and `node FE/scripts/check-d11-local-api-contract.cjs` check the exact three B6 signatures, controller guards and DTOs. The C7.3 30/30 checker is historical and does not cover these routes. The cumulative scoped handoff ceiling moves from 50 to **53/107**, with only these three added as adapter-only operations.

## RED–GREEN and verification

| Behavior | Test seam | RED evidence | GREEN evidence | Status |
|---|---|---|---|---|
| U14 own list and exact inactive relation | Flutter repository over mocked HTTP | Focused test could not compile: repository absent | Focused 4/4 pass | TDD Verified |
| U13a/U13b version and 204 ETag | Same | Focused test failed: D0 204 decoder discarded ETag | Focused 4/4 pass | TDD Verified |
| Malformed payload, invalid target, stale 412 without retry | Same | Repository absent | Focused 4/4 pass | TDD Verified |

**Full regression, final checkpoint:** `flutter analyze` 0 issues; `flutter test` 217/217; Preview `flutter test --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` 502/502; Android debug APK build Pass. Backend `npm test -- --runInBand` 79/79 unit; `npm run test:int -- --silent` 155/155 PostgreSQL integration; then `npm run test:e2e -- --runInBand --silent` 31/31 HTTP E2E. Backend build and lint Pass. Contract checks: C7 30/30, D7 10/10, D9D 2/2, D11 3/3. The first Flutter analyze run found two style diagnostics in newly added D11 code; both were corrected and the subsequent analyze was clean. `dart format` was run on all changed Dart files. Existing Backend C5.2 tests cover reciprocal blocks, stale relation versions, self-block and Account isolation; they are not evidence of public Community readiness. No real Community data was published or mutated.

## UI and Visual Regression

No D11 widget, route, static text, layout, icon, Theme, animation or Design System source changed. Community Preview continues to use its isolated fixtures; local Home still has no Community runtime entry. UI diff for D11 is zero, so no new visual state is asserted. A before/after screenshot of a live Community runtime state is unavailable while Rules/HTTP gates block that state; this is **Visual Regression Pending**, not a pixel Pass. Android Community operation and manual verification remain Pending.

## Owner decision batch for later runtime

1. Approve current Community Rules text/version, publication M07 and explicit acceptance M08, with age review and B8 abuse/retention proof. Recommendation: keep public UGC closed until all pass; declaration of adulthood alone cannot grant access.
2. Approve a legitimate public Account ID source and minimal block/unblock UI affordance. Recommendation: do not use Preview IDs or arbitrary target entry; retain adapter-only U13 until the source and UI exception are approved.
3. Approve accepted-only Feed/Detail projection, report reasons, reporter privacy, appeal/status and public HTTP. Recommendation: open reads after Rules/moderation gates, then interactions and reports; never expose Pending/Rejected/deleted revisions.
4. Approve staff role proof, scoped session, audit and decision route separately. Recommendation: preserve runtime deny-all; no ordinary Account promotion.
5. Confirm the future Notifications slot after the Owner-directed D11 reorder. No D12 work started here.

**Android checklist now:** start the local Backend on loopback, connect the approved device, run `adb -s 127.0.0.1:7555 reverse tcp:3000 tcp:3000`, then from `FE/` run `flutter run -d 127.0.0.1:7555 --debug --dart-define=LINGOLENS_ENABLE_LOCAL_API=true --dart-define=LINGOLENS_API_BASE_URL=http://127.0.0.1:3000/api/v1`. Do not set the Preview flag. With an approved synthetic Account, confirm learning routes still work, the Community runtime entry does not expose a fixture Feed, and there is no block/report/staff control. This is a negative gate check, not Community Manual Verification Pass.

**Android checklist after later gates:** with a synthetic eligible Account, inspect accepted Feed/Detail; verify reciprocal block visibility, exact own relation state and stale 412; verify reporter-only status and no staff action for an ordinary Account. At this checkpoint there is no authorized runtime Community UI to execute this later checklist.

**Standing limits:** B3/B8, Community Rules, public UGC, staff authority, moderation media/retention, QG-01, AI/TTS production and unconfirmed D9/D10 manual cases keep their prior states. No Cloud call, billing, public post, consent bypass or Git index change. No Production Verified claim.
