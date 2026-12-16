# LINGOLENS — B4 Backend Architecture Quality Gate

**Current status (2026-12-14, Asia/Saigon): Completed — Owner Accepted (Conditional Pass).** The owner accepted the verdict below and separately authorized B5 to begin with conditional scope. This gate reviews the owner-approved design baseline in [PHASE_B4_BACKEND_ARCHITECTURE.md](PHASE_B4_BACKEND_ARCHITECTURE.md). It is a documentation/architecture gate, not an implementation, provider, database, security, AI-quality or production gate. B3 remains **Partially Completed — Owner-approved Deferral**. Firebase Authentication remains preferred but unconfirmed; P1/I1/D1, unfulfilled F01–F07 and the final B3 gate remain unresolved. CG-B3-01 stays Owner Accepted — Limited Pass; Cloud F02 6 Pass/2 Fail and CG-B3-P1-02 Fail remain unchanged evidence.

## 1. Authority, owner decisions and scope

The owner approved **O-B4-01, O-B4-02, O-B4-03, O-B4-04 and O-B4-06**, and **conditionally approved O-B4-05 only for Authentication responsibility boundaries**. The owner also approved `modules/`, `flows/`, `platform/` organization subject to actual need, plus three corrections: `profile/` instead of `profile-settings/`; Moderation owns decisions while Community owns effective visibility; Progress owns Daily Goal/pending Goal/learning-day calendar while Environment owns identity and active context. The B4 baseline records these as accepted architecture. Concrete Authentication provider/adapter/credential flows are **Open**, not part of the approval.

The audit read the current B4 design, the owner-accepted [B1 decisions](PHASE_B1_DISCOVERY.md), [Overall B1 audit/D01–D11](PHASE_B1_OVERALL_QUALITY_GATE.md), [B2 specification](PHASE_B2_FUNCTIONAL_SPEC.md), [B3 decisions/evidence](PHASE_B3_TECHNOLOGY_EVALUATION.md), and actual `BE/be-db/` scaffold/topology under the applicable AGENTS.md. Figma and Phase A preview fixtures were not promoted to Backend rules. No Backend module, Prisma schema or API contract exists yet.

## 2. Criterion-level Quality Gate

`Pass` below means the **architecture document** satisfies that criterion. `Conditional` means its design direction is accepted but a named dependency prevents unconditional B4 approval. `Deferred` means the criterion requires a later Stage's implementation/evidence. No runtime result is inferred from a design diagram.

| Criterion | Status | Evidence and limits / completion condition |
| --- | --- | --- |
| B1 coverage: ten approved groups | **Pass — documentation** | B4 ownership/trace table names all B1.1–B1.10; scope excludes unapproved previews. Rechecking code behavior belongs Phase C/D. |
| B2 coverage: 43 distinct Use Cases | **Pass — documentation** | A01–A10, E01–E04, C01–C03, V01–V03, L01–L04, S01–S03, P01–P03, U01–U06, M01–M04, N01–N03 appear once in B4 traceability. IDs map to accountable owners, not yet to code/API. |
| Eight cross-feature flows | **Pass — documentation** | B4 records all eight B2 flows with success/invalidation boundaries. Environment and Vocabulary cross-owner operations receive explicit public-operation paths. |
| Module boundaries and data ownership | **Pass — design** | Eleven modules, narrow public operations, module-private repositories; Profile, Goal and moderation ownership corrections applied. B5 must assign physical data/constraints; Phase C verifies source imports. |
| Dependency direction and communication | **Pass — design** | Updated acyclic module graph and coordinator/platform table. No reverse Community→Moderation or Environment→Progress dependency, no direct cross-module repository access and no `forwardRef` workaround. A diagram is not source verification. |
| Study assessment + Progress effects and Environment + Goal | **Conditional** | B4 requires one **real same-store transaction scope** for each acceptance; module repositories remain private. B5 must design Prisma transaction/constraint/version mechanism and real PostgreSQL tests must verify it. An event after commit cannot replace required atomicity. |
| Vocabulary edit/delete, Study invalidation and history | **Conditional** | `vocabulary-change` synchronizes material edit with Progress state or delete with Library membership; Study checks revision/deletion before accepting results. B5 must prove deletion/revision/concurrency and D04/D07 retention behavior. |
| Account/environment lifecycle, authorization and late work | **Conditional** | Identity revokes access first; exact environment/context identity gates Camera/Vocabulary/Study/Notifications; coordinators and owner cleanup are specified. B5/B6/B8 must prove physical constraints, user-visible status, deletion and retries. Provider-side account lifecycle remains B3-blocked. |
| Durable jobs and external integration | **Conditional** | PostgreSQL-backed intent, module-owned handlers, bounded retry, expiry/cancel/reconciliation and at-least-once semantics are specified. B7/B8 choose providers/runner and verify delivery, cleanup deadlines, privacy and cost. No exactly-once or provider deletion claim. |
| Authentication responsibility boundary | **Conditional** | Internal identity, opaque LINGOLENS sessions, evidence validation and owner authorization are defined. O-B4-05 approval stops there. Final provider, P1/I1/D1/F01–F07 and credential/linking/deletion adapter are **Blocking for unconditional B4 Pass** and for production Auth design. |
| Testing architecture | **Pass — strategy; execution Deferred** | Unit/public-seam, real-PostgreSQL integration, HTTP cross-flow, worker/adapter and dependency tests are specified. No product test was run. Phase C/D and real provider gates supply evidence. |
| D01–D11 and B5–B9 handoff | **Pass — routing; completion Deferred** | B4 and the handoff below preserve source, receiver and completion condition. B5–B8 are concrete design workstreams; the approved roadmap does not yet define a distinct B9 scope, so no B9 obligation is invented. Phase E remains release verification. |

**Coverage check result:** 10/10 B1 groups; 43/43 distinct B2 IDs; 8/8 cross-feature flows. The original B4 proposal contained three design inconsistencies: a possible Community↔Moderation cycle, unclear Goal ownership that could lead to Environment↔Progress coupling, and a pass-through Profile/Settings module. Owner-approved corrections are now in B4. The consistency review additionally specifies Vocabulary edit/delete effects, Environment/Goal creation, exact-context invalidation, Profile attribution/avatar moderation, policy/eligibility ownership and Account Deletion coordination. No new B1/B2 business decision is needed for these design clarifications.

## 3. Findings and classification

| Classification | Finding and disposition |
| --- | --- |
| **Blocking for unconditional B4 / concrete Authentication** | Final B3 provider and P1 Password Policy, I1 linking, D1 Apple revocation, unfulfilled F01–F07 and final B3 Quality Gate. They affect credential mutation, linking, provider evidence exchange and provider deletion/revocation. Receiver: B3 owner decision and compatibility gate. B4/Phase C cannot implement or approve the concrete adapter before fit is proved. |
| **Blocking for Conditional B4 verdict** | None found after owner-approved O-B4 decisions and the three corrections, **at the document-design level**. The verdict still needs Owner Acceptance; it does not automatically close B4. |
| **Resolved at B4 design level** | O-B4-01–04/06; O-B4-05 responsibility split only; module owners, one-way moderation, Goal owner, necessary coordinators, transaction requirement, durable-intent pattern and 43/8 traceability. Source behavior is not resolved by this label. |
| **Deferred technical/preproduction** | D01–D11 remain as registered in Overall B1, with receiving work and production gates below. B3 Auth unresolved items are separately tracked as blockers for the relevant design, not treated as D01 completion. |
| **Outside MVP** | Gallery/live/offline AI, public Collections, full social graph/chat, adaptive repetition/rewards, Dark/UI-language picker and unrelated notifications remain outside the approved scope. No Phase A preview changed this. |

### Consolidated Deferred routing retained from B1

The [Overall B1 register](PHASE_B1_OVERALL_QUALITY_GATE.md) remains authoritative for each item's source and full rationale. This compact handoff records the receiver and completion gate; a B4 document Pass does not resolve any of them.

| ID | Receiver | Completion condition / impact while unfinished |
| --- | --- | --- |
| D01 | B2/B3 system design → Phase C/D; B4 routes concrete data/API work to B5/B6 | Approve identity, schema, session and API mechanisms; prove atomicity, authorization and idempotency before production writes. |
| D02 | B8 security/operations with B2/B3 delivery design | Approve abuse, email/Push reliability and escalation controls before exposing Auth, AI or UGC at scale. |
| D03 | B8 privacy/security/operations → Phase E | Approve Terms/Privacy/support/ownership-review text, staff authority and web paths before registration/review launch. |
| D04 | B8 data lifecycle; B7 provider diligence; Phase E | Prove active, backup and processor retention/deletion scope before making full-erasure claims. |
| D05 | B7 AI design/evaluation with owner approval → Phase E | Approve measured four-language quality, uncertainty, latency and cost gates on representative data before Camera launch. |
| D06 | B2/B3/B7 design → Phase E Android/iOS | Verify image/audio geometry, permission and accessibility on Android/iOS before media acceptance. |
| D07 | B2/B3 design with B8 abuse/retention checks → Phase C/D/E; B4 routes physical details to B5/B6 | Verify Unicode/quiz equivalence, result order/replacement, DST transition and material-edit semantics under concurrency. |
| D08 | B1.8 owner content follow-up before topic control; B2/B3 consume | Approve optional Community topic labels before exposing that control; unlabeled posting remains valid. |
| D09 | B8 UGC/privacy/release → Phase E store verification | Approve 18+ review, staffing, moderation/appeal and current store declarations before Community launch. |
| D10 | B2/B3 design; B8 operations → Phase D/E | Verify scheduling, rolling limits, one inbox record, multi-device privacy, suppression and mandatory delivery escalation. |
| D11 | Phase E release verification | Complete historical iOS, screen-reader, artifact and full-state checks before MVP acceptance. |

## 4. Conditional B5 handoff — invariants, not schema

The owner has now accepted the B4 verdict and separately authorized B5 **within this conditional scope**. The table is the handoff to [B5 Database Design](PHASE_B5_DATABASE_DESIGN.md); it does not itself define tables, columns, Prisma models, ERD or migrations.

| Data owner and stable invariant | B5 must design/verify next | Remains Open or later gate |
| --- | --- | --- |
| Identity & Access: stable internal Account ID independent of provider; pending/Active/Suspended/deletion rights, scoped proofs and opaque LINGOLENS sessions | Account identity uniqueness, status/session revocation, proof single use/expiry and atomic state changes; owner-only access and concurrent last-method protection | Provider identity representation, credential storage/mutation, link/unlink behavior, proof exchange, provider deletion/revocation depend on B3 P1/I1/D1/F01–F07. No provider-specific schema is frozen. |
| Environment: exact owned ID, one per account/language, one active choice and context invalidation | Uniqueness, active pointer/replacement, stale-version conflicts, deleted-ID non-reuse and create/delete transaction boundaries | API request/version details B6; physical cleanup/retention D04/B8. |
| Progress: initial/current/pending Goal, logical day, timezone transition, result effects, XP cap and Streak | Initial Goal atomic with Environment creation; one logical day/Goal/XP ceiling, cross-midnight replacement, original result order/day, unique accepted effects and real transaction with Study | Timezone/DST, material-change and concurrency mechanisms D07; B6 visible outcomes. |
| Camera/Vocabulary: origin account/exact environment/request context, 60-minute image use, saved-item identity/revision and duplicate decision | Request uniqueness, cancellation/expiry, no late write, item deletion/revision guards, image cleanup intent and deadlines | AI/provider/image storage and processor retention D04–D06/B7/B8. Semantic duplicate determination remains a user decision under B1.4. |
| Library/Study: private Collection references, fixed session questions, one effective result identity/version | Same-environment membership constraints, no duplicate membership; result replacement without extra Goal/XP; source/item deletion invalidation; atomic Study→Progress acceptance | Four-script search/Quiz and ordering details D07; API/session contracts B6. |
| Community/Moderation/Profile: public attribution limited to accepted name/avatar, 18+ eligibility, block, origin, moderation decisions | Account/origin ownership, report/decision uniqueness, one-way visibility application, private/public separation, content deletion and late-notice suppression | Staff evidence/audit, UGC/age review and processor/retention D03/D04/D08/D09/B8. |
| Notifications/jobs: one inbox event, digest per account/logical day, Community rolling cap, device eligibility and durable intent | Event/delivery identity, unique inbox/digest effects, committed intent, worker retry/cancel/lease and concurrent updates | Transport/runner and operations D02/D10/B8; Push/email provider choice and real delivery verification. |

**Stage routing:** B5 owns physical data/transaction/constraint design and real PostgreSQL verification plan. B6 owns REST/OpenAPI request identity, error, version, retry and status contracts. B7 owns AI/TTS/media-provider selection and measured quality; B8 owns auth/security/privacy/retention, worker/deployment and operations. B9 has no separately approved scope in the current roadmap; a future owner decision must define it before assignment. Phase C/D/E implement and verify only approved designs, including D01–D11 production/release obligations.

## 5. Verdict and evidence limit

**Verdict: Conditional Pass — B4 Backend Architecture Quality Gate, Owner Accepted.** The owner-approved architecture has one business-rule owner per concern, explicit public seams, no design-level dependency cycle, one required transaction scope for same-store atomic actions, durable intent for later work and traceability across the approved MVP. The condition is substantial: B3 Authentication fit and concrete adapter/credential/linking/deletion design remain unresolved, while B5/B6/B7/B8 must make physical and operational details testable. **Unconditional Pass is not supported.** B4 is closed at Architecture level; B5 has separate conditional authorization and is In Progress. Neither verdict asserts implementation or production readiness.

**Verification performed:** document-to-document review of B1/B2/B3/B4 and actual scaffold topology; explicit ID/flow/owner audit; design-level dependency and transaction consistency check; `git diff --check` and separate untracked-document whitespace check reported in the turn response. **Not performed:** source implementation/import analysis, Prisma schema/migration, real product PostgreSQL transactions, tests/build, Cloud Authentication gate, provider selection, AI quality, email/Push delivery, deletion/backup proof or production readiness. Phase A historical evidence and all B3 experimental findings remain unchanged.
