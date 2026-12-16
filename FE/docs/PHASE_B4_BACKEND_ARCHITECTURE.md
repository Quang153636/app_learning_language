# LINGOLENS — B4 Backend Architecture & Module Design

**Current status (2026-12-14, Asia/Saigon): Completed — Owner Accepted (Architecture Quality Gate: Conditional Pass).** O-B4-01–04 and O-B4-06 are Approved. O-B4-05 has **Conditional Approval for responsibility boundaries only**; provider, adapter and credential flows remain Open. The owner approved the 11-module catalog, `modules/`/`flows/`/`platform/` organization and the three corrections recorded below. The earlier proposal/alternative wording documents the decision rationale, not a second Open decision. B4 began under an explicit sequence exception while B3 remains **Partially Completed — Owner-approved Deferral**. B3's Authentication Provider, P1, I1, D1, remaining F01–F07 and final Quality Gate are unresolved; B4 does not clear them. See [the separate B4 Quality Gate](PHASE_B4_QUALITY_GATE.md) for criterion-level evidence and limits. B5 is now In Progress by separate owner authorization; no implementation is implied.

**Authority:** [Owner-accepted B1 decisions](PHASE_B1_DISCOVERY.md), [B1 overall gate and D01–D11](PHASE_B1_OVERALL_QUALITY_GATE.md), [43 B2 Use Cases and eight flows](PHASE_B2_FUNCTIONAL_SPEC.md), [B3 technology record](PHASE_B3_TECHNOLOGY_EVALUATION.md), [P1 research](PHASE_B3_P1_REMEDIATION_RESEARCH.md), [product](PRODUCT_SPEC.md), [architecture](ARCHITECTURE.md), [map](PROJECT_MAP.md), [roadmap](DEVELOPMENT_ROADMAP.md). Owner-confirmed behavior prevails over proposals here. Phase A UI fixtures and Figma illustrate screens, not production data or rules. Dated older B3 text remains historical evidence.

**Actual starting point:** `BE/be-db/` is an untracked NestJS scaffold, not a backend implementation. Its `src/` contains `main.ts`, `app.module.ts`, generated app controller/service and a controller test; no product modules, database configuration, authentication, jobs, storage or AI integration exists. Its `package.json` lists NestJS 12, TypeScript 6, Express adapter, Jest and related tooling; package versions in a manifest are not deployed evidence. The BE `AGENTS.md` suggests Nest packages, but no package or external service is selected by that suggestion. No source, dependency, schema or migration is changed by B4.

## Decision index and scope

| ID | Owner-accepted architecture direction and remaining gate | Inherited decision / gate |
| --- | --- | --- |
| B4-01 | NestJS modular monolith; application orchestration, domain ownership, private adapters and HTTP interface; only layers with real responsibilities. Approved through O-B4-01. | Modular Monolith, NestJS, PostgreSQL and REST are B3-approved directions. |
| B4-02 | Organize by business module; narrow public application interfaces, private persistence and shared technical platform. Approved through O-B4-02. | `BE/be-db/` remains the only Backend source location; no move. |
| B4-03 | Eleven business modules including distinct Community and Moderation; `profile/` has no pass-through Settings module. Approved through O-B4-01. | B1.1–B1.10 and B2 A/E/C/V/L/S/P/U/M/N groups. |
| B4-04 | Synchronous calls for immediate invariants; durable intent for delayed effects; no cycles, repository reach-through or `forwardRef` workaround. Approved through O-B4-01/03/04. | B3 PostgreSQL-backed durable jobs; B1 retry/atomicity. |
| B4-05 | One authoritative owner per rule/datum: Progress owns Goal/day, Environment owns identity/active context, Moderation decides and Community applies visibility. Approved through O-B4-01/02. | B1 isolation/privacy and D01/D04. |
| B4-06 | Provider-independent evidence boundary, internal account identity, Backend opaque sessions and authorization. Responsibility boundary conditionally approved through O-B4-05; concrete auth design Open. | B1.1 and B3 session direction; Firebase remains unconfirmed. |
| B4-07 | Same-store invariants share one real PostgreSQL transaction scope; durable intent commits with acceptance; external effects require reconciliation. Approved through O-B4-03. | B1 atomicity; B5 owns Prisma/constraint details. |
| B4-08 | PostgreSQL-backed durable work, module-owned handlers, at-least-once processing with idempotent effects and bounded retry. Approved through O-B4-04. | B3 durable jobs; B8 owns runner/operations. |
| B4-09 | External adapters at real seams; server-side secrets, timeout, privacy and cost controls. Owner-accepted direction; provider/model choices remain B3/B7/B8. | B1 Camera topology and B3 service families. |
| B4-10 | Technical transport/security/observability policy without centralizing business authorization. Owner-accepted direction; API/security detail remains B6/B8. | B1 permissions and B3 REST/OpenAPI. |
| B4-11 | Public-seam, real-PostgreSQL and cross-flow tests; real-provider verification separate. Owner-accepted direction, not yet executed. | CG-B3-01 Limited Pass is not product proof. |
| B4-12 | B4 may reach Conditional Pass only with the accepted architecture and explicit B3 dependency gates. O-B4-06 Approved; verdict is assessed separately, not inferred. | No B5 start in this turn. |

**MVP boundary:** Backend supports B2's 43 approved Use Cases for Android/iOS, Vietnamese UI, EN/ZH/JA/KO learning and 18+ Community. It does not create gallery/live/on-device/offline AI, public Collections, social graph/chat, adaptive spaced repetition, rewards/rank, dark mode or unrelated notifications. The Phase A previews of those features do not extend MVP. B4 specifies responsibility and invariants; B5 designs data, B6 defines API, B7 chooses AI/TTS, B8 designs security/privacy/operations, and Phase C/D/E implement and verify.

## B4-01 — Architecture and dependency direction

```mermaid
flowchart LR
    Mobile[Flutter Android/iOS] --> Http[HTTP interface: guards, validation, controllers]
    Http --> Flows[Application use cases and cross-feature coordinators]
    Flows --> Domains[Business modules: domain rules and owned state]
    Domains --> Ports[Narrow outbound ports where an external boundary exists]
    Ports --> Pg[(PostgreSQL / Prisma)]
    Ports --> Ext[Auth, AI/TTS, private storage, email, Push]
    Flows --> Intent[Committed job intent]
    Intent --> Worker[Worker in same codebase]
    Worker --> Domains
```

Proposed direction: controller → application use case → owning domain/service → owned persistence or outbound port. The composition root wires modules/adapters and process entry points. Domain code does not import Nest decorators, Prisma client, HTTP DTOs, Firebase SDK or provider response types. Application coordinators may call other modules' exported application interfaces, never their repositories or tables. Cross-cutting account/session checks establish context but each owner rechecks its own changing invariants at acceptance time. This uses Clean Architecture principles where they reduce coupling, without forcing Flutter's three-folder template onto every small Backend module.

**Trade-off:** A modular monolith keeps same-database atomic changes and simple deployment; careless imports can still make a distributed monolith inside one process. A single large `AppService` is quicker initially but loses ownership; microservices add distributed consistency and operational work with no current evidence. B4 proposes source-level boundaries and architectural tests rather than a new broker or framework.

## B4-02 — Owner-approved target folder structure; no files created in `BE/`

```text
BE/be-db/
  src/
    main.ts                     # existing bootstrap; later HTTP composition
    app.module.ts               # existing composition root
    flows/                      # cross-module application coordinators only
      capture-to-vocabulary/
      environment-lifecycle/    # create with Goal; delete across owners
      vocabulary-change/        # material edit/delete across owners
      account-deletion/
    modules/
      identity-access/          # A01–A10, internal identity/session/proofs
      learning-environment/     # E01–E04: identity and active context
      camera-detection/         # C01–C03
      vocabulary/               # V01–V03
      library/                  # L01–L04, Collection/membership
      study/                    # S01–S03, Flashcard/Quiz sessions
      progress/                 # P01–P03, Goal/pending Goal/XP/Streak/day
      community/                # U01–U04/U06, UGC and block
      moderation/               # U05, staff decisions and appeals
      profile/                  # M01–M04: profile, age, public projection
      notifications/            # N01–N03, inbox and delivery intent
    platform/
      persistence/              # PostgreSQL/Prisma composition; B5 shape
      jobs/                     # durable dispatcher/worker composition
      integrations/             # selected auth, AI/TTS, storage, email, Push adapters
      http/                     # global transport validation/error mapping
      observability/            # redacted tracing/health/logging
  test/                         # public-seam and cross-flow verification
```

Inside a module, create `module.ts`, `application/`, `domain/`, `infrastructure/` and `interface/http/` **only when each has a real responsibility**. Controllers/transport DTOs live in `interface/http/`; module-private Prisma adapters live in `infrastructure/`. A repository interface is justified by domain/application behavior and testability, not by a template. `platform/persistence/` provides technical client/transaction capability only; it owns no business table or repository. `flows/` coordinates only the cross-owner acceptance that actually requires it: Camera→Vocabulary, Environment create/delete, Vocabulary material change/delete and Account Deletion. An ordinary environment switch remains in Environment; downstream work checks its context on acceptance. More flow folders are not implied. Remove generated demo controller/service only during authorized implementation. **Alternative:** one Nest module per Use Case fragments ownership; a broad `Settings` or `common` business module creates shallow pass-throughs and hidden coupling. O-B4-01/02 approve the corrected convention. No folder is created by this document.

## B4-03/B4-05 — Module catalog, responsibility and domain ownership

`Public seam` means an application-level operation/query or committed event contract, **not** a designed API endpoint or TypeScript signature. All read/write seams receive a verified internal account context where applicable; environment writes also receive exact environment identity and context. No feature reaches another module's Prisma repository.

| Owner / B2 UCs | Owns and exports (public seam) | Does not own; dependencies |
| --- | --- | --- |
| Identity & Access / A01–A10 | Internal account identity/status, linked methods, pending registration, OTP/proof rights, registration Terms/Privacy acceptance evidence, auth evidence exchange, Backend opaque sessions, reauth, suspension authority record and confirmed-deletion state; `requireActiveSession`, `authorizeScopedProof`, `changeAccountState`, `acceptDeletion`. | Provider credentials/SDK internals; profile/avatar/learning data. Consumes the future auth adapter and required email intent. A deletion coordinator calls this owner before feature cleanup; Identity does not import all feature modules. Provider-specific policy remains B3-gated. |
| Learning Environment / E01–E04 | Exact environment identity, per-account language uniqueness, active selection and context generation; `assertActiveContext`, `listOwned`, `create/switch/delete`. | Goal value/effective day and progress belong Progress. First/add creation with initial Goal uses the `environment-lifecycle` coordinator; ordinary switch needs no cross-feature coordinator. |
| Camera Detection / C01–C03 | Capture processing request, image-use authority, distinct detection candidates/boxes, object selection, cancellation/invalidation and active image cleanup intent; `detect`, `select`, `invalidate`. | Vocabulary draft/save, Community media. Depends on environment context, storage and detection adapter. Device camera permission/capture UI stays Flutter. |
| Vocabulary / V01–V03 | One selected-object draft, four-language content validation, explicit saved-item identity/provenance, duplicate decision, edit/delete and content revision; `generateDraft`, `save`, `getSnapshot`, `edit/delete`. | Collection membership, study assessments and progress formulas. Depends on generation/TTS adapter and exact Environment context. Material edit/delete enters `vocabulary-change` so same-store effects can be accepted consistently; published revision/delete facts support later cleanup. |
| Library / L01–L04 | Private Collection identity/name/membership, same-environment references, browse/search/filter projection over saved words; `resolveStudySource`, `manageMembership`, `browse`. | Copies of vocabulary or progress; content editing delegates Vocabulary. Reads Vocabulary public snapshots and Progress public status. |
| Study / S01–S03 | Flashcard/Quiz session, fixed question/card content and order, source identity, answer/rating version, pause/abandon/invalidity/completion; `start`, `acceptOrReplaceResult`, `invalidateSource`. | XP/Goal/Streak/state formulas. Reads Library source and Vocabulary snapshots; calls Progress's public acceptance operation inside the **same real transaction scope** when accepting or replacing a result. Study owns the assessment identity; Progress derives effects from that identity, not a second independent result. |
| Progress / P01–P03 and Goal policy in E01/E04 | Initial/current/pending Daily Goal, logical learning day, accepted practice effects, 5 XP first valid item/day, 100 XP cap, distinct-item Goal, per-environment Streak, state/due, account learning timezone and transition, statistics; `setInitialGoal`, `changeGoal`, `applyResult`, `getStatus`, `getDigestFacts`. | Study question validity and Collection membership. Validates exact Environment through its public interface; never imports Study or Library internals. Emits changed learning facts for Notifications. |
| Community / U01–U04/U06 | Language feed, account-authored posts/comments/likes/bookmarks, block relation, **effective content visibility**, origin environment and content lifecycle; `publish/interact`, `canView`, `applyModerationDecision`, `removeOrigin`. | Account suspension authority, moderator decision rationale, private learning/Library. Reads Profile public projection/Community eligibility. Does **not** import Moderation; accepted Moderator decisions reach it through the public operation. |
| Moderation / U05 and avatar review | Reports, content/avatar decisions, authorized reviewer/appeal state and auditable decision intent; `report`, `decide`, `appeal`. | Effective Community content visibility and Profile avatar publication state. Calls Community `applyModerationDecision` or Profile `applyAvatarDecision` through public operations, with consistent local acceptance where needed; escalation invokes Identity's restricted R4 operation. One report never suspends automatically. B8 defines staff proof/audit operations. |
| Profile / M01–M04 | Private display name/avatar, permitted public projection, age declaration/review state, optional consent preferences, current Community Rules acceptance and eligibility; `publicProfile`, `communityEligibility`, `editProfile`, `applyAvatarDecision`. | Registration Terms/Privacy acceptance evidence is Identity-owned; auth credentials/sessions, Goal/timezone, notification delivery and device sound belong their respective owners. M03/M04 route to those owners rather than a Backend Settings pass-through. Community reads the current accepted public projection, including on older posts; a rejected/pending avatar is not published. |
| Notifications / N01–N03 | Event evaluation, account inbox/read state, optional preferences/delivery eligibility, logical-day digest identity, Community aggregation/cap, invalidation and delivery intent; `recordEvent`, `scheduleDigest`, `read/open`. | Source-of-truth Goal, UGC or account state. Rechecks owners' facts and rights before materializing/sending; email/Push adapters are platform infrastructure. |

**Scope matrix:** account private = Identity account/status/session/registration policy evidence, Profile private fields/age/Community Rules/optional consent, Progress learning timezone, Community account-level block, Notifications preferences/inbox; environment private = Environment identity/active context, Progress Goal/day/results, Camera request/image, Vocabulary, Library and Study; Community public = Community's permitted content and Profile's accepted name/avatar projection, filtered by block/moderation and origin-environment lifecycle; device local = OS Camera/Push permission, local temporary image/cache and optional sound setting. Each datum has one owner even when another module reads a projection. Registration completion asks Identity-owned policy evidence; Community eligibility asks Profile's age/Rules result and Identity's current account/session status. No profile declaration alone grants access. B5 must make exact account/environment identity and ownership constraints concrete. An account-level setting is never copied silently into every environment; a language code alone is never environment identity.

## B4-04 — Dependencies and cross-feature communication

```mermaid
flowchart TD
    Http[HTTP interface] --> App[Use cases / flows]
    App --> IA[Identity & Access]
    App --> LE[Environment]
    App --> CA[Camera]
    App --> VO[Vocabulary]
    App --> LI[Library]
    App --> ST[Study]
    App --> PR[Progress]
    App --> CO[Community]
    App --> MO[Moderation]
    App --> PS[Profile]
    App --> NO[Notifications]
    CA --> LE
    VO --> LE
    PR --> LE
    LI --> VO
    LI --> PR
    ST --> LI
    ST --> VO
    ST --> PR
    CO --> PS
    MO --> CO
    MO --> PS
    MO --> IA
    NO --> PR
    NO --> CO
    NO --> IA
    NO --> LE
    NO --> PS
```

Edges represent necessary public read/command seams, not repository imports. The graph is intentionally one-way: Moderation → Community/Profile for accepted visibility/avatar decisions; Community → Profile for a current approved public projection; Progress → Environment for exact identity, while Environment creation/deletion reaches Progress **through `environment-lifecycle`**, not a reverse module dependency. Identity's validated context is passed from the interface layer; feature modules never access its repository. The account-deletion coordinator is above owners and calls their cleanup operations, so Identity imports no feature module. Camera→Vocabulary remains separate. Study → Progress accepts one effective assessment in a shared transaction; Progress never imports Study. Notifications consumes committed facts and rechecks source state; sources never access its repository. No `forwardRef` is used to hide a dependency cycle. This is a design-level graph; Phase C must verify actual imports/exports.

| Coordinator or platform direction | Necessary dependencies | Reason and prohibited reach-through |
| --- | --- | --- |
| `capture-to-vocabulary` | Camera and Vocabulary public operations; both validate original Environment context | One selected detection becomes one reviewable draft, never automatic save. No access to either owner's repository. |
| `environment-lifecycle` | Environment, Progress; on deletion each affected owner through its cleanup interface | Creation requires valid initial Goal in the same scope; deletion removes access immediately and initiates bounded cleanup. Ordinary switching remains Environment-owned. |
| `vocabulary-change` | Vocabulary and Progress for material edit; Vocabulary, Library and Progress current-item exclusion for delete; Study invalidates through revision/write-time checks and committed fact | Prevents Vocabulary↔Library/Progress cycles. No direct mutation of another module's tables or automatic history recalculation. |
| `account-deletion` | Identity first for proof/status/session revocation, then each owner for scoped cleanup and required durable intent | Identity does not import all modules; request duplication joins one deletion lifecycle. External deletion remains reconciled. |
| `platform/persistence` and `platform/jobs` | Composition root supplies shared technical transaction/job capability; module-local implementations participate | Platform owns no business data/rule. Module/domain code does not import Prisma client or another owner's repository. |
| `platform/integrations` | Concrete adapters satisfy only required owner-defined external seams; composition root wires them | No provider SDK/secret in domain or Flutter; Auth adapter remains unselected at B3. |
| `platform/http` and `platform/observability` | HTTP entry and technical logging/health only | Guards establish account/session context but feature owners recheck changing rights and state. No central business-rule repository. |

**Communication rule:** use a synchronous application call for authorization, active-context checks, duplicate/answer acceptance and same-transaction state changes. Use an internal committed event/job intent for email, Push, AI processing, image cleanup, digest scheduling, moderation notification and longer deletion work. Events identify source version and owner; consumers recheck current eligibility. A best-effort in-memory event cannot be the sole record of a required notice or deletion task. **Alternative:** direct calls for all effects simplify local tracing but couple success to provider latency; a broker/event-sourced design adds machinery without an approved need.

### Owner-approved architecture consistency clarification

| Cross-owner action | Necessary public operation and owner | Acceptance, later work and no-cycle rule |
| --- | --- | --- |
| Create first/additional Environment with Goal | `environment-lifecycle` calls Environment `create` and Progress `setInitialGoal` in one local acceptance scope. | An environment is never accepted without its selected valid 5/10/20 Goal. The first environment also becomes active consistently; adding another does not switch. Environment does not call Progress or own Goal. B5 designs the physical transaction/constraint. |
| Switch Environment | Environment accepts the new active identity/context version after ownership/session checks. | No direct fan-out is required for validity: every Camera, Vocabulary and Study write checks its original account/exact environment/context at acceptance; jobs recheck before use. A committed invalidation fact may trigger cleanup; stale work cannot become valid again after switching back. Flutter protects unsaved work under B1.2-03. |
| Delete Environment | `environment-lifecycle` calls Environment to accept deletion/valid active replacement and invokes owner cleanup interfaces for Progress, Camera, Vocabulary, Library, Study, origin-linked Community and Notifications. | Once accepted, the exact deleted identity is inaccessible and cannot receive writes. Retained historical/evidence material follows D04/B8, and physical cleanup completion is reported truthfully. A newly created same-language environment gets a new identity. Durable cleanup intent covers work beyond the immediate transaction; B5 decides constraints and physical deletion order. |
| Vocabulary material edit | `vocabulary-change` calls Vocabulary revision and Progress `markMaterialChange` in one local transaction. | Current status becomes Cần ôn on accepted material change; old mastery evidence is not reused, while historical Goal/XP/Streak remain. Library references the same item and displays accepted content. Study checks item/answer/distractor revisions before further acceptance; an invalid unanswered question is skipped rather than recorded. No Vocabulary → Library/Study/Progress direct import is required. |
| Vocabulary delete | `vocabulary-change` calls Vocabulary delete/unavailability, Library membership removal and Progress exclusion from current-item state in one local acceptance scope; Study rejects deleted identity at write time. | No Collection is deleted. Current item counts/source eligibility change; accepted history is not automatically recalculated. If current counts are derived rather than stored, Progress still excludes the deleted identity at read; B5 chooses the representation. Source/session invalidation and safe cleanup can follow a committed fact, but late requests cannot revive the item or use old content. |
| Moderation and public attribution | Moderation records an authorized content/avatar decision and calls Community `applyModerationDecision` or Profile `applyAvatarDecision`; Community reads Profile's current accepted public projection. | Decision and effective local visibility/publication must be consistent when acknowledged. Pending/rejected avatar never appears, accepted name/avatar changes appear on permitted existing posts without copying private fields. Community never imports Moderation; Profile never imports Community/Moderation. Notifications receives an authorized committed outcome and rechecks visibility, block and recipient. |
| Policy and eligibility | Identity owns registration Terms/Privacy acceptance evidence and account/session/status; Profile owns age, current Community Rules acceptance and optional consent state. | Identity enforces completion before learning; Community admission checks both Active valid session and Profile eligibility. A policy change or age correction invalidates Community access under B1.8/B1.9, without granting rights from a cached declaration. B8 owns approved policy text and age-review operations. |
| Confirmed Account Deletion | `account-deletion` obtains Identity's ownership proof and acceptance, revokes all sessions/blocks access, records durable cleanup intent, then calls each owner's deletion operation. | Repeated requests join one lifecycle. Each owner removes or restricts its own data/media and rejects late writes. External auth/storage/processor deletion is reconciled and reported only with evidence; active-system removal deadline is seven days. Identity does not import feature repositories. |

**Transaction seam:** for any same-store operation spanning owners, one application use case controls one **real PostgreSQL transaction scope**. Each owner performs its own work through its public operation and module-private repository joined to that scope; a second transaction or post-commit event cannot stand in for B1/B2-required atomicity. The interface need not expose Prisma Client or a schema object. B5 chooses the precise Prisma transaction mechanism, lock/constraint strategy and failure behavior. External provider/storage/email operations remain outside the transaction and require durable intent, idempotent handling where possible and reconciliation. These clarifications are architecture rules, not new B1 behavior.

## B4-06 — Authentication and authorization boundary (conditional)

1. A selected provider may authenticate Email/Password, Google and Apple and issue evidence. A single adapter validates the **correct proof type** and yields provider identity/verification facts; it does not authorize learning. There is no Firebase adapter decision here. Client SDK/REST paths must be evaluated against B1.1, especially credential mutation and automatic linking.
2. Identity & Access resolves one stable LINGOLENS internal account, enforces email collision, explicit linking, pending/proof and status rules, then issues a Backend-managed opaque LINGOLENS session only when registration and account gates pass. Provider token/session and LINGOLENS session are different rights. `Active`, exact session validity and 300-second scoped reauth are checked at acceptance time; all-device revocation, suspension and deletion cannot be bypassed by a still-valid provider token.
3. Account status/ownership guards are reusable transport helpers; module owners still check their own state, active environment, age/Community eligibility, object existence, and deletion/revision. A request created before a switch/logout cannot regain validity merely because the user returns to the same language or logs in again.
4. **B3 dependency:** P1 failed on the tested Spark configuration; CG-B3-P1-02 found Admin SDK + documented Client Permissions insufficient to close direct credential-mutation bypass. I1/F07 remain paused and D1 Apple blocked. The provider, credential authority, exact proof exchange and provider-side unlink/deletion/revocation plan **cannot be finalized at B4**. No architecture here asserts B1.1 compliance or silently changes to Hybrid/Self-managed Authentication.

**Alternative:** bind feature authorization directly to provider UID or Firebase ID token. It is simpler but violates internal identity, Backend session/status/revocation and linking requirements; reject for B4. A broad multi-provider plugin framework is also premature: one narrow evidence/credential-mutation seam is enough while provider fit remains unresolved.

## B4-07 — Transaction and consistency matrix

| Flow / invariant | Proposed acceptance boundary | Concurrency, retry and external-effect rule; receiving design |
| --- | --- | --- |
| Registration, link/unlink, password/email, status, session | One authoritative internal transition for account/method/proof consumption/session changes where all state is local. | Recheck proof scope/expiry and last usable method; uniqueness of identity; idempotent request outcome. Provider mutation may precede/follow local commit: reconcile or compensate without claiming distributed atomicity. B3 provider fit and B5 constraints/B6 contract remain required. |
| Account deletion | Commit confirmed deletion/inaccessibility and session revocation before asynchronous cleanup. | Duplicate requests join one lifecycle; no login/recovery restores access. Owned data cleanup must meet B1.1 active-system ≤7 days; backup/provider claims await D04/B8. B5 defines tombstone/constraint shape. |
| Environment create/switch/delete | `environment-lifecycle` uses one actual same-store scope for create + Progress initial Goal and for delete + valid active choice/inaccessibility. Ordinary switch is Environment-owned. | Stale switch/version cannot overwrite newer choice; accepted pre-switch writes stay in origin; late writes/deleted ID never revive a same-language environment. Durable cleanup cannot be mistaken for completed erasure. |
| Camera detect/select/retry | Record request/image context, 60-minute image-use deadline and terminal invalidation; acceptance rechecks current active context. | New request supersedes old; stale provider result cannot display or write to new context. LINGOLENS active originals/derivatives/crops removed within one hour after terminal/no longer needed and by two hours from first receipt; no extension on retry. Storage/AI are external, so use cleanup intent/reconciliation. |
| Vocabulary save/edit/delete | Atomic saved identity and duplicate/revision decision. Material edit + Progress current-state effect, and delete + Library membership removal + Progress current-item exclusion, share a real local transaction via `vocabulary-change`. | Same request reconciles same outcome; semantic candidates require user decision. Study validates item/answer/distractor revision at acceptance, so an old question or late write cannot resurrect deleted/changed content. Historical accepted Goal/XP/Streak stay unchanged. B5 designs indexes/constraints. |
| Collection and membership | Validate all memberships of one multi-add before one acceptance; deletion removes membership/source only. | Same item in several Collections remains one vocabulary/progress identity. Concurrent item/Collection delete blocks late membership. |
| Study result → Progress | Study's accepted versioned assessment and Progress's Goal/XP/state/due effects join the **same real transaction scope**; commit all or none. | Rating replacement retains original result ID, order and day; later independent result stays later. Duplicate answer/retry adds no extra assessment, Goal or XP. Stale source/session/context rejects; B5 defines physical Prisma transaction and concurrency mechanism. |
| Community interaction/moderation | Moderation decision and Community effective visibility, or Profile avatar publication, have one consistent local acceptance before success is acknowledged. | Duplicate like/report does not multiply effects; block/delete/moderation invalidates queued notices and access. A report alone never suspends; authorized R4 decision is separate. |
| Notification | Commit one inbox/delivery intent per authorized logical event; send only after rechecking source, preference, session/device/OS right and block. | One learning digest/account/logical day; 19 individual + one summary Community items/rolling 24h. Multi-device Push does not multiply inbox rows. Retry does not duplicate notice; an external delivery may be duplicated unless provider and worker idempotency/reconciliation are proven. |

The database transaction can guarantee only state it owns. A committed job intent accompanies the accepting transaction whenever later required work must not be lost; the worker is still at-least-once. B5 defines schema, constraints, transaction isolation and deletion strategy; B6 defines request identity/version semantics. B8 verifies operational recovery. If an external mutation cannot be safely reconciled under an eventual provider choice, it is a **Blocking design gap**, not a reason to weaken B1.

## B4-08 — Durable work and lifecycle

| Work / producer | Worker obligation and invalidation |
| --- | --- |
| Camera inference and image cleanup / Camera | Bound retries by image-use and cleanup deadlines; check account, exact environment, request generation and 60-minute authority before using image. Record cleanup intent on terminal/cancel/invalidate and sweep abandoned copies by absolute two-hour ceiling. |
| Vocabulary generation/TTS / Vocabulary | Respect origin request/version and temporary audio fallback; never auto-save or credit progress. Reconcile provider timeouts before retrying a billable call where possible. |
| Learning digest and Community notices / Notifications | Derive schedule from account learning timezone/logical day; at 19:00 recheck all reasons, active environment, opt-in, block and device eligibility. Optional Push respects 21:00–08:00 quiet hours; do not backfill stale days. Required security/moderation notices are outside optional caps/quiet hours. |
| Security email / Identity + Notifications | Commit intent with successful sensitive change; protect content, record delivery/retry and escalate persistent failure under B8. Never include OTP/password/token in inbox/Push. OTP transport itself belongs Identity's verification workflow. |
| Account/environment/media deletion / coordinator and owners | Revoke access first, then process bounded cleanup with durable progress and honest completion statement. Never revive deleted state on retry. Processor/backup obligations await D04/B8. |
| Moderation triage/appeal / Moderation | Retain decision identity, deadlines and authorized reviewer checks; urgent 24-hour and normal 72-hour triage targets are product targets, not automatic suspension. B8 owns staffing/escalation. |

Proposed worker semantics: commit job intent with the local state change, lease and retry on failure with a bounded schedule, make each effect idempotent where possible, check cancellation/expiry before work, record terminal failure for operations and reconcile lost responses. This is **at-least-once processing**, not an exactly-once promise. The same codebase can run HTTP and workers as separate processes if needed; process count, runner library, schedules, pool and hosting are B8 decisions. No Redis/RabbitMQ is assumed.

## B4-09 — External integration boundaries

| Boundary | Contract responsibility | Open gate |
| --- | --- | --- |
| Managed auth | Verify provider evidence and perform only allowed credential/identity mutations while preserving Backend authority. No privileged secret in Flutter. | B3 final provider, P1/I1/D1/F01–F07; B8 threat/privacy review. |
| Detection | Input: authorized temporary still image and exact request context. Output: distinct candidates with calibrated uncertainty and usable locations, or explicit no-result/error. | B7 model/provider, quality slices, latency/cost and B8 processor terms. |
| Vocabulary generation/TTS | Input: selected object, target learning language and allowed image/text context. Output: reviewable grounded text/reading/meaning/example/audio availability; never directly saved. | B7 provider/model/pronunciation quality; four-language evaluation. |
| Private object storage | Owner-scoped temporary Camera media and separately governed avatar/UGC assets; delete/expiry and access rights differ by purpose. | B7/B8 provider, region, backup/cache/processor retention and deletion evidence. |
| Transactional email | Verification and mandatory security/review/deletion messages; delivery failure recorded and escalated. | B8 provider, policy text, deliverability, abuse limits. |
| Push via FCM/APNs candidate | Optional generic learning Push only on eligible sessions/devices with OS permission; Community in-app only. | B8 transport, device registration, privacy and delivery proof; no provider selected by B4. |

Every external call needs deadline, bounded retry policy and source/request identity; map failures to safe domain outcomes without exposing provider internals. Redact credentials, OTP, image bytes/raw AI responses and private account/Community data from logs. AI and email cost controls are needed before exposure but technical thresholds belong B7/B8; current B1 numeric product rules remain unchanged.

## B4-10 — Cross-cutting rules

Configuration is validated at startup for the selected runtime environment; secrets are delivered outside source. Dependency injection occurs at `app.module.ts` or small feature composition points, without service locator or global business repository. HTTP transport performs syntax/shape validation and maps stable error categories; domain modules enforce semantic validation and ownership. Auth guard checks Backend opaque session and account state; action-scoped reauth and exact environment/Community rights remain with their owners. No global guard grants learning rights from a provider token alone.

Correlate request, job and external-call events using nonsecret IDs; log safe outcome/error category with sensitive redaction. Observe acceptance latency, job backlog/deadlines, delivery failure and cleanup lag. Health checks distinguish process readiness from external-provider quality. B6 decides endpoint names, versioning, error codes and OpenAPI schema; B8 decides secret management, audit retention, alerting and operational thresholds. `BE/be-db/AGENTS.md` lists possible Nest packages and Observe, but B4 does not adopt any listed package or telemetry vendor without owner-approved fit.

## B4-11 — Testing architecture

| Layer | What to prove | Evidence boundary |
| --- | --- | --- |
| Module unit | Business rule on public use-case seam with controlled clock, fake owned ports and actor/context. | Fast rule feedback; not proof of PostgreSQL concurrency or provider behavior. |
| PostgreSQL integration | Real constraint/transaction behavior for identity mapping, environment uniqueness, item/membership, result replacement, Goal/XP and job intent; commit/rollback and parallel requests. | B5 schema and isolated real database required. CG-B3-01 only verified a disposable sample, not these invariants. |
| HTTP end-to-end | Permission/validation/error mapping, session revocation, cross-feature success/failure and stale-context behavior using test auth boundary. | B6 contract and implementation required; a fake provider cannot prove Firebase fit. |
| Worker/adapter contract | Retry, cancellation, deadline, idempotent reconciliation, redaction and no duplicate inbox; controlled external fakes. | Real AI/auth/email/Push/OS/device verification remains B3/B7/B8/Phase E. |
| Architecture | Reject cycles, cross-module repository imports and infrastructure imports from domain; check all 43 UC owners. | Static dependency checks plus review once code exists. |

Prioritize race tests for last sign-in method, concurrent environment switches/deletion, duplicate vocabulary saves, same-session reassessment versus newer result, rolling Community cap, one digest across devices, and delayed AI after logout/switch/delete. No tests or build are run in this design turn.

## Traceability: all 43 B2 Use Cases

The `Owner` column names the module accountable for the **business outcome**. Supporting modules appear after `+`; these do not become alternative rule owners. Source B1 references are ranges, with detailed rule references and acceptance criteria remaining in B2. Every listed ID appears once here.

| B1 baseline / B2 IDs (count) | Owner and supporting seam | Design sections |
| --- | --- | --- |
| B1.1 registration, identity, methods, recovery, session/status/deletion; A01 A02 A03 A04 A05 A06 A07 A08 A09 A10 (10) | Identity & Access; deletion flow + all owned cleanup ports; Profile/Notifications for user-facing projection/notices | B4-03/04/06/07/08/09 |
| B1.2 first/add/switch/Goal/delete/isolation; E01 E02 E03 E04 (4) | Learning Environment owns identity/active context; Progress owns initial/current/pending Goal and effective day; `environment-lifecycle` coordinates create/delete | B4-03/04/05/07 |
| B1.3 capture/detect/select/retake/expiry; C01 C02 C03 (3) | Camera Detection; platform storage/detection and capture-to-vocabulary flow | B4-03/04/07/08/09 |
| B1.4 draft/save/edit/delete; V01 V02 V03 (3) | Vocabulary; Camera selected object, Library references, Progress content-change effect | B4-03/04/07/09 |
| B1.5 browse/Collection/membership/delete; L01 L02 L03 L04 (4) | Library; Vocabulary snapshots and Progress status | B4-03/04/05/07 |
| B1.6 session/Flashcard/Quiz; S01 S02 S03 (3) | Study; Library source, Vocabulary snapshot and Progress result acceptance | B4-03/04/07/11 |
| B1.7 Goal/XP/state/due/Streak/timezone/stats; P01 P02 P03 (3) | Progress; Environment identity and Notifications digest facts | B4-03/04/07/08 |
| B1.8 feed/UGC/interactions/report/blocks/lifecycle; U01 U02 U03 U04 U05 U06 (6) | Community for feed/UGC/lifecycle, Moderation for report/appeal; Profile public projection, Identity R4 escalation | B4-03/04/05/07/08 |
| B1.9 profile/age/settings/security paths; M01 M02 M03 M04 (4) | Profile owns private/public profile, age and Community Rules; Settings entry delegates Identity/Environment/Progress/Notifications operations to their owners | B4-03/04/05/10 |
| B1.10 digest/event/inbox/navigation; N01 N02 N03 (3) | Notifications; source-owner rechecks and email/Push adapters | B4-03/04/07/08/09 |
| **Total** | **43 distinct IDs** | Detailed behavior remains in B2. |

## Cross-feature flow coverage (all eight B2 flows)

| B2 flow | Proposed coordinator/communication | Failure and invalidation gate |
| --- | --- | --- |
| 1 Authentication → Environment → Home | Identity session/context → Environment first/active → Progress Home projection | Pending/suspended/revoked account never enters learning; first create and activation atomic. |
| 2 Camera → Detection → Object Selection → Vocabulary → Save | `capture-to-vocabulary` flow calls Camera then Vocabulary public seams | Image-use 60 minutes; selected instance exact identity; late result rejected; draft never auto-saved. |
| 3 Vocabulary → Library → Collection → Flashcard/Quiz | Vocabulary saved item → Library reference/source → Study | Deletion/membership/source change cannot clone/revive item or progress. |
| 4 Study → Progress → Home/Profile | Study accepted result → Progress same acceptance boundary → read projections | Rerating replaces original order/day; no duplicate Goal/XP; invalid session cannot resume. |
| 5 Progress → Notifications | Progress fact → committed notice/digest intent → Notifications recheck | Current active environment, timezone transition, reason and preference checked at 19:00; stale send canceled. |
| 6 Community → Profile → Moderation → Notifications | Profile eligibility/public projection → Community UGC → Moderation decision → Notifications | Block, 18+ gate and source deletion suppress old notices; one report does not suspend. |
| 7 Account/session/environment across devices | Identity and Environment authoritative state/context; each writer rechecks | Remote switch, logout, revocation, suspension and deletion invalidate late writes and device Push. |
| 8 Distinct deletion scopes | Owning module accepts its own deletion; account deletion flow coordinates all | Item vs membership vs Collection vs environment vs account consequences remain separate; no stale revival or unproven full-erasure claim. |

## Owner decisions, alternatives and remaining gates

| ID | Accepted direction and reason | Meaningful alternative / trade-off | Status |
| --- | --- | --- | --- |
| O-B4-01 | Eleven business modules with `profile/`, Progress-owned Goal, one-way Moderation→Community/Profile, and only necessary flows. One rule owner and no design-level cycle. | Combine Study+Progress simplifies some transactions but blurs question/session and Goal/XP responsibilities. | **Approved.** |
| O-B4-02 | Module-private persistence and narrow public interfaces; platform persistence provides technical capability only. | Direct cross-module Prisma queries are quicker initially but bypass ownership; blanket repository interfaces add boilerplate. | **Approved.** |
| O-B4-03 | Same-store invariants share one real transaction scope; required delayed effects receive committed durable intent and external reconciliation. | Calling external providers inside a DB transaction holds locks and still cannot atomically commit those providers. | **Approved.** |
| O-B4-04 | One PostgreSQL-backed durable-job capability in the same codebase, with module-owned handlers and bounded retry; runner/deployment stays B8. | In-memory timers lose work after crash; a broker adds unneeded MVP operations. | **Approved.** |
| O-B4-05 | Narrow provider-evidence and credential-operation responsibility seam, internal identity and Backend opaque sessions. | Using Firebase UID or provider token as business identity/access right conflicts with B1.1; a universal multi-provider framework is speculative. | **Conditional Approval — responsibility boundaries only.** Provider, adapter and credential flows Open at B3. |
| O-B4-06 | B4 may earn **Conditional Pass only** with coverage, consistent boundaries and explicit B3-dependent gates. A later B5 start needs separate owner authorization. | Waiting for all B3 work would avoid a conditional design but suspend independent B4 work that the owner authorized. | **Approved gate policy; verdict assessed separately.** |

**Blocking for unconditional B4 approval:** B3 provider decision and P1/I1/D1/F01–F07 prevent final auth-adapter, credential/linking/deletion architecture. O-B4-01–04/06 are now owner-approved; O-B4-05's responsibility boundary is conditionally approved. No B1/B2 product rule is reopened. **Resolved by inherited authority:** B1/B2 scopes, 43 Use Cases, eight flows, B3-approved stack directions and session strategy. **Deferred:** D01–D11 and the B3 Auth gates below; they remain obligations, not exclusions.

| Deferred source | Reason and receiver | Completion condition and impact if unmet |
| --- | --- | --- |
| B3 P1/I1/D1, F01–F07, final B3 gate | Firebase remains preferred but Cloud F02 has 6 Pass/2 Fail, CG-B3-P1-02 Fail; direct credential bypass, linking and Apple deletion fit are unresolved. B3 owner decision and provider gate. | Prove or choose a B1.1-compatible provider/approach with owner approval before concrete auth adapter, credential mutation or production account flows. Otherwise B4 cannot claim unconditional architecture readiness. |
| D01, D07 | Physical identity/constraints, transaction/version/order, timezone and Unicode semantics need concrete design. B5 data design, B6 contracts, B8 security, then Phase C/D/E tests. | Demonstrate exact identity, constraints, replacement/day ordering, atomicity and concurrent retries before integration acceptance; B4 boundaries alone do not prove them. |
| D02, D10 | Abuse and reliable job/email/Push operations require traffic/transport evidence. B8 operations, B6 contract and Phase D/E. | Approve thresholds/monitoring/recovery and verify one inbox/digest, suppression, security delivery and device privacy before launch. |
| D03, D09 | Policy content, ownership review and 18+ UGC moderation are operational/legal duties. B8 → Phase E. | Approved text, staff permissions/evidence/audit, website routes and current store review before production registration/Community. |
| D04 | Backup/processor/media/deletion lifecycle differs from active-system removal. B7 provider diligence, B8 retention/deletion, Phase E proof. | Verify processor/backup scope and truthful notices; no full-erasure claim from a local delete. |
| D05, D06 | AI/media/audio quality and platform behavior need chosen providers and real data/devices. B7 design/evaluation, Phase E. | Approve held-out evaluation gates and verify four languages, box geometry, latency/cost, permission and iOS behavior before Camera launch. |
| D08 | Optional Community topic list has no approved values. B1.8 owner content follow-up before control; B6 consumes if enabled. | Approve exact labels before showing that optional control; base unlabeled posting remains valid. |
| D11 | Historical Phase A iOS/accessibility/artifact findings remain. Phase E. | Complete recorded release checks; B4 does not alter their evidence. |

## B4-12 — Acceptance criteria and Quality Gate handoff

| Criterion | Reviewable evidence now | Completion gate |
| --- | --- | --- |
| Architecture fits approved stack and actual scaffold, with composition and dependency direction | B4-01/02 diagram, corrected folder/module catalog, owner-approved O-B4-01/02 | Phase C verifies actual imports, module exports and absence of cycles/`forwardRef` concealment. |
| Every B1.1–B1.10 rule family and all 43 B2 UCs has an accountable owner and permitted support seam | Corrected module/ownership and 43-ID trace tables | B5/B6 turn invariants into schema/contracts; no missing/duplicated B2 ID. |
| Eight cross-feature flows preserve permission, context, deletion and late-result rules | Flow table and new consistency clarification | B5/B6 make acceptance contracts concrete; Phase C/D tests real behavior. |
| Auth boundary does not presume Firebase fit or weaken B1.1 | B4-06 and B3 dependency register; O-B4-05 conditional | B3 resolves provider, P1/I1/D1/F01–F07 before concrete adapter, credential flows or unconditional B4 claim. |
| Transaction/job design distinguishes local atomicity from external delivery | Revised B4-07/08 and shared real transaction-scope rule; O-B4-03/04 approved | B5 proves Prisma transaction/constraints with real PostgreSQL; B8 proves operational recovery. |
| Integrations, security, tests and Deferred have receivers and limits | B4-09–11 and D01–D11 table | B5–B9/Phase E complete respective evidence before production. |

**Coverage check:** 10/10 B1 groups, 43/43 distinct B2 Use Cases and 8/8 cross-feature flows are mapped. The owner-approved module catalog covers account/session, Environment identity, Camera/image lifetime, four-language Vocabulary, Collection references, Study result replacement, Progress-owned Goal/XP/Streak/transition days, 18+ Community/moderation, Profile and Notifications. Out-of-MVP previews remain excluded. The Architecture Consistency Check found and corrected the three design-level ownership/dependency issues; no new B1/B2 product Blocking was found. B3 Authentication fit remains unresolved.

**Quality Gate result:** [PHASE_B4_QUALITY_GATE.md](PHASE_B4_QUALITY_GATE.md) records criterion-level Pass/Conditional/Deferred findings and the **Owner Accepted Conditional Pass**. **Unconditional Pass is unavailable** until B3 Authentication dependencies are resolved and their B4 impact rechecked. B4 is closed at Architecture level. B5 begins by separate conditional owner authorization; no implementation pass or production-readiness claim is made here.

**Verification limit:** This is a document and topology review. No source change, dependency installation, Cloud gate, test/build, PostgreSQL product schema, provider evaluation or runtime verification was performed. `git diff --check` and untracked-document checks are reported separately in the turn response.
