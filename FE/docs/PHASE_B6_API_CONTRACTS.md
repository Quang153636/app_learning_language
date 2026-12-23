# LINGOLENS — B6 API Contracts Batch Discovery

D11 C12–C14 amendment • [D11 C12–C14 evidence and runbook](PHASE_D11_C12_C14.md) covers the opt-in I05 evidence binding and the private U15a/U15/U16 HTTP test DTOs. See [isolated OpenAPI](PHASE_D11_HARNESS_OPENAPI.json). Eight routes are exercised in the Nest harness. No new catalog entries or Flutter handoff.

D11 approved design amendment • U15a adds one Conditional Moderation operation to the historical 107. Current totals are 108 distinct IDs and method/path pairs, 62 Required and 46 Conditional, including 5 owned by Moderation. The scoped handoff stays at 53. [Safety OpenAPI design](PHASE_D11_PROPOSED_OPENAPI_DELTA.json) extends U15 with a reference branch. U15a is HTTP design only. [Harness evidence](PHASE_D11_BACKEND_IMPLEMENTATION.md) records U16/U17 limits. Earlier review totals remain historical.

**C7.3 local overlay (2026-12-19; Owner review pending):** The [30-operation OpenAPI artifact](PHASE_C7_3_LOCAL_OPENAPI.json) describes only the [Owner Accepted C7.2 local handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md): 22 learning routes and eight B3-conditional Identity bootstrap routes. [C7.3 evidence](PHASE_C7_3_CROSS_MODULE_CONTRACT_COMPLETION.md) records request/response schema checks and fixture-backed cross-module E2E. E02 still lacks B6's `Location` because a resource-specific GET URI has not been approved; Study resume remains outside B6; M01, P04 and P05 retain their gates. No catalog row, method/path or production status changed.

**C7.2 local interface overlay (2026-12-19):** [Phase D handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) selects 22 local learning operations plus 8 B3-conditional local Identity bootstrap operations; it does not expose the remaining 24 HTTP operations as ready for general Flutter integration. I11's local `SessionContext` now includes `status`, `absoluteExpiresAt` and `idleExpiresAt` alongside the original Account/session and active Environment/context identifiers. The shared problem response uses correct titles for 412/428/422 while retaining stable application codes. The 107-operation catalog, B3/B8 gates and production verification status are unchanged. [C7.2 evidence](PHASE_C7_2_LOCAL_API_CAMERA_DIAGNOSIS.md) records the scoped verification.

**C6.5D I21 internal lifecycle overlay (2026-12-19):**

The internal I21 coordinator implements signed-in session/version/fresh reauth and final consequences confirmation, immediate `DELETING` cutoff, one receipt/job and bounded owner cleanup. **No I21 HTTP route** is opened: B6 `202 + Location` depends on I23a scoped proof/status after session revocation. I22a/I23a and I17 remain B3/B8 gated. Failed or late cleanup is never a completed response; backup/provider deletion is a separate claim. The Account-ID dedupe receipt is removed 30 days after active completion. See [C6.5D evidence](PHASE_C6_5D_ACCOUNT_DELETION.md). Older C6.4 wording about implementation readiness is historical.

**C6.5C U05/U09 overlay (2026-12-19; Scoped Local Verified, Owner review pending):** [C6.5C evidence](PHASE_C6_5C_COMMUNITY_MEDIA_RETENTION_CLEANUP.md) verifies the B6 author Post confirmation and versioned Comment deletion semantics through an internal Community flow only. Exact Account, active Environment/context, version and U05 confirmation are checked; thread/reply/revision/interaction/notices are cleaned transactionally and late moderation cannot republish them. **No U05/U09 HTTP route is opened** while Community Rules and B3/B8 gates remain. No UGC/Avatar media route is represented as ready. C6.5A/B are Owner Accepted; older contract/readiness overlays below are historical.

**C6.5B E05 implementation overlay (2026-12-19; Scoped Local Verified, Owner review pending):** `POST /api/v1/me/environments/{environmentId}/deletion-confirmations` implements the approved `200 DeletionState` contract with opaque session, exact owner, strong Environment version, original context version, explicit confirmation, fresh scoped reauthentication, required active replacement and Account-scoped idempotency. [E05 evidence](PHASE_C6_5B_LEARNING_ENVIRONMENT_DELETION.md) records atomic access cutoff and receipt state; `200` does not assert backup/provider erasure. An inactive target preserves the active choice; the last target returns Choose Language. C6.5A is Owner Accepted. Production E05 remains B3/B8/D04 gated; older design-only lines below are historical.

**C6.5A implementation overlay (2026-12-19; Scoped Local Verified, Owner review pending):** V08 and L07 confirmation routes implement the approved B6 POST contract with opaque session, exact active Environment/context, strong version precondition and final confirmation; success is 204. [C6.5A evidence](PHASE_C6_5A_VOCABULARY_COLLECTION_DELETION.md) records local transaction, redaction, concurrent-request and HTTP results. Former C4.4 “Blocked” and C6.4 design-only V08/L07 lines below are historical for these operations. Production B8/D04 and other destructive operations remain gated.

**C6.4 design overlay (2026-12-19; Batch A Owner Approved, Batch B Decision Gate):** [C6.4 Retention & Data Lifecycle Design](PHASE_C6_4_RETENTION_DATA_LIFECYCLE_DESIGN.md) maps I17/I21/I22a, E05, C04, V08, L07, U05/U09, M05, N08 and implicit expiry/cleanup to their owners. Batch A approves V08 deleted-content/snapshot redaction with minimal accepted learning facts, L07 Collection-only deletion with Vocabulary preserved, and minimized UGC audit/deletion receipts. The former proposed V08/L07 shared snapshot-redaction rule is corrected; a content-free tombstone is not presumed approved. Batch B clocks, backup/provider evidence and disclosure remain Open. No B6 operation or route is changed; destructive flows remain Blocked by B8/D04 and separate B3/B8 gates. C6.3 local fixture result is Owner Accepted — Scoped Local Verified; N07/N07a/N08 and durable OTP Email remain Blocked.

**C3 continuation overlay (2026-12-17; awaiting owner review):** Protected local S01 now has a conservative multiple choice Quiz path for EN/ZH/JA/KO; S02/S03 support frozen options and answer protection; S04–S06 include a guarded local resume route; S07 and P02 have history/statistics reads; E01 now has owned Environment Progress summaries, and L01 has status/`reviewDue` filters. These routes are implementation overlays, not revisions to the Owner Accepted B6 Conditional Pass or final OpenAPI. Quiz semantic ambiguity, D04 retention, local resume contract alignment and large-history query proof remain open. [C3 evidence](PHASE_C3_STUDY_PROGRESS.md) is current; the older overlay below is historical.

**Protected C3 local overlay (2026-12-17; pending owner review):** S01–S06 now have scoped local Flashcard routes backed by original opaque session/context and Study–Progress transaction; S02a reveal is included. S01 Quiz remains unavailable because unambiguous multilingual distractor quality is not yet verified. P01 has a protected active-Environment overview. S07, P02, E01 Progress summary and L01 Progress filters remain open. Paused-session resume and full history/retention contracts are not claimed complete. See [C3 implementation evidence](PHASE_C3_STUDY_PROGRESS.md). The B6 operation inventory and Owner Accepted Conditional Pass remain unchanged.

**Protected C2 implementation overlay (2026-12-17; pending owner review):** Local guarded L01–L06 routes now exist under the approved operation paths. L01 covers saved-item search, newest/oldest, scoped cursor and Collection filtering; status and `reviewDue` remain blocked by C3. L02 returns the complete bounded set of at most 50 owned Collections in the page envelope. L03/L04 enforce normalized names and version checks; L05 adds membership pairs atomically; L06 removes one membership. Exact local DTO/error shapes await final OpenAPI alignment. See [C2 implementation evidence](PHASE_C2_VOCABULARY_LIBRARY.md). This overlay does not change the 107-operation B6 design inventory or its Owner Accepted Conditional Pass.

**Phase C local E01/E03/E04 overlay (2026-12-16):** Real-session protected routes now expose owned Environment list, CAS active switch and Progress-owned next-day Goal update. The local DTOs use decimal-string context/ordinal and a `"goal-N"` If-Match/ETag for E04. E01's B6 per-Environment Progress-summary portion remains blocked until C3 has accepted assessment/credit projections; no zero-valued fixture summary is presented as production data. [C1 evidence](PHASE_C1_ACCOUNT_ENVIRONMENT.md) records exact coverage. The 107-operation design baseline is unchanged.

**Phase C protected E02 overlay (2026-12-16):** Following Authentication Foundation Owner Acceptance (Scoped Local Verified), `POST /api/v1/me/environments` is exposed only on local Backend with real opaque-session Guard, B6 `Idempotency-Key`, first learning zone/Goal/language validation and transaction-time session check. HTTP E2E covers the accepted create and same-key retry; E01/E03/E04 and C2/C3 business operations remain unimplemented. This does not change the 107-operation design inventory or B6 Conditional Pass.

**Phase C Authentication implementation overlay (2026-12-16):** O-C-AUTH-01–03 approve Backend-owned Authentication. Local HTTP routes now cover a limited I01/I03–I05/I10–I14 subset; I02, I06–I09, I15 onward and all C1–C4 public business routes remain unimplemented. The first slice uses a Pending-attempt continuation capability, purpose-bound Initial OTP and Backend opaque bearer token; exact runtime scope and missing proof/recovery paths are in [PHASE_C_AUTHENTICATION_FOUNDATION.md](PHASE_C_AUTHENTICATION_FOUNDATION.md). The 107-operation B6 design count and historical conditional gate remain unchanged.

**Status (2026-12-14, Asia/Saigon): B6 Completed — Owner Accepted (Conditional Pass).** Owner approved O-B6-01–12 at the stated principle/conditional levels and R-B6-01–07 with the adjustments in the Final Contract Review below. The Owner Accepted inventory has **107 distinct HTTP operations**; the count is a consequence of the required business interfaces, not a quota. B5 Database Design is **Completed — Owner Accepted (Conditional Pass)** with 48 other MVP design tables and `operation_receipt` retained as the forty-ninth for justified commands. This document is design evidence, not NestJS controllers, generated DTO/client code or a deployed API. B3 remains **Partially Completed — Owner-approved Deferral**; Firebase Authentication is unconfirmed and P1/I1/D1/F01–F07 remain Open. Provider-specific Authentication exchanges and credential mutations are **B3-gated**. B1/B2/B4/B5 decisions and D01–D11 retain their accepted status and completion gates.

**Sources:** [B1 decisions](PHASE_B1_DISCOVERY.md), [B1 overall gate/D01–D11](PHASE_B1_OVERALL_QUALITY_GATE.md), [B2 43 Use Cases](PHASE_B2_FUNCTIONAL_SPEC.md), [B3 technology](PHASE_B3_TECHNOLOGY_EVALUATION.md), [B4 module ownership](PHASE_B4_BACKEND_ARCHITECTURE.md), [B5 catalog/DB-01–10/B6 handoff](PHASE_B5_DATABASE_DESIGN.md), [B5 Conditional Pass](PHASE_B5_QUALITY_GATE.md), [product](PRODUCT_SPEC.md), [architecture](ARCHITECTURE.md), [map](PROJECT_MAP.md) and [roadmap](DEVELOPMENT_ROADMAP.md). The present Flutter `FE/lib/` has `ProviderScope`, GoRouter and feature-first Presentation pages. `main.dart` initializes Firebase Core. Production feature repositories/data sources are absent; `__preview` routes and fixtures are debug-only and cannot supply API defaults, entitlements, endpoint shapes or extra MVP features. In particular, Preview friends/groups/chat, multiple Community images, Dark theme and notification friend actions are not B1-approved production contracts.

**Scope:** HTTPS REST for all eleven B4 business owners. Shared transport and cross-module flows belong to the HTTP application edge, without a generic CRUD module for every database row. The owner-approved principles and corrected 107-operation design are documented here; the B6 Quality Gate is Owner Accepted (Conditional Pass). B3/B7/B8-dependent details retain their named completion conditions.

**Owner disposition for the B6-01–12 proposal headings:** O-B6-01, 02, 04, 05, 06, 07, 08, 09, 11 and 12 are **Approved at principle level**. O-B6-03 approves the endpoint inventory after the owner-directed consistency corrections below; O-B6-10 keeps OpenAPI 3.1.2 as a **conditional draft target**, with tooling/version verification later. R-B6-01/02/05/06 are Approved, R-B6-03 retains V09 until B7 and merges P03 into L01 upon the documented proof, and R-B6-04/07 remain Conditional at B3/B8. The pre-review Open Decision table and API Contract Review addendum below are historical decision inputs; the Final Contract Review and separate Quality Gate document govern current status.

## B6-01 — API conventions (Open)

| Decision | Recommended contract and reason | Meaningful alternative / trade-off | Acceptance |
| --- | --- | --- | --- |
| Transport/version | HTTPS JSON under `/api/v1`; major path version changes only for incompatible contract changes. HTTP verbs follow resource semantics; `GET` is read-only, `POST` creates/actions, `PUT` replaces a named selection, `PATCH` changes selected fields, `DELETE` ends an owned lifecycle. Paths use plural lowercase kebab-case nouns and opaque exact IDs. | Header-only versioning keeps paths short but complicates debugging and mobile compatibility. Action resources are preferable to pretending every business transition is CRUD. | OpenAPI contains every path/status and explicit deprecation/migration rule; no `/__preview` production path. |
| JSON and types | `camelCase` JSON, UUID strings for externally addressable IDs, RFC 3339 UTC instants with offset `Z`, IANA zone name, positive logical `learningDayOrdinal` plus stable opaque `learningDayId`; language enum `EN/ZH/JA/KO` only when supported. Unicode strings preserve content; DB-09 keys are server-derived and never sent as client authority. | Exposing database `snake_case` couples Flutter to persistence. Calendar-label-only day IDs fail B1.7-R1 when labels jump/repeat. | One accepted result has one exact Environment/day identity across devices; no email/provider UID used as Account ID. |
| Body/response | One typed resource or result object, no blanket `{data:...}` wrapper; lists use `{items,nextCursor,hasMore}`. Server returns its accepted state/version. `201` new resource, `200` state/action or replay, `202` accepted asynchronous work, `204` completed delete with no body; `Location` for new/async status resources. | A universal envelope adds boilerplate and weak typing without a cross-cutting requirement. Returning only success booleans forces extra reads and hides accepted identity. | Flutter can reconcile lost responses from stable resource/status URLs; response never exposes ORM rows or secrets. |
| Required/optional/null | Required field must appear; optional omitted field means no requested change; explicit `null` clears only a field whose contract allows clearing. Reject unknown write fields, invalid enum and nonfinite number. Server-managed fields (owner, time, version, status) are never client-writable unless a named command permits transition. | Treating absent and null alike makes safe PATCH impossible. Silent defaults may turn Preview values into business rules. | Examples cover omitted, null and invalid cases; EN/10/age/adult/notification opt-in are never silently chosen. |
| Context/version | Authenticated requests use a Backend opaque session carrier; exact `environmentId` is in the path when learning-scoped. Mutations also carry the Backend-issued `contextVersion` for original active selection and `If-Match`/expected resource version where needed. Server rechecks session, status, exact ownership, live state and generation at acceptance. | A client-selected language code or device-local active choice is simpler but permits stale cross-environment writes. | Switching away and back never validates an old write; stale versions conflict without partial effects. Carrier/cookie/CSRF details remain B8/B3. |
| Errors/observability | Use `application/problem+json` with stable `code`, safe `detail`, `correlationId`, retry class and optional field errors; return the same correlation ID header on success and failure. No account enumeration, raw OTP, provider token, private media key or moderation evidence in responses/logs. | Ad hoc translated strings are easy initially but break client recovery; HTTP status alone cannot distinguish invalid context from stale resource. | Flutter maps stable codes to Vietnamese copy; server logs only minimal safe identifiers. |

The proposed error shape follows [RFC 9457](https://www.rfc-editor.org/rfc/rfc9457.html); status semantics follow [RFC 9110](https://www.rfc-editor.org/rfc/rfc9110.html). Neither reference makes the application-specific codes below automatically approved.

## B6-02 — Authorization and original context (Open proposal from approved rules)

| Guard | Meaning and data scope | Failure behavior |
| --- | --- | --- |
| `V` | Visitor/no learning session. Registration, login and recovery only; protected continuation/proof is purpose- and flow-bound. | Generic non-enumerating response where B1.1 requires it. |
| `P` | Pending Verification or restricted social registration; only proof/continue/exit actions. | No Environment, Camera, Library, Study, Community or learning session. |
| `A` | Completed Active internal Account with valid Backend opaque session. Read account-owned data or allowed management action. | Suspended/deleting/expired/revoked denied at Backend, regardless of provider token. |
| `AE` | `A` plus exact owned **active** Environment and original `contextVersion`/origin session for mutable learning work; inactive summaries need only `A`. | Stale/foreign/deleted environment rejected; no redirect to current language. |
| `C` | `AE` plus 18+ Community eligibility, current Community Rules acceptance and target language/block/moderation visibility. | No UGC read/write when eligibility or source right is lost. |
| `R` | `A` plus fresh 300-second reauthentication scoped to account, current session and operation; additional old/new email, password or method proofs still required where B1.1 says so. | Wrong scope, session or provider identity rejected. |
| `W` | Website/no learning-session ownership proof for deletion, suspended review or lost-email review. Gives only the named action, never a learning session. | Missing independent evidence leads to authorized ownership review, not a bypass. |
| `S` | Designated authorized staff action for moderation/suspension/ownership review; exact role, evidence and audit policy belong B8. | No self-asserted staff flag or client-controlled role. |

Provider evidence may authenticate a method but **never** independently grants `A`, `AE`, `C` or `R`. Internal Account ID is stable and distinct from email/provider UID. Backend authorization is rechecked before reads that expose private data and at the accepting transaction for mutations. Auth session issuance, proof exchange, credential mutation, provider linking/unlinking and revocation remain **B3-conditional**; B6 documents intended business interfaces without finalizing those proof DTOs or provider routes.

## B6-03 — Endpoint catalog and operation legend (Open)

Every row inherits B6-01/02 validation, safe errors and ownership. `AL` = aggregate-local stable identity/version dedup; `RC` = proposed separate `operation_receipt`; `CAS` = expected version/context compare-and-swap; `TX` = one same-store acceptance across B4 owners; `J` = accepted durable effect intent; `RO` = read only. `P-B3` marks a **provisional** path and DTO whose proof/credential details cannot be approved until B3. `S-B8` marks staff/web operating proof and roles pending B8. Response symbols are defined in B6-04. Each row's error codes add to the common 400/401/403/404/429/500 taxonomy in B6-05; a target hidden by block is generally 404 to an unauthorized reader.

### Identity & Access — A01–A10

| ID; method/path | Guard; request → accepted response/status | Validation, transaction/idempotency and distinguishing errors |
| --- | --- | --- |
| I01 `POST /api/v1/registrations/email` | `V`; `EmailRegistrationStart` → `RegistrationAttempt` 201 or generic accepted outcome 202 | Name/email/password/Terms/Privacy B1.1; unique email claim + attempt `TX/AL`; no enumeration or learning rights. `VALIDATION`, `RATE_LIMITED`. `P-B3` credential entry route. |
| I02 `GET /api/v1/registrations/{attemptId}` | `P`; flow-bound continuation proof → `RegistrationAttempt` 200 | Only owner of exact live attempt; 168h expiry. `PROOF_REQUIRED`, `ATTEMPT_EXPIRED`. `P-B3`. |
| I03 `POST /api/v1/registrations/{attemptId}/verification-requests` | `P`; `OtpIssueRequest` → `VerificationChallenge` 202 | Server binds distinct `Initial Registration` or `Social Registration Email` purpose to attempt; 60s/3h/5d limits, no expiry reset `AL/J`. `RATE_LIMITED`, `ATTEMPT_EXPIRED`. |
| I04 `POST /api/v1/registrations/{attemptId}/email-verifications` | `P`; `OtpCheck` → `VerificationResult` 200 | Six digits, 600s, five misses/code, ten aggregate/30m; Social proof also binds provider identity and flow; consume once `TX/AL`. `OTP_INVALID_OR_EXPIRED`, `RATE_LIMITED`. |
| I05 `POST /api/v1/registrations/{attemptId}/completion` | `P`; `RegistrationCompletion` → `AccountEntry` 201 | Verified email, current policies/name/collision; one Account + claim/proof `TX/AL`; full session exchange `P-B3`. `POLICY_CHANGED`, `COLLISION_GENERIC`. |
| I06 `POST /api/v1/registrations/restarts` | `V`; `RestartRequest` → `VerificationChallenge` 202 | Purpose isolated Restart or Pending Recovery; old attempt unchanged until proof + replacement `AL/J`; generic reply. `P-B3` continuation rights. |
| I07 `POST /api/v1/registrations/restarts/verifications` | `V`; `OtpCheck` → `VerificationProof` 200 | 600s OTP and 900s one-use proof bound to email/purpose/flow; no login. `AL/TX`. `OTP_INVALID_OR_EXPIRED`. |
| I08 `POST /api/v1/registrations/replacements` | `V`; `ReplacementRegistration` → `RegistrationAttempt` 201 | Fresh data, proof, recheck claim; old attempt invalidated only with successful replacement `TX/AL`. `PROOF_INVALID`, `COLLISION_GENERIC`. `P-B3` for social variant. |
| I09 `POST /api/v1/registrations/social` | `V`; provider evidence + current policy/name/email proof → `RegistrationAttempt/AccountEntry` 201/202 | One limited attempt/provider identity, 168h, no auto-link; exact exchange/credential path `P-B3`. `EMAIL_VERIFICATION_REQUIRED`, `COLLISION_GENERIC`. |
| I10 `POST /api/v1/sessions` | `V`; fresh method evidence + Remember Me choice → `SessionEntry` 201 | Account Active/completed and linked identity; normal 7d/24h or Remember Me 30d/7d; provider proof/token carrier `P-B3`. `ACCOUNT_RESTRICTED`. |
| I11 `GET /api/v1/me/session` | `A`; none → `SessionContext` 200 | Backend authoritative expiry, Account status and active Environment; `RO`. `SESSION_EXPIRED`. |
| I12 `DELETE /api/v1/me/session` | `A`; none → 204 | End current Backend session and device Push eligibility `TX/J/AL`; repeat cannot restore. `SESSION_REVOKED`. |
| I13 `DELETE /api/v1/me/sessions` | `A`; valid current session → 204 | B1.1-17d approves logout-all without a separate reauthentication condition. Revoke all Backend sessions including current `TX/J/AL`; retry cannot restore them. |
| I14 `POST /api/v1/me/reauthentications` | `A`; fresh linked method evidence + `operationScope` → `ReauthGrant` 201 | Exact account/session/scope, fixed 300s; no cached provider sign-in/device unlock. Proof exchange `P-B3`. `IDENTITY_MISMATCH`. |
| I15 `GET /api/v1/me/sign-in-methods` | `A`; none → `MethodSummary[]` 200 | Only own verified usable methods, no provider secrets `RO`; provider mapping `P-B3`. |
| I16 `POST /api/v1/me/sign-in-methods` | `R`; new method evidence + required email/password proof → `MethodSummary` 201 | Explicit link/add only, no email auto-merge, cannot steal another identity `TX/J/CAS`; proof DTO/provider action `P-B3`. `IDENTITY_CONFLICT`. |
| I17 `POST /api/v1/me/sign-in-methods/{methodId}/removal-confirmations` | `R`; method-specific proofs and final confirmation in body → 204 | Never remove last usable method; password removal requires current password + fresh retained social identity and revokes sessions `TX/J/CAS`; `P-B3`. `LAST_METHOD`, `REAUTH_REQUIRED`. No sensitive proof in URL/query or DELETE body. |
| I18 `POST /api/v1/me/password-changes` | `R`; current/new password → 204 | B1.1-16a, other sessions revoked/current reauth, recovery proofs invalidated, security email `TX/J`; credential mutation `P-B3`. `PASSWORD_POLICY`. |
| I19a `POST /api/v1/password-recoveries` | `V`; email → `VerificationChallenge` 202 | Generic response; only completed verified Email/Password method receives purpose-isolated OTP; issue limits `AL/J`; `P-B3`. |
| I19b `POST /api/v1/password-recoveries/{flowId}/verifications` | `V`; six-digit OTP → `VerificationProof` 200 | 600s OTP/900s account-scoped proof; no session `TX/AL`; `P-B3`. `OTP_INVALID_OR_EXPIRED`. |
| I19c `POST /api/v1/password-recoveries/{flowId}/completion` | `V`; proof + new password → 204 | B1.1-16a, consume proof, revoke all LINGOLENS sessions and old recovery rights, send notice; no auto-login `TX/J/AL`; `P-B3`. `PROOF_INVALID`. |
| I20a `POST /api/v1/me/email-changes` | `R`; new email and old/new ownership verification start → `EmailChangeState` 202 | Old email remains valid; proof issuance is purpose-bound `AL/J`; lost-old-email review `W/B8`, provider mutation `P-B3`. |
| I20b `POST /api/v1/me/email-changes/{flowId}/completion` | `R`; valid old/new proofs or approved ownership review → `EmailChangeState` 200 | Collision recheck, atomic switch and old/new security notices `TX/J/CAS`; incomplete proof changes nothing; `P-B3/S-B8`. |
| I21 `POST /api/v1/me/deletion-requests` | `R`; consequences confirmation → `DeletionRequest` 202 + scoped `Location` I23a | One accepted lifecycle, immediate session/recovery revocation, seven-day active-data deadline `TX/J/RC`. `REAUTH_REQUIRED`, `ACCOUNT_DELETING`. |
| I22 `POST /api/v1/ownership-reviews` | `W`; scoped verified method/email evidence or review request → `ReviewReceipt` 202 + scoped `Location` I23b | Website path for suspended deletion/lost-email review; no learning session, staff proof/audit `S-B8`, exchange `P-B3`. Generic response protects account status. Moderation appeal stays U17. |
| I22a `POST /api/v1/public/deletion-requests` | `W`; scoped ownership proof + consequences confirmation → `DeletionRequest` 202 + scoped `Location` I23a | Independent website path for logged-out/Suspended owner; method and verified contact proof or authorized R2d review. No learning session; one accepted deletion lifecycle `TX/J/RC`; `P-B3/S-B8`. |
| I23a `GET /api/v1/public/deletion-requests/{requestId}` | `W`; purpose-bound ownership proof → `DeletionRequestStatus` 200 | Only owner of the exact accepted deletion process; minimal stage/expected completion, no learning session or private data. Final proof carrier `P-B3/S-B8`; `RO`. |
| I23b `GET /api/v1/public/ownership-reviews/{reviewId}` | `W`; purpose-bound review proof → `ReviewStatus` 200 | Only exact claimant and purpose, no staff evidence or Account enumeration; final proof carrier `P-B3/S-B8`; `RO`. |

I20a/b share one B2 outcome. Staff suspension/restoration decision paths are specified under Moderation/Identity governance only after B8 roles and evidence are fixed. Website deletion must remain independent of app installation, with exact ownership proof defined by B3/B8.

### Learning Environment, Camera and Vocabulary — E01–E04/C01–C03/V01–V03

| ID; method/path; owner | Guard; request → accepted response/status | Validation, transaction/idempotency and distinguishing errors |
| --- | --- | --- |
| E01 `GET /api/v1/me/environments`; Environment | `A`; none → `EnvironmentSummary[]` 200 | Own active/inactive summaries, exact IDs, current/pending Goal and safe per-Environment Progress summary via owner projection `RO`; no switch required. |
| E02 `POST /api/v1/me/environments`; Environment flow | `A`; language, Goal, confirmed learning zone when first → `EnvironmentSummary` 201 | Supported missing language, Goal 5/10/20; first create+Goal+active choice `TX/RC`; additional create does not switch. `ENVIRONMENT_EXISTS`, `ZONE_CONFIRMATION_REQUIRED`. |
| E03 `PUT /api/v1/me/active-environment`; Environment | `A`; exact `environmentId`, `expectedContextVersion` → `ActiveEnvironment` 200 | Same owner/live; CAS monotonic generation; reselect current is no-op, stale conflict does not drop unsaved work `CAS/AL`. `CONTEXT_CONFLICT`. |
| E04 `PATCH /api/v1/me/environments/{environmentId}/goal`; Progress | `A`; `goal`, expected Goal version → `GoalState` 200 | Owner may edit inactive Goal; next logical day, last accepted value wins, current value cancels pending `CAS/AL`. `GOAL_INVALID`. |
| E05 `POST /api/v1/me/environments/{environmentId}/deletion-confirmations`; Environment flow | `R`; required `replacementEnvironmentId` when another Environment remains, expected versions and final confirmation in body → `DeletionState` 200 | Exact owner; access removal and active replacement/Choose Language accepted atomically, durable physical cleanup separate; late work invalid `TX/J/RC`. `REPLACEMENT_REQUIRED`, `VERSION_CONFLICT`. No DELETE body. |
| C01 `POST /api/v1/environments/{environmentId}/camera-requests`; Camera | `AE`; Cloud-purpose choice + still media → `CameraRequest` 202 | App capture/OS permission precede call; valid image/orientation, original session/context, fixed 60m use; protected upload representation `B7-Open`, `TX/J/RC`. `IMAGE_INVALID`, `CLOUD_CHOICE_REQUIRED`. |
| C02 `GET /api/v1/camera-requests/{requestId}`; Camera | `AE`; none → `CameraRequest/DetectionResult` 200 | Exact original context; candidate list and box one-to-one, no-result distinct from provider failure `RO`. `IMAGE_EXPIRED`, `CONTEXT_INVALIDATED`. |
| C03 `POST /api/v1/camera-requests/{requestId}/detection-retries`; Camera | `AE`; expected request version → `CameraRequest` 202 | Reconcile paid/unknown attempt before new generation; no image-use extension `CAS/J/AL`. `OUTCOME_UNKNOWN`, `IMAGE_EXPIRED`. |
| C04 `DELETE /api/v1/camera-requests/{requestId}`; Camera | `AE`; expected version → 204 | Cancel/retake invalidates old result and starts bounded cleanup intent `CAS/J/AL`. `CONTEXT_INVALIDATED`. |
| C05 `POST /api/v1/camera-requests/{requestId}/selections`; Camera | `AE`; one `candidateId`, expected version → `SelectedObject` 201 | Candidate belongs exact live request, valid oriented box, single selection; no save/progress `CAS/AL`. `CANDIDATE_INVALID`. |
| V01 `POST /api/v1/camera-requests/{requestId}/candidates/{candidateId}/drafts`; Vocabulary flow | `AE`; selected object ref → `VocabularyDraft/GenerationJob` 201/202 | Exact selected candidate, language/content rules, no automatic save, source context fixed `TX/J/AL`; AI provider/model B7. `CANDIDATE_INVALID`, `GENERATION_UNAVAILABLE`. |
| V02 `GET /api/v1/vocabulary-drafts/{draftId}`; Vocabulary | `AE`; none → `VocabularyDraft` 200 | Only original valid context; text draft can outlive temporary image without photo exposure `RO`. `DRAFT_INVALIDATED`. |
| V03 `PATCH /api/v1/vocabulary-drafts/{draftId}`; Vocabulary | `AE`; corrected text + expected version → `VocabularyDraft` 200 | Cannot change language/environment/source object; recheck reading/audio `CAS/AL`. `CONTENT_INVALID`, `VERSION_CONFLICT`. |
| V04 `POST /api/v1/vocabulary-drafts/{draftId}/regenerations`; Vocabulary | `AE`; expected version + reason → `VocabularyDraft/GenerationJob` 200/202 | Same object/context, prior job superseded, paid unknown outcome reconciled `CAS/J/AL`. `DRAFT_INVALIDATED`, `OUTCOME_UNKNOWN`. |
| V05 `POST /api/v1/vocabulary-drafts/{draftId}/save`; Vocabulary flow | `AE`; exact draft version, source request/candidate provenance, reviewed duplicate candidate ID+version/decision and optional Collection IDs → `VocabularyItem` 201/200 replay | Recheck original session/context, content and semantic candidate version; same-env all-or-nothing membership, no Goal/XP `TX/RC`. Stale decision or candidate returns `DUPLICATE_REVIEW_REQUIRED`/`VERSION_CONFLICT`; no unrestricted text-to-word path. |
| V06 `GET /api/v1/vocabulary-items/{itemId}`; Vocabulary | `AE`; none → `VocabularyItem` 200 | Live exact active Environment, source/provenance minimal `RO`; deleted/foreign hidden. |
| V07 `PATCH /api/v1/vocabulary-items/{itemId}`; Vocabulary flow | `AE`; content + expected version → `VocabularyItem` 200 | Recheck duplicates/reading/audio; material edit updates Progress current state in same scope `TX/CAS`; history unchanged. `DUPLICATE_REVIEW_REQUIRED`. |
| V08 `POST /api/v1/vocabulary-items/{itemId}/deletion-confirmations`; Vocabulary flow | `AE`; expected version + final confirmation body → 204 | Remove memberships/current eligibility, preserve permitted history `TX/J/CAS`; no Collection deletion/revival and no DELETE body. |
| V09 `GET /api/v1/pronunciations`; Vocabulary | `AE`; exactly one of `draftId` or `itemId`, matching `contentVersion` → `AudioAvailability` 200 | Draft and saved item supported; current text/reading/language only, no private object key or old audio; failed/unavailable audio does not block text save `RO`; B7 transport/cache. |
| V10 `POST /api/v1/pronunciation-requests`; Vocabulary | `AE`; exactly one of `draftId` or `itemId`, matching `contentVersion` → `PronunciationRequest` 202 + status `Location` V09 | Generate/refresh current-version audio only; duplicate in-flight intent uses target+content version, no secret or raw TTS response `AL/J`; B7 provider/transport. |

#### C4.3 local V01–V05 implementation overlay (2026-12-19)

This overlay records the fixture-backed Backend shape; the approved B6 contract above remains the authority. V01 returns `202` with `Location: /api/v1/vocabulary-drafts/{draftId}` and a `GENERATING` draft. A durable `VOCABULARY_GENERATE` job runs once through the default-empty development/test fixture port. The draft identity is unique for `(accountId, sourceRequestId, selectedCandidateId)`. No arbitrary text prompt or automatic save endpoint exists. V02 returns `draftId`, status/version/generation, immutable environment/language/source request/candidate/label/normalized box, safe content when present, `duplicateCandidates`, and `savedItemId`. A READY text draft remains readable after Camera deletes its temporary image, provided the original session and active context still validate.

V03 accepts `expectedVersion` and only supplied text/reading fields. It rejects source, language and environment changes. A headword change clears old reading/audio and part of speech; a language requiring reading, such as ZH Pinyin, must supply a valid replacement in the same edit. Part of speech cannot be added by local correction without grounding evidence. V04 accepts `expectedVersion` and a nonempty reason, returns `202`, and requires the same selected candidate and live image. `OUTCOME_UNKNOWN` cannot be retried automatically or regenerated without reconciliation.

V05 requires `Idempotency-Key`, exact `expectedVersion`, `sourceRequestId`, `sourceCandidateId`, `duplicateReview`, and optional `collectionIds` (default empty). `duplicateReview` contains `decision` (`CREATE_NEW`, `DISTINCT_SENSE`, or `USE_EXISTING`), the exact current array `{id, version}` from V02, and `existingItemId` only for `USE_EXISTING`. `CREATE_NEW` is valid only with zero current candidates; `DISTINCT_SENSE` explicitly creates a separate sense; `USE_EXISTING` links the reviewed existing item. A stale candidate set returns `DUPLICATE_REVIEW_REQUIRED`. The single transaction writes the saved item when needed, same-environment memberships through a Library-owned transaction seam, draft state and receipt. The response projects the saved VocabularyItem content and identity. A matching replay returns `200` with the same item identity; first acceptance returns `201`. The save neither credits Goal/XP nor extends image retention. This overlay proves local fixture behavior only; C4.2D, Gemini runtime and Detection Quality remain Owner-approved Deferred.

#### C4.4 local V06/V07/V09/V10 implementation overlay (2026-12-19)

V06 returns the owned live saved item, minimal source label, content/material versions and Progress projection in the active Environment. It issues a strong `ETag: "vocabulary-{contentVersion}"`; its read does not open a LearningDay. V07 requires that `If-Match` and the original context. Missing/malformed precondition returns 428; stale version returns 412. It revalidates EN/ZH/JA/KO content and the exact current duplicate-candidate IDs/versions. `USE_EXISTING` is unavailable for an edit of the current item; distinct sense is deliberate. A normalization-only no-op preserves versions, audio and current Progress. Every persisted content/reading change is treated as material: one transaction increments content/material versions, clears prior audio and asks Progress to mark the new material due for review. Accepted Study/XP/Goal/Streak history remains; a pending Study question is invalidated by Study's source-version check.

V09/V10 accept exactly one `draftId` or `itemId` and an exact `contentVersion`; draft access also requires the original opaque session. V10 returns 202 and a V09 `Location`, with one durable target+version intent; repeated in-flight requests coalesce. Local fixture failure permits one explicit retry, capped at two attempts per target/version; unknown outcome cannot retry and no retry is automatic. V09 returns `AVAILABLE`, `PROCESSING`, `UNAVAILABLE` or `FAILED`, without an object key. A declared local WAV fixture can be retrieved only after another owner/context/version check through the scoped local `GET /api/v1/pronunciations/audio` helper. Its private in-memory bytes expire within one hour; it is a B7/B8 Conditional transport helper, not a new approved production business operation. The default fixture map is empty, so no voice is invented. Real TTS, production playback, quality and media retention remain unverified. V08 and L07 are **Blocked** by the B8-11/D04 Owner-approved retention matrix and B5 DB-07 tombstone/detached-history decision; no destructive route was implemented. See [C4.4 evidence](PHASE_C4_4_VOCABULARY_LIBRARY_COMPLETION.md).

### Library, Study and Progress — L01–L04/S01–S03/P01–P03

| ID; method/path; owner | Guard; request → accepted response/status | Validation, transaction/idempotency and distinguishing errors |
| --- | --- | --- |
| L01 `GET /api/v1/environments/{environmentId}/vocabulary`; Library | `AE`; search/status/`reviewDue`/sort/optional `collectionId`/cursor → `VocabularyPage` 200 | Saved items only; DB-09 four-script search. `reviewDue=true` uses B1.7 due date (not merely `Cần ôn`) and orders by due ordinal then stable item ID; `collectionId` lists one Collection without copying words. `RO`; `QUERY_INVALID`. |
| L02 `GET /api/v1/environments/{environmentId}/collections`; Library | `AE`; cursor → `CollectionPage` 200 | Own active Environment including empty Collections; no public/inactive detailed Library `RO`. |
| L03 `POST /api/v1/environments/{environmentId}/collections`; Library | `AE`; `name` → `Collection` 201 | Trim, 1–60 Unicode points, max 50/live Environment, approved `nameKey` equality `TX/AL`. `COLLECTION_NAME_CONFLICT`, `COLLECTION_LIMIT`. |
| L04 `PATCH /api/v1/collections/{collectionId}`; Library | `AE`; `name`, expected version → `Collection` 200 | Same validation, old name preserved on failure `CAS/AL`. `VERSION_CONFLICT`. |
| L05 `POST /api/v1/environments/{environmentId}/collection-memberships`; Library | `AE`; list of `{collectionId,itemId}` → `MembershipResult` 200 | Validate all before write; same live exact Environment; no draft auto-save or item copy `TX/AL`. `MEMBERSHIP_INVALID`. |
| L06 `DELETE /api/v1/collections/{collectionId}/items/{itemId}`; Library | `AE`; none → 204 | Removes only membership, never saved word/progress `TX/AL`. |
| L07 `POST /api/v1/collections/{collectionId}/deletion-confirmations`; Library | `AE`; expected version + confirmation body → 204 | Delete Collection/memberships only; sourced Study session cannot accept further work `TX/J/CAS`. `VERSION_CONFLICT`. No DELETE body. |
| S01 `POST /api/v1/environments/{environmentId}/study-sessions`; Study | `AE`; mode `FLASHCARD/QUIZ`, source `ALL/COLLECTION` → `StudySession` 201 | ≤20 assessed items; Flashcard ≥1 valid item, Quiz ≥1 valid question with 2–4 unambiguous choices; original session/context fixed. Two independent session intents are allowed, but a lost response cannot create an accidental second session; `TX/RC`. `SOURCE_EMPTY`, `QUESTION_UNAVAILABLE`. |
| S02 `GET /api/v1/study-sessions/{studySessionId}`; Study | `AE`; none → `StudySession` 200 | Original valid auth session/context; frozen Flashcard front or Quiz prompt/options only. Before accepted Quiz answer, exclude correct answer, `isCorrect`, distractor source IDs and any translation/reading that exposes it. After S02a, Flashcard back may be returned. `RO`; `STUDY_INVALIDATED`. |
| S02a `POST /api/v1/study-sessions/{studySessionId}/questions/{questionId}/reveal`; Study | `AE`; expected session/question version → `RevealedFlashcard` 200 | Flashcard only; Backend records one `revealed_at` for exact question/session before rating. This proves accepted reveal action, not actual reading; no practice result/XP `CAS/AL`. Quiz has no pre-answer reveal. |
| S03 `PUT /api/v1/study-sessions/{studySessionId}/questions/{questionId}/assessment`; Study flow | `AE`; Flashcard rating after S02a or Quiz option ID, expected assessment/session version → `AssessmentResult` 200/201 | No Quiz answer leak before acceptance. Quiz answer locks; only Flashcard rating can be replaced in still-valid session, preserving assessment ID/original day/order and no extra Goal/XP. One real Study–Progress transaction `TX/CAS/AL`; `QUESTION_INVALIDATED`, `VERSION_CONFLICT`. |
| S04 `POST /api/v1/study-sessions/{studySessionId}/pause`; Study | `AE`; expected version → `StudySession` 200 | Preserve accepted results, no false completion `CAS/AL`. |
| S05 `POST /api/v1/study-sessions/{studySessionId}/completion`; Study | `AE`; expected version → `StudySummary` 200 | At least one accepted assessment and all remaining valid items handled; source still valid, Backend accepts finish `TX/CAS/AL`. `STUDY_INCOMPLETE`, `STUDY_INVALIDATED`. |
| S06 `DELETE /api/v1/study-sessions/{studySessionId}`; Study | `AE`; expected version → 204 | Abandon; accepted results remain, unassessed cards create none `CAS/AL`. |
| S07 `GET /api/v1/environments/{environmentId}/practice-history`; Study/Progress projection | `AE`; cursor/range → `PracticeHistoryPage` 200 | Effective assessment only; original day/order after replacement, permitted redaction of deleted content `RO`; D04/B8. |
| P01 `GET /api/v1/environments/{environmentId}/progress/overview`; Progress | `AE`; none → `ProgressOverview` 200 | Current logical day, Goal/current pending, distinct practiced count, XP ≤100, environment Streak, due count and status summary for Home `RO`. No account-wide Streak. |
| P02 `GET /api/v1/environments/{environmentId}/progress/statistics`; Progress | `AE`; day/week/overall range → `ProgressStatistics` 200 | Monday-start weeks, accepted history only, separate saved/distinct-practiced/total attempts `RO`; stable logical day IDs. |
| P04 `GET /api/v1/me/learning-calendar`; Progress | `A`; none → `LearningCalendar` 200 | Account zone and pending transition; no device-local overwrite `RO`. |
| P05 `PUT /api/v1/me/learning-timezone`; Progress | `A`; IANA zone + expected calendar version → `LearningCalendar` 200 | Deliberate change, one pending transition; B1.7-R1 old day/transition ≥24h rule; no retroactive metrics `TX/CAS`. `TIMEZONE_TRANSITION_PENDING`. |

E04 is Progress-owned even though the user reaches it from Environment settings. S03 has one HTTP acceptance that coordinates Study and Progress; no separate client call may award XP or Goal.

### Community and Moderation — U01–U06

| ID; method/path; owner | Guard; request → accepted response/status | Validation, transaction/idempotency and distinguishing errors |
| --- | --- | --- |
| U01 `GET /api/v1/environments/{environmentId}/community/feed`; Community | `C`; newest/popular, `hasImage`, `bookmarkedByMe`, optional approved `topicId`, cursor → `PostPage` 200 | Same active language; private bookmark view is filtered through current visibility/block/18+/Rules. Popular counts valid rolling seven-day interactions. `hasImage` uses approved visible image only; `topicId` unavailable until D08 owner list. `RO`; `COMMUNITY_INELIGIBLE`. |
| U02 `GET /api/v1/community/posts/{postId}`; Community | `C`; none → `PostDetail` 200 | Recheck target live/visible, exact language, block and origin; public readers receive accepted revision only. Author may see own pending/rejected revision; viewer's Like/Bookmark state includes relation version for safe toggles. Hidden target returns safe 404; `RO`. |
| U03 `POST /api/v1/environments/{environmentId}/community/posts`; Community | `C`; title/body/optional one confirmed media submission bound to Account+Environment+revision+intent → `PostSubmission` 201/202 | Title 1–100, body 1–2000 Unicode points; no topic until D08. Screen complete text+image before public projection; failed media never produces an unintended text-only post `TX/J/RC`. `CONTENT_REJECTED`, `MEDIA_INVALID`. |
| U04 `PATCH /api/v1/community/posts/{postId}`; Community | `C`; text/image action + expected version → `ContentRevision` 202 | Author only, immutable pending revision, accepted old projection remains `TX/CAS/AL`. `REVISION_PENDING`, `VERSION_CONFLICT`. |
| U05 `POST /api/v1/community/posts/{postId}/deletion-confirmations`; Community | `C`; expected version + final confirmation body → 204 | Author deletion only; authorized staff uses U18 decision. Invalidate replies/interactions/notices and late decisions `TX/J/CAS`; no DELETE body. |
| U06 `GET /api/v1/community/posts/{postId}/comments`; Community | `C`; cursor → `CommentPage` 200 | Public readers receive visible one-level replies in stable order; author may see own pending/rejected comment status separately. Blocked/hidden comments are excluded from public projection `RO`. |
| U07 `POST /api/v1/community/posts/{postId}/comments`; Community | `C`; body + optional `parentCommentId`, original context → `CommentSubmission` 201/202 | Valid target, same language, depth ≤1, screened before public. A server-generated comment ID is unknown after a lost response and separate identical comments may be intentional, so `TX/J/RC` is justified; `COMMENT_PARENT_INVALID`. |
| U08 `PATCH /api/v1/community/comments/{commentId}`; Community | `C`; body + expected version → `ContentRevision` 202 | Author only, old accepted text remains until decision `TX/CAS/AL`. |
| U09 `DELETE /api/v1/community/comments/{commentId}`; Community | `C`; expected version → 204 | Author deletion only; authorized staff uses U18 decision. Invalidate dependent notices and replies safely `TX/J/CAS`. |
| U10 `PUT /api/v1/community/posts/{postId}/like`; Community | `C`; expected relation version/initial precondition → `InteractionState` 200 | One like/account/post, stale PUT after unlike fails 412 rather than reactivating; relation version in U02 `TX/CAS/AL`. `TARGET_UNAVAILABLE`. |
| U11 `DELETE /api/v1/community/posts/{postId}/like`; Community | `C`; expected relation version header → 204 | Unlike removes Popular/notice contribution; stale DELETE after newer Like fails 412; no XP or DELETE body `TX/CAS/AL`. |
| U12a `PUT /api/v1/community/posts/{postId}/bookmark`; Community | `C`; expected relation version/initial precondition → `InteractionState` 200 | Private bookmark, not public share; stale PUT after unbookmark fails 412 `TX/CAS/AL`. |
| U12b `DELETE /api/v1/community/posts/{postId}/bookmark`; Community | `C`; expected relation version header → 204 | Only own bookmark; stale DELETE after newer bookmark fails 412; no DELETE body `TX/CAS/AL`. |
| U13a `PUT /api/v1/me/blocked-accounts/{accountId}`; Community | `A`; expected block relation version/initial precondition → `BlockState` 200 | Account-wide reciprocal Community visibility and notice suppression; old block after unblock fails 412, self-block invalid `TX/J/CAS/AL`. |
| U13b `DELETE /api/v1/me/blocked-accounts/{accountId}`; Community | `A`; expected block relation version header → 204 | Old unblock after newer block fails 412; unblock never restores invalid notices/content; no DELETE body `TX/J/CAS/AL`. |
| U14 `GET /api/v1/me/blocked-accounts`; Community | `A`; cursor, optional exact `accountId` for own relation-state reconciliation → `BlockedAccountPage` 200 | Default lists active private blocks; exact target query may return own inactive tombstone/version while B8 permits retention, enabling safe retry after lost response; `RO`. |
| U15 `POST /api/v1/community/reports`; Moderation | `C`; target kind/ID/revision + approved reason → `ReportReceipt` 202 | Resolve target/owner/version through owner module; reporter private; repeat request dedup but new evidence possible `TX/J/AL`. `REPORT_TARGET_INVALID`. |
| U15a `POST /api/v1/community/report-references`; Moderation | `C` with active Environment context version. Visible POST or COMMENT ID, version and accepted revision → private opaque reference and expiry 201 | D11 HTTP test harness only. General runtime Blocked. Caller, context, target, origin and revision bound for 24 hours. No target body. U15 can report the observed author or content after Block/Hide. Deletion, stale revision and expiry invalidate the reference. |
| U16 `GET /api/v1/me/moderation-cases`; Moderation | `A`; cursor → `MyCasePage` 200 | Own report/appeal status only, no reporter or staff private evidence `RO`. |
| U17 `POST /api/v1/moderation-cases/{caseId}/appeals`; Moderation | `A` or `W` scoped; reason → `AppealReceipt` 202 | Rightful affected owner, deadline/grounds from B8; no automatic reinstatement `TX/J/AL`. `APPEAL_NOT_ALLOWED`. |
| U18 `POST /api/v1/moderation-cases/{caseId}/decisions`; Moderation | `S-B8`; exact target/revision/version + decision → `ModerationDecision` 201 | Authorized role, target owner/status rechecked; accepted projection/visibility + decision in one same-store `TX/J/CAS`. `REVISION_SUPERSEDED`, `TARGET_UNAVAILABLE`. |
| U19 `POST /api/v1/accounts/{accountId}/status-decisions`; Identity governance | `S-B8`; reason/authority/decision → `AccountStatusView` 201 | R4 authority/reason/time/audit; suspend revokes sessions/rights, restore creates none `TX/J/CAS`. One report cannot directly trigger suspension. |

U12a/b and U13a/b share B2 outcomes. Staff and website access routes are **provisional** until B8 authorizes roles, ownership review and audit. No feed query grants private Library, age, email or security fields. No follow/friend/group/chat, public Collection, structured learning share or Community Push endpoint is proposed.

### Profile and Notifications — M01–M04/N01–N03

| ID; method/path; owner | Guard; request → accepted response/status | Validation, transaction/idempotency and distinguishing errors |
| --- | --- | --- |
| M01 `GET /api/v1/me/profile`; Profile | `A`; none → `PrivateProfile` 200 | Own private name, accepted/pending avatar/name, verified contact and pending email-change state, private age/review status, policy state and safe account aggregate of current Environment XP/saved-word counts from Progress/Library projections `RO`; no account-wide Streak. |
| M02 `GET /api/v1/community/profiles/{accountId}`; Profile | `C`; none → `PublicProfile` 200 | Accepted name/avatar only, with Community visibility/block check; no email/age/progress `RO`. |
| M03 `POST /api/v1/me/profile/name-revisions`; Profile | `A`; name + expected version → `ProfileRevision` 202 | 1–60 Unicode points, meaningful/screened; old accepted name remains public until exact decision `TX/J/CAS`. |
| M04 `POST /api/v1/me/profile/avatar-submissions`; Profile | `A`; explicitly chosen image bound to Account/revision/intent → `AvatarSubmission` 202 | Private media, separate screening/lifecycle, no provider-photo or Camera auto-import. Server-generated media ID cannot be recovered from a lost response by content hash alone because a later same-image attempt may be deliberate; `TX/J/RC` justified. Size/type B7/B8 Open. |
| M05 `DELETE /api/v1/me/profile/avatar`; Profile | `A`; expected version → 204 | Remove accepted avatar safely; pending decision cannot republish it `TX/J/CAS`. |
| M06 `POST /api/v1/me/age-declarations`; Profile | `A`; 18+ or under-18 declaration → `CommunityEligibility` 200 | Unknown defaults ineligible, self-edit cannot elevate under-18; correction uses authorized review `TX/AL`. `AGE_REVIEW_REQUIRED`. |
| M07 `GET /api/v1/policies/current`; Profile/Identity read projection | `V`/`A`; none → `PolicyVersions` 200 | Current Terms/Privacy/Community Rules versions and safe text/links; unavailable text cannot be accepted `RO`; text publication B8. |
| M08 `POST /api/v1/me/community-rule-acceptances`; Profile | `A`; current version → `PolicyAcceptance` 201 | Explicit current Rules before Community read; version change re-gates only Community `TX/AL`. `POLICY_CHANGED`. |
| M09 `PATCH /api/v1/me/optional-consents`; Profile | `A`; purpose/value + expected version → `ConsentState` 200 | Separate optional purposes, default off, revocable where allowed; no effect on core learning `CAS/AL`; purposes B8. |
| M10 `POST /api/v1/me/age-reviews`; Profile/Moderation flow | `A` or `W` scoped; correction request → `ReviewReceipt` 202 | No self-service adult elevation; authorized evidence/role B8, Community inaccessible during unresolved review `TX/J/AL`. |
| N01 `GET /api/v1/me/notification-preferences`; Notifications | `A`; none → `NotificationPreferences` 200 | Learning/Community default off; required security cannot be disabled `RO`. |
| N02 `PATCH /api/v1/me/notification-preferences`; Notifications | `A`; optional flags + expected version → `NotificationPreferences` 200 | Opt-out cancels unsent optional work; opt-in does not backfill `TX/J/CAS`. |
| N03 `GET /api/v1/me/notifications`; Notifications | `A`; category/cursor → `NotificationPage` 200 | One account inbox across devices; visible valid only, moderation category included, 99+ presentation `RO`. |
| N04 `GET /api/v1/me/notifications/unread-count`; Notifications | `A`; none → `UnreadCount` 200 | Count only still-visible/unblocked/valid inbox rows, not per-device copies `RO`. |
| N05 `PUT /api/v1/me/notifications/{notificationId}/read`; Notifications | `A`; none → `NotificationState` 200 | Own visible row only; repeat is same read state, navigation separately reauthorizes target `TX/AL`. |
| N06 `POST /api/v1/me/notifications/read-all`; Notifications | `A`; Backend-issued visible-set watermark → `UnreadCount` 200 | Mark only currently visible own rows at or before the fixed watermark; concurrent new items and lost-response retry do not mark later arrivals `TX/AL`. |
| N07 `PUT /api/v1/me/devices/{deviceId}/push-binding`; Notifications | `A`; protected device registration, reported OS permission and expected `tokenVersion`/initial precondition → `DeviceBindingState` 200 | Bind exact Account/session; stale register after revoke/rotation fails 412; client permission report is a hint, not proof `TX/CAS/AL`; transport B8. |
| N07a `GET /api/v1/me/devices/{deviceId}/push-binding`; Notifications | `A`; own device ID → `DeviceBindingState` 200 | Own current binding state/version only, no usable Push address; reconciles lost registration/revocation and supplies current version for deliberate rebind `RO`; B8 transport. |
| N08 `DELETE /api/v1/me/devices/{deviceId}/push-binding`; Notifications | `A`; expected `tokenVersion` header → 204 | Stale revoke after newer rebind fails 412; logout/revoke/suspend also invalidates without client command; no DELETE body `TX/CAS/AL`. |

The 19:00 learning digest, 21:00–08:00 optional Push quiet hours, one digest/account/logical day, Community 19 individual + one summary/rolling 24h, block suppression and required security email are **server-owned event behavior**, not public client-triggered send endpoints. Community notices are in-app only in MVP. OS Push permission and local sound preference stay device-local; there is no Backend Dark Mode or UI-language picker contract.

B1.9 Help/FAQ, support contact, feedback and website review/deletion paths are navigation to published resources and authorized operating channels, not a new generic feedback database/API in this catalog. B8 must approve the actual contact, publication and operating route before production; M07 may return only approved policy/support links. This leaves the approved help function in MVP without inventing a pass-through Backend module.

#### C5.1 local Profile & Settings implementation overlay (2026-12-19)

M01 `GET /api/v1/me/profile` is an opaque-session private read with `ETag: "profile-{version}"`. It returns accepted name, verified contact email, private age state, pending name revision and account/Environment XP and saved-word counts composed through Progress/Library owner interfaces. It does not create a learning day or Profile row on read. Policy/current email-change state and approved avatar remain Conditional because their source operations are not ready; the full B6 M01 response is not claimed. M03 `POST /api/v1/me/profile/name-revisions` requires strong `If-Match`, normalized valid name, one pending revision/account and returns 202 with `Location` M01. Pending names stay private and never replace accepted attribution. M06 `POST /api/v1/me/age-declarations` requires the same Profile precondition and returns 200; under-18 cannot self-elevate, and adult self-declaration alone reports `communityEligible=false` while Rules/Community gates are absent. Missing precondition returns 428 and stale version 412 in this local overlay.

The Profile-owned enrollment seam creates the initial Profile inside Identity's Account registration transaction; ProfileNameRevision has a partial unique pending constraint. M02 public Profile, M04/M05 avatar, M07–M10 policy/consent/age review and all Community/Moderation routes are unexposed until B8 screening, policy publication, media retention, eligibility/block and staff authority are approved. Account security, Environment Goal/active choice, Progress zone and device sound remain with their existing owners. The approved 107-operation B6 inventory is unchanged. See [C5.1 evidence](PHASE_C5_1_PROFILE_SETTINGS_FOUNDATION.md).

#### C5.2 local Community foundation overlay (2026-12-19)

U13a `PUT /api/v1/me/blocked-accounts/{accountId}` and U13b `DELETE` use the real Account session and strong `If-Match: "block-N"` relation precondition (`N=0` when absent). U13a returns own `BlockState` 200 and ETag; U13b returns 204 and updated ETag. A stale opposite action returns 412, missing/invalid precondition 428, self-block 400 and unavailable target safe 404. U14 `GET /api/v1/me/blocked-accounts` returns a bounded 20-item active page with `nextCursor`; `?accountId=` reconciles the caller's own active/inactive relation state and version. These are Scoped Local Verified; abuse thresholds, audit, tombstone retention, deletion and notification suppression remain B8 Conditional before production.

The internal `C` policy checks the original valid session, Active Account, owned active Environment/context, adult declaration and acceptance of the current published Rules version. The runtime publication adapter has no current version, so UGC access is denied. Tests supply a fixture version; this does not publish policy text or make M08 executable. `community_post`, `community_comment` and `community_content_revision` now have pending-only local persistence and exact owner/origin constraints; they do not implement public U01–U12, U03/U07 receipts, accepted projection or Moderation decisions. No topic list, media or public Profile route is added. See [C5.2 evidence](PHASE_C5_2_COMMUNITY_FOUNDATION.md). The 107-operation B6 inventory is unchanged.

#### C5.3 local Moderation/Report foundation overlay (2026-12-19)

U15 report intake, U16 own-case status and U18 exact decision have internal, test-harness interfaces only. They do **not** add HTTP operations or change the 107-operation inventory. Report intake binds a visible Post/Comment target, subject/origin Account and Environment, accepted revision/version and reporter submission key; matching replay returns the same case while changed intent conflicts. Case status is available only to its reporter through the internal Account/session-guarded interface. One report never changes Account status. U18 test decisions require an exact case version, target/revision/version and scoped fixture reviewer proof; runtime staff authority denies all. Moderation records case and audit, then calls Community/Profile owner operations in one transaction. Late, wrong-scope, deleted or superseded decisions cannot publish. U17 appeal, U19 Identity status decision, Avatar media decision and all staff/report/public UGC routes remain Blocked under B8. Runtime Community Rules are still unpublished. See [C5.3 evidence](PHASE_C5_3_MODERATION_REPORT_FOUNDATION.md).

#### C5.4 local Feed & Interactions overlay (2026-12-19)

U01/U02/U06/U10/U11/U12a/b now have internal Community interfaces and PostgreSQL persistence only. U01 returns accepted, live-origin, same-language Posts in newest or rolling-seven-day Popular order; optional `topicId` is rejected pending D08, and `hasImage=true` is empty until approved media exists. Signed cursors bind Account, Environment/context, sort and filters. U02 exposes accepted text, Profile-owned public attribution, valid counts, and caller Like/Bookmark state with relation versions; an author alone may inspect their own pending/rejected revision. U06 pages accepted visible Comments and separately returns the caller's own pending/rejected revisions. Block checks apply both viewer-to-author and Post-author-to-interactor, so blocked Likes/Comments do not contribute to Popularity. The `(post,Account,kind)` relation is unique, versioned and same-state idempotent, including concurrent calls; stale opposite actions conflict. No XP or notification is produced.

No U01/U02/U06/U10–U12 HTTP route is registered. Runtime Community Rules remain unpublished; B8 screening, abuse, media and relation retention gates remain open. Popularity changes and moderation/block removal require pagination refresh. The existing B6 HTTP method/response definitions are still the proposed production contract, not an implemented endpoint claim. See [C5.4 evidence](PHASE_C5_4_COMMUNITY_FEED_INTERACTIONS.md). The 107-operation inventory is unchanged.

#### C6.1 local Notification Foundation overlay (2026-12-19)

N01/N02 are real opaque-session HTTP operations. `GET /api/v1/me/notification-preferences` returns Account-scoped `learningEnabled=false`, `communityEnabled=false`, `version=0` when no row exists, with `ETag: "notification-preferences-0"`. `PATCH` accepts only one or both optional booleans and strong `If-Match`; it creates version 1 on the first changed write and increments on later changes. Missing precondition is 428, stale version 412, invalid/unknown/mandatory-security fields 400. Security and Moderation notices cannot be disabled by these flags. No device OS permission is inferred.

N03–N06 have internal-only, security-account in-app foundations: unique recipient/source event identity, Account-only safe projection, signed newest-sequence pagination, unread count, idempotent own-row Mark Read and an owner-bound fixed-set Read All watermark. A producer must call the security intent method inside its accepted business transaction; no production producer or delivery is wired. Other source kinds, including Community, are hidden and cannot raise unread count until exact source/eligibility checks exist. N03–N06 HTTP routes, N07/N07a/N08 and any channel delivery remain Blocked. See [C6.1 evidence](PHASE_C6_1_NOTIFICATION_FOUNDATION.md). The 107-operation B6 inventory is unchanged.

#### C6.2 local Learning digest and durable-job overlay (2026-12-19)

The server-owned B1.10 19:00 Learning digest now has an internal PostgreSQL scheduler and worker over the C0 `durable_job` table. One `LEARNING_DIGEST:{accountId}:{learningDayId}` job records the exact Account, active Environment/context, logical day, due time and day expiry. At processing, the worker rechecks the live Account/session, preference, Environment/context/day and independent Goal/Review/Streak reasons. Atomic claim, a two-minute lease, three-attempt bound and a recipient/day Inbox uniqueness constraint protect concurrent and repeated processing. Quiet hours suppress or defer the unconsumed optional Push intent inside the same logical day. No external delivery occurs. N03–N06 HTTP and N07/N07a/N08 remain Blocked; the 107-operation inventory is unchanged. See [C6.2 evidence](PHASE_C6_2_NOTIFICATION_SCHEDULING_DURABLE_JOBS.md).

#### C6.3 local delivery/device overlay (2026-12-19)

The internal Notifications interface now has B5 `device_push_binding` persistence with encrypted Push address, keyed digest, exact Account/session/device identity, `tokenVersion` CAS and invalidation. `notification_delivery` records per-device fixture Push attempts from the C6.2 durable intent; each attempt rechecks Account/session, optional preference, exact Environment/context/day, independent Learning reasons, quiet hours and the current binding version. Community is in-app only and never enters this Push path. Known transient failures have a bounded local retry; unknown outcome is terminal pending reconciliation, with no exactly-once external claim. The runtime binding service is disabled without an approved key and the fixture delivery worker has no runtime timer or controller. N07/N07a/N08 remain HTTP Blocked by B8 device proof/key/transport gates; N03–N06 and real Email/Push delivery remain Blocked. Identity's local Mailpit `VerificationMail` port remains direct for initial OTP; durable OTP migration is Blocked by encrypted payload, expiry, retry and cleanup requirements. The B6 operation inventory is unchanged. See [C6.3 evidence](PHASE_C6_3_NOTIFICATION_DELIVERY_DEVICE_MANAGEMENT.md).

## B6-04 — Request/response schema matrix (Open)

All write DTOs reject unknown fields. `R` = required, `O` = optional omitted means unchanged, `N` = explicit null allowed, `S` = server-generated/read-only. UUIDs are opaque strings; code-point limits use Unicode code points, not UTF-16 units or bytes. Password/OTP/proof values are accepted only in their dedicated sensitive flows and never echoed. Field-level limits not already approved at B1 are proposed and remain Open; media byte/pixel limits belong B7/D06.

| Schema / endpoint family | Request fields and validation | Response fields; public/private and source |
| --- | --- | --- |
| `EmailRegistrationStart`, `RegistrationCompletion`, `RegistrationAttempt` I01–I09 | `email`, `displayName`, `password` and current policy version/action as required by method; password ≥15 Unicode code points and support ≥64, no composition rule, common/compromised rejection. `attemptId` and purpose-bound proof protect continuation. Social provider evidence format is B3-Open. | Opaque `attemptId`, status, fixed `expiresAt`, allowed next action. No password, OTP, proof digest, existing-account marker or learning session before completion. Completed `AccountEntry` carries internal `accountId` and entry state, subject to B3 session exchange. |
| `VerificationChallenge`, `OtpCheck`, `VerificationProof` I03/04/06/07/19 | OTP exactly six digits as a **string**; `flowId`/purpose and challenge context are server-bound. Proof is single-use, purpose/identity-bound and 900s; 600s OTP with approved counters. | Safe `challengeId`, expiry and resend-eligibility metadata only where non-enumerating; raw OTP appears only in protected email, not inbox/Push. A proof secret is returned only to its rightful flow and never logged. |
| `SessionContext`, `ReauthGrant`, `MethodSummary` I10–I17 | Remember Me explicit choice; reauth `operationScope` and fresh linked method proof. Opaque session carrier is Backend-owned; transport/cookie/device storage B3/B8 Open. | Internal `accountId`, status, `sessionId`, absolute/idle deadlines, active `environmentId`/`contextVersion`; method kind and verified usability only. No provider UID, token digest or credential material. |
| `EnvironmentSummary`, `ActiveEnvironment`, `GoalState` E01–E05 | `languageCode` in enabled EN/ZH/JA/KO, deliberate `goal` in 5/10/20, explicit learning-zone confirmation at first setup. `replacementEnvironmentId` required for active deletion when another remains. | Exact `environmentId`, language, active flag, context/version; current/pending Goal and effective next logical day; inactive summaries only. No cross-environment item details. |
| `CameraRequest`, `DetectionResult`, `SelectedObject` C01–C05 | Deliberate Cloud-purpose choice; one in-app still image, original context header, expected version. Candidate selection names exact `candidateId`. Media transport/content-type and max dimensions remain B7/D06 Open. | `requestId`, state, `useExpiresAt`, `cleanupDueAt` when meaningful, oriented dimensions, selectable candidates `{candidateId,label,box{x1,y1,x2,y2},uncertainty}`; no raw provider response, private storage key or guaranteed correctness claim. No-result reason is distinct from processing failure. |
| `VocabularyDraft`, `VocabularyItem`, `AudioAvailability`, `PronunciationRequest` V01–V10 | Required target term/phrase, Vietnamese meaning, target-language example and Vietnamese translation; reading conditional for EN IPA, ZH Simplified/Pinyin tones, JA Kana when needed, KO reading aid when needed; `partOfSpeech` only if grounded. Editing may not alter source object/language/environment. V05 requires exact draft/content version, source request/candidate, reviewed duplicate candidate ID+version and a deliberate choice. V09/V10 accept exactly one draft or saved item reference plus matching content version. | Draft ID/source label/content version/audio availability; saved item ID, exact Environment, live content, `materialVersion`, current learning state from Progress projection. Audio returns availability/generation status, content version and permitted playback reference only when ready; temporary TTS failure leaves valid text saveable. No photo/raw AI response or private object key. |
| `VocabularyPage`, `Collection`, `MembershipResult` L01–L07 | `query`, approved status filter, sort/cursor; Collection `name` 1–60 after trim and DB-09 equivalence; membership pairs all live and same Environment, no partial multi-add. | `items,nextCursor,hasMore`; Collection ID/name/version/count; membership result contains accepted pair IDs and version, not duplicated vocabulary/progress. |
| `StudySession`, `RevealedFlashcard`, `AssessmentResult`, `StudySummary` S01–S07 | `mode`, `sourceKind` and optional collection; reveal required before Flashcard rating; Quiz submits one option ID/order. Assessment/finish includes expected version. No client-supplied XP/Goal/day/answer correctness. | Discriminated `FlashcardFront`, `FlashcardBack` and `QuizQuestion` projections: pre-answer Quiz omits `isCorrect`, answer text, distractor source IDs and clues that expose the answer. S02a returns back only for the exact Flashcard after Backend records reveal. S03 Quiz feedback returns correctness/correct answer only after acceptance; Quiz cannot be rerated. Flashcard replacement retains assessment ID/original day/order, changes effective result, adds no Goal/XP and updates Progress in the same transaction. Summary distinguishes completed/paused/abandoned/invalid; redacted history has no deleted private text. |
| `ProgressOverview`, `ProgressStatistics`, `LearningCalendar` P01–P05 | Range uses logical-day IDs/ordinals, not device clock; timezone change uses valid IANA name + expected version. Goal update is E04. | Current/pending Goal, distinct practiced count, XP cap, per-environment Streak, due counts and four states; account Profile aggregation can sum current environments but has no account Streak. Monday starts a reported week. |
| `PostSubmission`, `ContentRevision`, `PostDetail`, `CommentSubmission` U01–U09 | Post title 1–100/body 1–2000 Unicode points after trim; one optional explicitly confirmed image; comments one level; no topic field until D08 list approved. Expected version on edit/delete. | Current **accepted** title/body/media/author public name/avatar, pending own revision status, counts of valid interactions. Private moderation evidence, age, email, learning data and reporter remain absent. |
| `ReportReceipt`, `ModerationDecision`, `PublicProfile` U15–U19/M02 | Report reason/target kind/ID/current revision; staff decision exact case/target/revision/version. Staff proof and audit payload B8 Open. | Reporter sees own case status; public readers see only approved content/name/avatar. Decision response identifies accepted action and version to authorized staff only. Polymorphic target pair is not ownership proof. |
| `PrivateProfile`, `NotificationPage`, `DeviceBindingState` M01–M10/N01–N08 | Profile name/age/consents per approved scopes; notification preferences optional booleans; binding reports OS permission and protected push address, with transport/key treatment B8. | Private Profile includes own status and accepted/pending fields; inbox has safe type/text/target hint/`readAt`, excludes invalid records; unread count is numeric and Flutter renders 99+. Push response never echoes usable token. |

**Illustrative accepted response (E02, not a Preview fixture):**

```json
{"environmentId":"11111111-1111-4111-8111-111111111111","languageCode":"JA","active":false,"contextVersion":8,"goal":{"current":5,"pending":null,"effectiveFromLearningDayId":null},"version":1}
```

**Illustrative Study assessment response (S03):**

```json
{"assessmentId":"22222222-2222-4222-8222-222222222222","questionId":"33333333-3333-4333-8333-333333333333","learningDayId":"44444444-4444-4444-8444-444444444444","originalOrder":12,"effectiveResult":"NOT_REMEMBERED","version":2,"progress":{"distinctItemsToday":1,"xpToday":5,"goalCompleted":false}}
```

The second response depicts a **replacement**: version changes, while assessment/day/order and prior Goal/XP identity do not. It is explanatory contract data, not an approved production fixture or a claim that a real API exists.

## B6-05 — Validation, error and recovery contract (Open)

Propose [RFC 9457](https://www.rfc-editor.org/rfc/rfc9457.html) `application/problem+json` with `type`, `title`, `status`, safe `detail`, `instance`, `code`, `correlationId`, `recovery` and optional `fieldErrors`. `type` is a stable documentation URI; `code` is the Flutter decision key. `correlationId` is a server-generated opaque trace value, never an Account ID. A safe `Retry-After` accompanies actual throttling. Error messages for visitor flows cannot reveal whether an email/account/provider method exists.

| Stable code(s) | HTTP | Recovery class; acceptance boundary |
| --- | --- | --- |
| `MALFORMED_REQUEST`, `FIELD_INVALID`, `UNSUPPORTED_VALUE`, `IMAGE_INVALID` | 400/422 | `USER_FIX`: correct syntax/content; invalid image never creates AI work. |
| `UNAUTHENTICATED`, `SESSION_EXPIRED`, `SESSION_REVOKED` | 401 | `REAUTH`: clear private cache and obtain a new valid LINGOLENS session; provider token alone cannot restore old rights. |
| `FORBIDDEN`, `COMMUNITY_INELIGIBLE`, `REAUTH_REQUIRED`, `ACCOUNT_RESTRICTED`, `ACCOUNT_DELETING` | 403 | `USER_ACTION` or `STOP`: only approved proof/review/deletion route; no learning write. Public lookup may receive 404 instead of revealing target. |
| `NOT_FOUND`, `TARGET_UNAVAILABLE`, `DRAFT_INVALIDATED`, `QUESTION_INVALIDATED` | 404/409 | `STOP` or `RECONCILE`: exact deleted/hidden/stale target is not redirected or revived. |
| `CONTEXT_INVALIDATED`, `CONTEXT_CONFLICT`, `SOURCE_CHANGED`, `REVISION_SUPERSEDED`, `POLICY_CHANGED`, `DUPLICATE_REVIEW_REQUIRED` | 409 | `RECONCILE` then explicit user choice; no silent switch or semantic merge. A response may include safe current version/summary to an authorized owner. |
| `VERSION_CONFLICT` | 412 | `RECONCILE`: `If-Match` failed; read actual state before editing again. A missing required precondition is 400 with `PRECONDITION_REQUIRED`. |
| `REVEAL_REQUIRED`, `DUPLICATE_CANDIDATE_STALE`, `REQUEST_INVALIDATED` | 409/412 | `USER_ACTION` or `RECONCILE`: reveal exact Flashcard first, re-review the changed duplicate candidate/version, or stop a request whose source/lifecycle is gone. Never award credit or save under stale proof. |
| `STATUS_PROOF_REQUIRED`, `IDEMPOTENCY_REQUIRED` | 403/400 | `STOP` or `USER_FIX`: status read needs the exact scoped claim; receipt-backed creation needs its key. Neither code discloses Account existence to a visitor. |
| `IDEMPOTENCY_KEY_REUSE` | 409 | `STOP`: the same key was used for a different scoped request fingerprint; never reinterpret it as a new authorized command. |
| `RATE_LIMITED`, `OTP_ATTEMPTS_EXHAUSTED`, `COLLECTION_LIMIT` | 429/409 | `WAIT` or `USER_ACTION`; approved per-purpose OTP rules apply, technical global limits B8. Do not expose account existence. |
| `OTP_INVALID_OR_EXPIRED`, `PROOF_INVALID`, `ATTEMPT_EXPIRED`, `PASSWORD_POLICY`, `IDENTITY_CONFLICT`, `LAST_METHOD` | 400/409/422 | `USER_ACTION` or `STOP`; no partial credential/account mutation. Detailed public response is reduced where enumeration is possible. |
| `AI_UNAVAILABLE`, `MEDIA_PROCESSING_FAILED`, `DELIVERY_UNAVAILABLE` | 502/503 | `RETRY_SAFE` only after checking current request/intent and deadline; no raw provider error or secret. |
| `OUTCOME_UNKNOWN`, `UPSTREAM_TIMEOUT` | 504 or client-side transport ambiguity | `RECONCILE` using status/resource/request key before any paid/repeated command. A transport timeout is never evidence of failure or success. |
| `INTERNAL_ERROR` | 500 | `RETRY_LATER` if still authorized; correlation ID supports investigation without sensitive payload in logs. |

**Problem example:**

```json
{"type":"https://docs.lingolens.example/problems/context-invalidated","title":"Ngữ cảnh học đã thay đổi","status":409,"code":"CONTEXT_INVALIDATED","correlationId":"c7e2f1a5","recovery":"RECONCILE"}
```

The example URI is a **draft placeholder**, not a registered public domain. The final documentation host and localized detail strings are B6/Open. A suspended or deleted account cannot be enumerated through a visitor login/recovery error; the authenticated owner or authorized website proof receives only the status needed for the approved next action.

## B6-06 — Query, search and pagination contracts (Open)

| Read pattern | Proposed parameters/order/limit | Cursor and authorization rule; alternative trade-off |
| --- | --- | --- |
| Library vocabulary, selected Collection and due | `query` (term, Vietnamese meaning, saved reading), approved `status`, `reviewDue=true`, `sort=newest|oldest` or due ordering when due filter is active, optional exact `collectionId`, `limit` default 20/max 50. `reviewDue` checks B1.7 `nextDueOrdinal <= current logical day`, separately from displayed `Cần ôn`; study source selection still follows B1.6 priority. | Keyset cursor binds exact Account/Environment, filter, sort, last sort value+ID and snapshot/version hint; tampered/mismatched cursor rejects. Collection filter lists its saved item references only. DB-09 normalization and D07 four-script performance are later proof. |
| Collections/membership | `limit` default 20/max 50, name or created-order stable tie by ID; membership items use Library vocabulary query. | Opaque cursor binds Environment/filter; no cross-environment or public Collection list. |
| Study source/due/history | Source `ALL` or exact Collection; ≤20 assessed items/session, never-reviewed then least-recently-reviewed with stable ID tie. Due list `limit` 20/max 50; history by logical day/order. | Session creation freezes selected source/question order; cursor cannot mutate session. Due state is not an adaptive Spaced Repetition algorithm or a restriction on early study. |
| Progress statistics | `period=day|week|overall`, optional bounded logical-day interval; week starts Monday. | Day ID/ordinal survives timezone-label jumps; no offset over device-local dates or account-wide Streak. Large history pagination remains D07 query proof. |
| Community feed/comments/bookmarks | `sort=newest|popular`, `hasImage`, `bookmarkedByMe`, optional approved `topicId`, `limit` default 20/max 50; newest `(createdAt,id)`, Popular valid rolling-seven-day score then stable tie. Comments `(createdAt,id)`. | Opaque cursor binds active language, sort/filter and visibility scope; private bookmark view never exposes another Account's saved list. `hasImage` means accepted visible image. Recheck block/moderation on every page; Popular score changes require documented refresh. D08 topic filter is unavailable until owner approves the list. |
| Notifications/block list/cases | `category` approved learning/Community/account-security/moderation, `limit` default 20/max 50; newest `(createdAt,id)`. | Cursor binds Account/category, excludes invalid/blocked records and returns one inbox item across devices. Unread count comes from current visible rows, not a paginated subtotal. |

Limits above are **B6 proposals** to bound payload and query cost; B1 does not supply them. The alternative is endpoint-specific larger limits, which may improve bulk browsing but raise mobile latency and abuse cost. Acceptance requires stable no-duplicate paging under inserts/deletions, correct owner scope, clear cursor expiry behavior, and representative EN/ZH/JA/KO query tests before integration. Client-supplied sort/filter values never bypass current rights.

## B6-07 — Idempotency, version and concurrency matrix (Open)

**Recommended B6-07 decision:** retain `operation_receipt` as the forty-ninth B5 candidate for a **small named set** of cross-aggregate or externally consequential creates where a lost response would otherwise be hard to reconcile. Use aggregate-local identity/version for the rest. The receipt is a Backend technical record, not another business source of truth. Alternative: omit it and require every operation below to prove stable aggregate-local lookup and same-outcome replay; this saves a table/retention work but spreads duplicate/replay logic across owners and is risky for deletion and paid Camera work. The owner must approve or adjust this B6 decision before the final catalog is frozen.

| Operation group | Identity/uniqueness proposal | Accepted replay, conflict and validity rule |
| --- | --- | --- |
| E02 Environment create; E05 delete | `RC`: client `Idempotency-Key` scoped to internal Account + operation + exact target/context; semantic request fingerprint includes language/Goal or deletion/replacement. | Same key+same intent returns accepted Environment/deletion state after current authorization; same key+different intent 409. No old session/context gains new write rights. |
| C01 paid Camera request | `RC`: Account + session + exact Environment/context + captured-still/request fingerprint; one request/paid attempt identity. | Lost upload/detection response retrieves existing request status; never silently sends another paid inference or extends 60m use. Stale context exposes no image. |
| V05 explicit draft save | `RC`: Account + exact draft + operation + duplicate choice/Collection intent digest. | Same intent returns same saved item/memberships if still authorized to read it; another intent under key conflicts. No duplicate item after simultaneous taps. |
| U03 Community post create | `RC`: Account + Environment/context + submitted content/media intent digest. | Same submission returns same pending/accepted post; no duplicate post or accidental text-only publish if media fails. |
| I21/I22a confirmed deletion | `RC`: Account/verified website claim + one deletion lifecycle + final confirmation fingerprint. | Repeat joins existing request. Once account is inaccessible, receipt cannot confer login; only properly scoped ownership proof may obtain safe status. |
| I01/I05/I08/I09 registration and I19 recovery | `AL`: email claim/attempt/flow/proof identity, B3-gated credential state. | Same valid flow is consumed once; visitor response remains generic and never replays a password/session secret. B3 must prove provider mutation cannot bypass. |
| C03/C05, V03/V04/V07/V08, E03/E04, L03–L07 | `AL/CAS`: exact resource ID, server version and current session/context, plus unique local membership/name where relevant. | Repeat of accepted state has one effect; stale version/context receives 409/412 and reconciliation. A deleted object cannot be recreated by an old key. |
| S01/U07/M04 creation | `RC`: exact Account, origin session/context and semantic Study source, comment parent/body or avatar media submission intent. | A server-generated ID is unknown after a lost response and identical independent submissions can be deliberate. Same key returns one result; a new deliberate action uses a new key. No cross-session/context replay privilege. |
| S02a/S03/S05/S06 | `AL/CAS`: session/question ID and one assessment ID per question; `version` changes on Flashcard rerating, original day/order do not. | Same answer/rating retry yields one effective result; changed Flashcard rating is a versioned replacement only while session valid. Quiz locks after answer. Two independent sessions may produce two outcomes, not duplicate Goal/XP. |
| U04–U19 except U07; M03/M05–M10; N02/N05–N08 | `AL/CAS`: exact target ID/revision/version or unique account relation/event identity. | Like/bookmark/block/device toggles require current relation generation; old opposite action is 412, not a reversal. N06 uses a fixed visible-set watermark. Old moderation decision, deleted target or revoked session cannot be revived. No second inbox item per source event. |
| Server-created digest, Community aggregation and required notices | Unique source event/logical day and recipient, not a client idempotency key. | One digest/account/logical day, rolling 19+1 Community cap, one inbox across devices; delivery attempts and read state remain distinct. |

**Approved mutation convention at design level:** `Idempotency-Key` is an opaque client-generated header required on `RC` operations only; `X-Environment-Context-Version` is required on `AE` mutations; `If-Match` carries the server-issued strong version tag on versioned edits and deletes. `If-None-Match: *` or an explicit initial generation is required when a versioned relation has no prior row. Final confirmation and fresh reauthentication grant use a protected POST body/header, never URL/query. DELETE operations carry no body; sensitive deletion confirmations use POST command resources. Backend fingerprints a canonical validated request plus operation and authorization scope, stores only a digest, and commits receipt with the accepted business mutation. In-flight duplicates reconcile to one outcome; same key/different fingerprint is `IDEMPOTENCY_KEY_REUSE` 409. Replay always rechecks current rights and may return inaccessible/deleted state instead of old private content. B8 approves minimal receipt/tombstone retention and erasure; Phase C proves concurrent acceptance. No password, OTP, provider token or raw media is kept in the receipt/fingerprint/log. External sends still require reconciliation, never an exactly-once claim.

## B6-08 — Camera, media and asynchronous state contract (Open)

```mermaid
stateDiagram-v2
  [*] --> CapturedLocally
  CapturedLocally --> Submitted: explicit Cloud choice + valid still
  Submitted --> Processing: Backend accepts request
  Processing --> Selectable: localized candidates
  Processing --> NoResult: no valid selectable instance
  Processing --> Failed: provider/network/invalid result
  Selectable --> Selected: one exact candidate
  Submitted --> Invalid: cancel/retake/context loss/60m expiry
  Processing --> Invalid: cancel/retake/context loss/60m expiry
  Selectable --> Invalid: cancel/retake/context loss/60m expiry
  Failed --> Processing: safe retry after reconciliation
  Selected --> Draft: deliberate generation
  Draft --> Saved: review + explicit save
  Draft --> Invalid: cancel/context loss
```

Camera permission and capture remain device-side; `C01` receives only an explicitly authorized still. The proposed request state includes `requestId`, generation/version, original Account/session/exact Environment/context, Backend receipt time, image-use expiry, status, oriented dimensions and private media reference held server-side. Selectable candidates have distinct IDs and valid boxes in the returned orientation; nonlocalized/unknown proposals do not become selectable. `C02` polling does not make a stale result current. The Backend may return `202` plus status resource for detection/generation, or `200/201` if completed within the request; B7 measures latency/provider behavior before choosing an execution timeout. Client polling interval/backoff is a B6 proposed bounded value, never a replacement for job deadline or access checks.

**Image lifetime:** image-dependent use stops exactly 60 minutes after first Backend receipt. Active originals/derivatives/crops are removed within one hour after terminal/no-longer-needed and in all cases by two hours after receipt. Retake/cancel/switch/logout/revocation/deletion invalidates the old request and queued work immediately; cleanup may continue durably. A text-complete B1.4 draft may continue after image cleanup only while its original authorization context remains valid and without resurrecting an image/candidate. Audio availability is optional and content-version-bound. No Camera image is sent to Community automatically. B7 decides transport/image/audio constraints and provider/model; B8 decides processor/backup retention and protected media access.

**Failure/recovery matrix:** offline before submit → no Backend request; upload failure before acceptance → no success claim; timeout/lost response → `GET C02`/receipt reconciliation before paid retry; provider failure → safe retry while image-use right persists; no valid object → honest no-result/retake; superseded generation → old result never displayed; save timeout → reconcile V05 receipt before another save. No path grants vocabulary credit until a separate Study result is accepted.

## B6-09 — Lifecycle and invalidation contract (Open translation of B1/B2/B5)

| Change/event | Required API behavior and Flutter refresh | Acceptance or error distinction |
| --- | --- | --- |
| Active Environment switch on this/other device | E03 accepts exact new Environment/context once; Flutter refreshes Home/Library/Community/Study sources and protects unsaved local work before discarding it. | Old `AE` request receives `CONTEXT_INVALIDATED`; returning to same language does not revalidate it. Already accepted old-environment data stays there. |
| Environment delete/recreate | E05 marks exact identity inaccessible with replacement choice or Choose Language; invalidate Camera/drafts/Study/origin UGC/notifications. | New same-language ID has no inherited words, Goal, XP or pending work. Late request cannot recreate old rows. |
| Vocabulary material edit/delete | V07 updates one saved item and current Progress state; V08 removes item/memberships/current eligibility. Study rechecks source/version before an unanswered question. | Historical accepted Goal/XP/Streak remain; invalid question is skipped, not answered falsely. No old audio/version revival. |
| Collection membership/delete | L06 affects one reference; L07 affects Collection and references only. | Deleting source Collection invalidates pending Study writes; saved items and accepted prior results remain. |
| Study pause/abandon/finish/context loss | S02/S04/S05/S06 expose distinct states. Only accepted assessments remain; no offline result queue. | Session completes only with ≥1 accepted item and all remaining valid work handled; no false completion if all items invalid. |
| UGC pending edit/moderation/block | Post/comment/name accepted projection remains until current revision decision; block removes reciprocal visibility and invalidates notices. | Superseded decision or deleted target cannot publish; unblock never backfills lost notices. |
| Logout/revoke/suspend/restore | I12/I13/U19 invalidate session-scoped work and Push; restore returns Active without old session/proof. | Provider token/old request does not bypass Backend status; Flutter clears private cache and re-enters through approved flow. |
| Account deletion | I21/I22a accept one request, revoke rights, launch owner-scoped cleanup; website status/notice remains usable with proper proof. | Active-system deletion ≤7 days; backup/provider claims await B3/B8 evidence. No automatic cancellation through login or recovery. |

All 4xx transitions preserve prior business state unless a separate approved abuse counter or previously accepted write exists. A response arriving after an accepted transition carries its original identity but cannot overwrite the newer Flutter context. Authorization is rechecked on notification navigation and private media retrieval; an ID in a Push/inbox payload is never access authority.

## B6-10 — Eight cross-feature request sequences (Open)

Each diagram shows an accepted path plus a negative/reconciliation branch. `API` is the NestJS HTTP edge; the named module/coordinator remains B4's owner. For legibility, an arrow from Flutter to a named module means an HTTPS request **through the API edge**, then internal routing to that module; Flutter never calls a module or provider directly. These are business-order diagrams, not a promise of a particular number of SQL statements or provider calls.

**F1 — Authentication → Environment → Home (A01–A04/E01/P01).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant API as API edge
  participant IA as Identity
  participant EP as Environment+Progress
  FE->>API: Register/verify/complete or sign in (I01-I10)
  API->>IA: Verify method, policy, status, session (B3-gated exchange)
  alt Pending/Suspended/deleting
    IA-->>FE: Restricted state; no learning access
  else Active session
    FE->>API: GET environments (E01)
    alt No Environment
      FE->>API: Confirm zone, language, Goal; create (E02)
      API->>EP: Accept Environment+initial Goal+active context atomically
    end
    FE->>API: GET progress overview for exact active Environment (P01)
    API-->>FE: Home projection and authoritative context
  end
```

**F2 — Camera → Detection → Object → Vocabulary draft → Save (C01–C05/V01–V05).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant API as API edge
  participant CA as Camera
  participant VO as Vocabulary
  FE->>API: Explicit Cloud choice + still + context (C01)
  API->>CA: Accept private request and detection intent
  CA-->>FE: requestId/status, then valid candidate IDs+boxes (C02)
  alt No valid candidate or expired/context lost
    CA-->>FE: No-result/retry/retake or invalidated state
  else One candidate selected
    FE->>CA: Select exact instance (C05)
    FE->>VO: Generate/review/edit one draft (V01-V04)
    FE->>API: Explicit save + duplicate decision + key (V05)
    API->>VO: Recheck original rights and accept one item
    VO-->>FE: Saved item ID or duplicate-review conflict
  end
```

**F3 — Vocabulary → Library → Collection → Study (V05/L01–L07/S01).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant VO as Vocabulary
  participant LI as Library
  participant ST as Study
  VO-->>FE: One saved item in exact Environment
  FE->>LI: Browse/search and bulk membership (L01/L05)
  LI-->>FE: Same item identity in one or many Collections
  FE->>ST: Start ALL or selected Collection (S01)
  alt Empty/invalid source
    ST-->>FE: SOURCE_EMPTY / QUESTION_UNAVAILABLE
  else Valid source
    ST-->>FE: Frozen session/cards/questions, no distractor credit
  end
```

**F4 — Study → Progress → Home/Profile (S02a/S03/S05/P01/P02).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant ST as Study
  participant PR as Progress
  FE->>ST: Reveal Flashcard then rate, or answer Quiz (S02a/S03)
  ST->>PR: Same transaction: one assessment identity + effects
  PR-->>FE: Original day, Goal/XP, effective state/due
  alt Rerate while same session valid
    FE->>ST: Replace assessment using expected version
    ST->>PR: Replay effective evidence in original order/day; no new credit
  else Source/session invalid
    ST-->>FE: QUESTION_INVALIDATED / STUDY_INVALIDATED
  end
  FE->>PR: Read Home and per-Environment/Profile statistics
```

**F5 — Progress → Notifications (P01/N01–N05).**

```mermaid
sequenceDiagram
  participant PR as Progress
  participant NO as Notifications
  participant FE as Flutter
  PR-->>NO: Accepted day/Goal/due facts
  NO->>PR: Recheck active Environment and reasons at 19:00 logical day
  alt At least one valid reason, opt-in and eligible time/device
    NO-->>FE: One account inbox digest; optional Push to eligible devices
  else No valid reason/quiet-hour expired/old day
    NO-->>NO: Cancel pending optional delivery, no catch-up duplicate
  end
  FE->>NO: Read inbox/unread; mark own visible row read
```

**F6 — Community → Profile → Moderation → Notifications (U01–U19/M01–M10/N03).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant CO as Community
  participant PF as Profile
  participant MO as Moderation
  participant NO as Notifications
  FE->>PF: Declare 18+ and accept current Rules (M06/M08)
  FE->>CO: Submit post/comment or pending edit (U03/U04/U07)
  CO->>MO: Exact target/owner/revision for review
  alt Current revision accepted
    MO->>CO: Same acceptance: publish approved projection
    MO->>NO: Required result or eligible optional interaction notice
  else Rejected/superseded/deleted/blocked
    MO-->>FE: Safe status; old accepted projection or no target
    NO-->>NO: Suppress invalid pending/old notices
  end
```

**F7 — Account/session/Environment across devices (I11–I14/E03/C03/S03/N07).**

```mermaid
sequenceDiagram
  participant A as Device A
  participant API as API edge
  participant B as Device B
  A->>API: Start Camera/Study with session S and context v
  B->>API: Switch Environment to context v+1 (E03)
  API-->>B: New authoritative active ID/version
  A->>API: Late save/answer with original S, v
  API-->>A: CONTEXT_INVALIDATED; no redirected write
  A->>API: Reconcile session/active Environment (I11/E01)
  B->>API: Logout all or suspend (I13/U19)
  API-->>A: SESSION_REVOKED; clear private cache/Push binding
```

**F8 — Distinct deletion scopes (V08/L06/L07/E05/I21).**

```mermaid
sequenceDiagram
  participant FE as Flutter
  participant API as API edge
  participant OWN as Owning modules
  FE->>API: Remove membership (L06)
  API->>OWN: Remove one reference; item/progress remain
  FE->>API: Delete Collection or word (L07/V08)
  API->>OWN: Invalidate only approved scope; history redaction per B8
  FE->>API: Delete exact Environment (E05)
  API->>OWN: Atomic access/active change + durable scoped cleanup
  alt Confirm Account Deletion (I21/I22a)
    FE->>API: Ownership proof and final confirmation
    API->>OWN: Revoke all rights, then owner-scoped active-data cleanup ≤7d
  end
  OWN-->>FE: Actual status; no late request resurrects deleted identity
```

Each sequence needs a negative contract test for stale session/context, lost response, concurrent acceptance and removed target. Flutter uses returned authoritative IDs, versions and states to refresh Riverpod feature state; UI Preview routes and fixtures remain isolated from production clients.

## B6-11 — OpenAPI draft and contract verification (Open)

**Recommendation:** maintain one reviewable OpenAPI 3.1.2 source for `/api/v1`, split by B4 module for editing and assembled as one published contract. The version is a proposal: [OpenAPI's official specification index](https://spec.openapis.org/oas/latest.html) now lists 3.2.1, but no selected validator, generator or Flutter client has been compatibility-tested for it. Reconsider 3.2.1 after tool verification. An implementation-first generated document reduces hand editing but can silently inherit controller defaults; independent handwritten copies per module drift across shared schemas. The source must not imply provider-specific proof operations are final while B3 is Open.

**Illustrative OpenAPI draft fragment (design only):**

```yaml
openapi: 3.1.2
info: {title: LINGOLENS API, version: 0.1.0-draft}
paths:
  /api/v1/me/environments:
    post:
      operationId: createLearningEnvironment
      tags: [LearningEnvironment]
      summary: Create an owned Learning Environment; first creation activates it
      parameters:
        - in: header
          name: Idempotency-Key
          required: true
          schema: {type: string}
      requestBody:
        required: true
        content:
          application/json:
            schema: {$ref: '#/components/schemas/CreateEnvironmentRequest'}
      responses:
        '201':
          description: Accepted Environment and authoritative active state
          content:
            application/json:
              schema: {$ref: '#/components/schemas/EnvironmentSummary'}
        '409': {$ref: '#/components/responses/ConflictProblem'}
components:
  schemas:
    CreateEnvironmentRequest:
      type: object
      additionalProperties: false
      required: [languageCode, goal]
      properties:
        languageCode: {type: string, enum: [EN, ZH, JA, KO]}
        goal: {type: integer, enum: [5, 10, 20]}
    EnvironmentSummary: {type: object, description: Exact owned ID, active state, Goal and versions; detailed shape remains Open}
    Problem: {type: object, description: RFC 9457 fields plus stable code and recovery class}
  responses:
    ConflictProblem:
      description: Existing Environment, stale context or reused key; stable code distinguishes recovery
      content:
        application/problem+json:
          schema: {$ref: '#/components/schemas/Problem'}
```

The fragment shows format and one endpoint, not a complete valid implementation contract: it omits the final session security scheme, all other responses and the detailed referenced schema. Those are required in the eventual assembled specification and remain B3/B6 conditional.

| Draft component | Required contents and acceptance check |
| --- | --- |
| `info`, `servers`, `tags`, `securitySchemes` | Development/staging placeholders only; no real key, token or credential. Opaque Backend session scheme is conceptual; exact carrier, CSRF and proof exchange are B3/B8-gated. Eleven module tags match B4 ownership. |
| `paths` | Every B6-03 **HTTP method and path** is a separate operation with unique `operationId`, guard, typed request/response, success and common error responses, pagination, version/idempotency headers and B2/B1 references through documentation extensions. I20a/b, U12a/b and U13a/b are distinct operations. Async `202` has a status location and terminal states. |
| `components.schemas` | Request/response/error DTOs from B6-04/05; required versus nullable, Unicode point rules, four language variants, exact Account/Environment/context IDs, date/time and privacy projections. No arbitrary ORM object exposure or unbounded `additionalProperties` on writes. Sensitive examples are synthetic. |
| `examples` | At least one success and one material failure/retry example for each operation family; mandatory coverage for no detection, duplicate candidate, stale context, replaced assessment, blocked Community, lost response and notification invalidation. |
| Contract checks | Parse/schema lint; operation ID uniqueness; every catalog row ↔ one path operation; DTO round-trip shape checks against later NestJS handlers/Flutter clients; negative authorization, boundary, concurrency and idempotency examples. Phase C/D runs implementation tests; this B6 document is design evidence only. |

The draft must identify planned operations separately from executable or compatibility-verified ones. No generated client, implementation code or API test has been run for B6. Acceptance for this group is an owner-approved format and verification plan; a machine-checkable OpenAPI artifact and handler conformance belong to the next authorized implementation/design handoff.

## B6-12 — Coverage, handoff and proposed Quality Gate (Open)

### Functional scope and requirements traceability

| B1 group / B2 Use Cases | B6 operations or server-owned events | Cross-feature and accepted-rule check |
| --- | --- | --- |
| B1.1 / A01–A10 (10) | I01–I23b, including I19a–c/I20a/b/I22a/I23a/b; U19 | Registration restriction, proofs, linking, session, suspension and deletion preserve B1.1. Credential/proof wire details remain B3-gated. |
| B1.2 / E01–E04 (4) | E01–E05, E04 Progress owner | First/extra Environment, Goal, active context, switch/delete/recreate; stale context never revives. |
| B1.3 / C01–C03 (3) | C01–C05 | One in-app still image, many candidate boxes, deliberate selection, 60m use and 1h/2h cleanup; B7 media transport/quality remains Open. |
| B1.4 / V01–V03 (3) | V01–V10 | Draft/edit/duplicate review/save, no implicit learning credit; four-script content and invalidated audio for draft or saved item. |
| B1.5 / L01–L04 (4) | L01–L07 and V06–V08 | Four-script search, reference memberships, distinct delete scopes; no copied progress. |
| B1.6 / S01–S03 (3) | S01–S07 | One accepted assessment identity, reveal before rating, frozen questions, pause/abandon/complete. |
| B1.7 / P01–P03 (3) | P01/P02/P04/P05, L01 and S03/E04 | Distinct item/day Goal, ≤100 XP, per-Environment Streak, due state via L01, timezone transition and rerating in original order/day. |
| B1.8 / U01–U06 (6) | U01–U19 | 18+ gate, accepted revision visibility, reports/block/moderation/appeal, private public-profile boundary; D08 topic control withheld. |
| B1.9 / M01–M04 (4) | M01–M10, I11–I23b, E01–E05, P04–P05, N01–N02 | Private/public Profile, accepted name/avatar, age review, policy/consent, account/Environment settings. Device sound and OS permission remain local. |
| B1.10 / N01–N03 (3) | N01–N08 plus N07a and server-owned event triggers | Optional learning/Community, mandatory security/moderation, one inbox across devices, rolling cap, block/quiet-hour suppression. |

These are **43 distinct B2 Use Case IDs** (10+4+3+3+4+3+3+6+4+3) and **10/10 B1 groups**. Endpoint counts are not Use Case counts; several operations serve one business outcome. The eight B2 flows map one-to-one to F1–F8 in B6-10. **11/11 B4 owners** appear in the catalog; Moderation and Profile are independent owners, while Progress owns Goal/day and Identity owns Account status. This is documentary traceability, not an API implementation result.

**B2 Use Case ↔ B6 operation crosswalk (every endpoint ID is included in at least one row):**

| B2 Use Cases | B6 operations and non-HTTP behavior |
| --- | --- |
| A01 / A02 / A03 | A01: I01/I03/I04/I05; A02: I02/I06/I07/I08; A03: I09/I03/I04/I05. |
| A04 / A05 / A06 | A04: I10/I11; A05: I14–I17; A06: I18/I19a–c. |
| A07 / A08 / A09 / A10 | A07: I20a/b/I22/I23b; A08: I11–I13; A09: I22/I23b/U19; A10: I21/I22a/I23a. |
| E01 / E02 / E03 / E04 | E01: E01–E03; E02: E01/E02; E03: E01/E03; E04: E02/E04/E05. |
| C01 / C02 / C03 | C01: OS permission and C01; C02: C02/C05; C03: C03/C04. |
| V01 / V02 / V03 | V01: V01–V04/V09/V10; V02: V05; V03: V06–V10. |
| L01 / L02 / L03 / L04 | L01: L01/L02; L02: L03/L04; L03: L05/L06; L04: L07. |
| S01 / S02 / S03 | S01: S01/S02; S02: S02a/S03; S03: S03–S07. |
| P01 / P02 / P03 | P01: S03/P01; P02: P01/L01 `reviewDue`; P03: P02/P04/P05. |
| U01 / U02 / U03 | U01: U01/U02/M02; U02: U03–U05; U03: U06–U09. |
| U04 / U05 / U06 | U04: U10/U11/U12a/b/U13a/b/U14; U05: U15–U19; U06: U05/U09/E05/I21 plus server-owned cleanup. |
| M01 / M02 / M03 / M04 | M01: M01–M05; M02: M06–M10; M03: E01–E05/P04/P05/N01/N02 and device-local sound; M04: I11–I23b and U17. |
| N01 / N02 / N03 | N01: P01/N01–N04/N07/N07a/N08 and scheduled digest; N02: N01–N04 and accepted source events; N03: N03–N08/N07a and client OS navigation checks. |

Ranges refer to the operation IDs in B6-03, not inferred CRUD endpoints. A B2 Use Case may require an OS action or server-owned job with no direct public send endpoint. The crosswalk must be rerun against the final OpenAPI operations after owner approval; B3-gated operations cannot be falsely marked executable.

| DB-01–10 B5 handoff | B6 contract evidence / remaining receiver |
| --- | --- |
| DB-01 session origin; DB-02 context generation | B6-02/03 require exact session, Environment and generation, including switch-back; B3 and Phase C prove acceptance races. |
| DB-03 Community revision; DB-04 Profile revision | U03/U04/U07/U08/U18 and M03/M04 expose pending versus accepted projections and expected versions; B8 authorizes decisions, Phase C tests out-of-order approval. |
| DB-05 Push/security destinations | N07/N08 and I18–I22a separate protected device binding and old/new security recipients; B8/Phase D proves transport and revocation. |
| DB-06 candidate/draft | C01–C05/V01–V05 carry valid box, selected object, text draft after image cleanup; B7/Phase C verifies media and late work. |
| DB-07 historical redaction | V08/L07/E05/I21/S07 distinguish current visibility from permitted history; D04/B8 fixes retention before production deletion. |
| DB-08 four-language content | B6-04/V03/V05/V07 require EN/ZH/JA/KO reading/text/audio coherence; B7/Phase C validates generation and data. |
| DB-09 deterministic keys | L01/L03/L04/V05/I01/I05 expose collision/review outcomes, not client key decisions; D07/Phase C proves Unicode and four-script behavior. |
| DB-10 same owner/concurrency | B6-02/05/07 require exact owner, version and single acceptance across module transactions; Phase C real PostgreSQL tests remain mandatory. |

### Consolidated Deferred register (unchanged from Overall B1; B6 impact)

| ID | Why deferred and receiving stage | Completion condition / consequence if outstanding |
| --- | --- | --- |
| D01 | Provider/session/security and real data contract evidence exceeds B6 paper design; B3/B5/B6 → Phase C/D. | Provider fit, exact proof/session contract, authorization and concurrent transactions verified; otherwise protected production flows remain blocked. |
| D02 | Abuse and delivery controls require operational evidence; B8. | Approve limits, monitoring and escalation for OTP, AI, UGC and notifications before exposure; otherwise spam/cost abuse risk remains. |
| D03 | Policy content, consent and ownership-review operations need legal/authorized review; B8 → Phase E. | Publish approved policy text and exercise web/support rights, staff audit and notices; production registration/Community cannot claim readiness. |
| D04 | Active data, media, evidence, backup and processor copies have separate clocks; B8/B7 → Phase E. | Approve retention/exceptions, verify deletion and truthful completion notices; no full-erasure claim beforehand. |
| D05 | AI accuracy, latency, four-language quality and cost need held-out evaluation; B7 → Phase E. | Provider/model and measured quality/cost gate accepted; Camera release quality remains unproved. |
| D06 | Media transforms, permissions, audio/avatar and accessibility need B7/B8/device work; B7/B8 → Phase E. | Image/audio limits and Android/iOS accessibility/privacy verified; B6 media contract alone is insufficient. |
| D07 | Unicode/search, Study ordering, edits, due and DST need precise algorithms and tests; B6 → Phase C/D/E. | Four-script query/state/timezone examples and concurrent outcomes pass; otherwise duplicates or progress errors remain possible. |
| D08 | Owner has not approved optional Community topic list; B1.8 content follow-up before this control is enabled. | Approve list and rules or keep topic control absent; label-free valid posts still work. |
| D09 | UGC 18+ safety, moderation capacity and store declarations need operations; B8 → Phase E. | Age review, moderation/appeal/audit and current store review complete before Community launch. |
| D10 | Delivery/device eligibility and suppression need transport/worker proof; B6/B8 → Phase D/E. | One inbox event, eligible-device Push, 19+1 cap and mandatory notices tested; delivery/privacy claim remains unproved. |
| D11 | Historical Phase A iOS/accessibility/artifact evidence remains pending; Phase E. | Complete recorded platform/assistive/artifact checks before release. |

The [Overall B1 D01–D11 register](PHASE_B1_OVERALL_QUALITY_GATE.md) remains authoritative; this table does not extend or resolve it. B3 provider fit, B7 media/AI, B8 security/privacy/operations and Phase C/D/E executable proof remain external gates, not hidden B6 Pass assumptions.

### Open decisions for owner batch review

| ID | Recommended owner choice | Alternative and trade-off | Acceptance / stage impact |
| --- | --- | --- | --- |
| O-B6-01 | Approve `/api/v1`, typed JSON, opaque IDs, UTC instants + logical day ID and stable error codes. | Header-only versioning or universal response envelope increases client/tool coupling or boilerplate. | B6-01/05 conventions and Flutter/NestJS contracts use one rule; B3 proof carrier still Open. |
| O-B6-02 | Approve exact Account/Environment/original session/context/version guards in B6-02 for protected writes and private reads. | Language/device-local context is simpler but violates B1.2. | No stale write or cross-owner read; B3/B8 finalize carrier and staff rights. |
| O-B6-03 | Approve catalog B6-03 as **provisional contract inventory**, with all `P-B3` and `S-B8` paths/DTOs explicitly conditional. | Freezing provider/staff proof URLs now risks unusable or unsafe contracts. | Each B2 outcome has a callable endpoint/event; B5/Phase C uses owner boundaries. |
| O-B6-04 | Approve B6-04 DTO/public-private projection and nullable/optional rules; leave B7 media limits and B3 secrets/proofs Open. | ORM-shaped DTOs are quick to expose but couple clients to persistence and risk privacy leakage. | Every operation gets bounded fields and examples before implementation. |
| O-B6-05 | Approve RFC 9457-style safe error envelope and B6-05 recovery taxonomy. | HTTP status-only is simpler but cannot guide safe retry after stale context or unknown outcome. | Codes are non-enumerating and map to clear Vietnamese client recovery. |
| O-B6-06 | Approve cursor pagination and explicit filters, default 20/max 50 as **new proposed values**; keep D07 performance and four-script semantics conditional. | Offset is easier but unstable under concurrent inserts/deletes. | Stable ordered pages, scoped cursor, no leaked blocked target; Phase C proves query behavior. |
| O-B6-07 | Retain `operation_receipt` as the 49th B5 design candidate for named cross-aggregate/paid/unknown-outcome commands; use aggregate-local dedup elsewhere. | All-local reduces table count but leaves paid/unknown cross-module replay hard to reconcile; receipt-for-everything adds cost. | B5-10 conditional resolved at design level only after owner approval; Phase C proves atomic replay/expiry. |
| O-B6-08 | Approve Camera/media async state and one request status location, preserving 60m/1h/2h clocks and scoped cancellation. | One synchronous request hides timeout/unknown paid outcome; upload details remain B7. | C01–C05/V01–V05 never reuse stale images or create silent saves. |
| O-B6-09 | Approve B6-09 invalidation matrix and F1–F8 sequences as observable business behavior. | Per-feature ad hoc revocation can resurrect deleted/blocked content. | Cross-feature negative cases cover stale session/context, pending work and deleted targets. |
| O-B6-10 | Approve OpenAPI 3.1.2 as **draft target pending tool compatibility**, with one source and separate module operations; allow move to 3.2.1 after evidence. | 3.2.1 is the current official revision but may need tooling verification; code-first alone may miss proposal gaps. | B6-11 schema/operation checks and Phase C handler conformance are planned, not reported as run. |
| O-B6-11 | Approve B6-12 traceability/deferred receivers and explicit B3/B7/B8 conditional boundaries. | Marking deferred work resolved for B6 Pass would overstate readiness. | 10 B1 groups, 43 B2 Use Cases, eight flows, eleven owners and DB-01–10 remain traceable. |
| O-B6-12 | Approve the Quality Gate criteria below and require separate owner acceptance before B6 closure. | A simple endpoint-count gate misses privacy, failure and transaction semantics. | Review each named criterion and conditional dependency; no automatic B7 start. |

### Proposed B6 Requirements/Contract Quality Gate (not yet performed)

| Criterion | Evidence required for a B6 design verdict |
| --- | --- |
| Coverage | 10/10 B1, 43/43 B2, 8/8 flows, 11/11 owners and DB-01–10 with bidirectional references; no Preview-only endpoint. |
| Contract completeness | Each method/path has guard, request/response, validation, success/error status, retry/idempotency, async state if applicable, B1/B2 reference and privacy projection; paired paths are separate OpenAPI operations. |
| Consistency | B1.1 identity/session; B1.2 context; B1.3 image clocks; B1.4/5 duplicate/deletion; B1.6/7 result/day; B1.8/9 UGC/profile; B1.10 notices reviewed together. |
| Decision disposition | Owner resolves O-B6-01–12 or explicitly marks conditional items; B3-dependent auth DTOs, B7 media and B8 operations cannot be silently finalized. |
| Verification boundary | Documentation review can support Pass/Conditional Pass/Fail **at contract-design level** only. No OpenAPI artifact, controller, client, database, security, AI, device or production test has been run by this batch. |

**Current assessment:** B6 is In Progress. The catalog and matrices provide a reviewable candidate; no B6 Quality Gate verdict or Owner Acceptance is claimed. After owner decisions, consolidate the approved contract, create/validate its OpenAPI artifact at the authorized stage, perform B6 Quality Gate and request separate Owner Acceptance before B7.

## API Contract Review — owner decision batch (2026-12-14; B6 still In Progress)

### CR-01 — Exact inventory disposition

The catalog above is the per-operation method/path, module owner, guard, request/response, validation/error and idempotency specification. The B2 crosswalk in B6-12 assigns every operation to at least one Use Case; the relevant B1 group is the same numbered feature unless a cross-module owner is named. This review classifies **all 105 existing operation IDs**, without treating the count as a target. `Required` means the business interface appears necessary at design level, not implemented; `Conditional` means the interface is required but its exact contract depends on B3/B7/B8 or a named review finding; `Candidate` means the operation itself may merge or be removed without dropping the B1/B2 outcome. No MVP operation is classified `Deferred` merely to simplify the gate.

| B4 owner | Required operation IDs | Conditional operation IDs | Candidate for merge/removal | Review count |
| --- | --- | --- | --- | --- |
| Identity & Access | I11/I12/I13/I15 | I01–I10, I14, I16–I18, I19a/b/c, I20a/b, I21/I22/I22a, U19 | I23 | 28 |
| Learning Environment | E01–E05 | — | — | 5 |
| Camera Detection | C02–C05 | C01 (B7 media transport) | — | 5 |
| Vocabulary | V02/V03/V05–V08 | V01/V04 (B7 AI) | V09 (audio availability may join V06; B7) | 9 |
| Library | L01–L07 | — | — | 7 |
| Study | S01/S02/S03–S07 | S02a (reveal proof/DB seam) | — | 8 |
| Progress | P01/P02/P04/P05 | — | P03 (may join L01 review filter) | 5 |
| Community | U01/U02/U05/U06/U09–U11/U12a/b/U13a/b/U14 | U03/U04/U07/U08 (screening/media/accepted projection) | — | 16 |
| Moderation | — | U15–U18 (B8 reason/authority/evidence) | — | 4 |
| Profile | M01/M02/M05/M06/M08/M09 | M03/M04/M07/M10 (screening/media/policy/review) | — | 10 |
| Notifications | N01–N06 | N07/N08 (B8 protected device binding/transport) | — | 8 |
| **Total** | **61** | **41** | **3** | **105** |

The table is an overlay on the 105 rows, not a replacement for their contract fields. `I23`, `V09` and `P03` remain in the inventory until owner disposition; removing one must preserve its B2 use case via the named replacement read. Staff authority is not borrowed from the ordinary Community `C` guard: U05/U09 are author deletions, while U18 is the authorized moderation decision. B3-dependent Identity operations cannot be declared executable from provider-independent DTOs.

### CR-02 — Specific consistency findings and proposed corrections

| ID / classification | Finding, recommendation and alternative | Acceptance / receiver |
| --- | --- | --- |
| R-B6-01 **Open contract choice** | I23 mixes authenticated `/me` and website `W` proof; one guard cannot express both safely. **Recommend:** merge current-session Account status into I11 and replace I23 with a narrowly scoped website deletion/review status read bound to an authorized claim. Alternative: retain two separate status operations, one `A`, one `W`, with more surface area. | Suspended/deleting owner can check only their authorized process without a learning session; visitor cannot enumerate accounts. B3/B8 finalize proof, then B6 fixes operation count/path. |
| R-B6-02 **Open contract/DB seam** | S02a records Flashcard reveal before rating, but the approved B5 `study_question` dictionary has no durable reveal state. **Recommend:** keep S02a only if Study can verify one accepted reveal for the exact question/session before S03; review a minimal B5 state addition separately. Alternative: make flip purely Flutter-local and remove S02a, which weakens server enforcement and anti-abuse evidence. | B1.6-05 remains intact; retry/reopen cannot rate an unrevealed card if server enforcement is chosen. No B5 column is silently added here; Phase C proves behavior. |
| R-B6-03 **Open merge candidates** | V09 may be unnecessary if V06 returns content-version-bound audio availability and authorized retrieval; P03 may be unnecessary if L01 exposes approved `Cần ôn` filter. **Recommend:** merge only after B7 audio delivery and Flutter Home/Library needs are checked. Alternative: keep small distinct reads for independent refresh, paying extra endpoint/test cost. | Pronunciation still works when audio appears later; due list retains B1.7 meaning without changing B1.6 selection order. |
| R-B6-04 **Resolved at contract direction; B3 conditional** | I20a/b cannot be frozen as a complete old/new-email proof exchange: challenge issuance, verification and lost-old-email review differ by provider and authorized process. Keep the outcome contract and original email until successful completion; defer exact proof operations to B3/B8. | No path bypasses B1.1-17c/R2c–d; final collision checked before commit, old/new notices retained. |
| R-B6-05 **Open response/status choice** | E05 says `202` yet has no scoped status read. **Recommend:** return `200 DeletionState` once access removal and active replacement are atomically accepted; durable physical cleanup remains separate. I21 remains `202` for the seven-day account deletion process, but needs the narrowly scoped website status read from R-B6-01. Alternative: add a dedicated Environment deletion status resource and retain `202`, increasing surface area. | A `202` always has a retrievable status URL and access check; `200` never implies backups/processors fully erased. |
| R-B6-06 **Resolved documentation correction** | U02/U06 now show an author their own pending/rejected revision while public readers see only accepted content. E01/M01 now include safe Progress projections for inactive Environment cards/Profile aggregate, avoiding one P02 request per card. U05/U09 are author deletions; U18 owns staff decision. | No private draft leaks to public, no Environment switch for own summary, no staff privilege through `C`. DB-03/04 accepted revision rules remain authoritative. |
| R-B6-07 **Conditional B8** | N07 client-reported OS Push permission is a hint, not proof of durable deliverability. Binding must be exact device/session/Account with protected address and invalidation on revoke. | B8/Phase D verifies eligible-device send, rotation, opt-out and no old-account Push. |

No finding changes a Confirmed B1 rule. R-B6-01/02/03/05 are the remaining owner contract choices; R-B6-04/07 are dependency conditions and R-B6-06 is a resolved correction. The **105 inventory is not yet the final endpoint count**.

### CR-03 — Operation receipt and mutation control review

Owner approved retaining `operation_receipt` for justified commands. `RC` means receipt and business acceptance commit atomically; `AL` means a stable aggregate/relationship identity and version provide the replay anchor. A client key is scoped to internal Account or authorized website claim, operation kind, exact target, origin session/context where applicable and canonical validated intent. Same key+same intent waits for or reads the one accepted outcome; same key+different intent is `IDEMPOTENCY_KEY_REUSE` 409. Every replay rechecks **current** access before returning any private representation.

| Mutation | Proposed mechanism and scope/fingerprint | Lost response, concurrency, invalidation and B8 retention |
| --- | --- | --- |
| E02/E05 create/delete Environment | `RC`; Account + command + language/Goal or exact target/replacement/context. | One first-create/active change or one delete; retry reads accepted identity/state. Stale context or deleted Account cannot regain rights; minimal denial tombstone subject to B8. |
| C01 Camera submit | `RC`; Account+origin session+Environment/context+image/request identity and purpose. | Same request cannot start another paid detection; C02 reconciles unknown result. 60-minute use clock never restarts; image bytes are not retained in receipt. |
| C03 retry and C05 select | `AL/CAS`; camera request generation/version and selected candidate ID. | New inference only after previous outcome reconciliation and while image use is valid; concurrent old generation cannot replace current result. |
| V01/V04 generation/regeneration | `AL/CAS` plus durable job identity; exact selected instance/draft/version and generation intent. Escalate to `RC` **only if** B7 proves a separate cross-job paid replay gap. | Status read V02 before resubmit; stale job cannot recreate image or draft. Provider-side duplicate charges remain measured, not promised away. |
| V05 save | `RC`; Account+draft+duplicate decision+all Collection IDs as one canonical fingerprint. | One saved item and all-or-nothing membership; lost response returns same ID if still authorized. Old draft/context or deleted item never revives. |
| S02a/S03/S05 assessment/finish | `AL/CAS`; session/question/assessment identity and expected version. | Same answer is one result; valid rerating replaces original day/order; later independent session is distinct. No receipt or second Goal/XP credit. |
| U03 post create | `RC`; Account+Environment/context+title/body/confirmed image identity. | Same submit creates one pending post; failed image cannot produce an unintended text-only post. Deleted post rejects stale replay via minimal tombstone/B8. |
| U04/U05/U07–U18 Community actions | `AL/CAS`; exact content/revision/relationship/case target and version; no universal receipt. | Like/block/bookmark/read repeat is one state; comment creation must keep a stable submission identity or be promoted to `RC` if AL cannot prove lost-response dedup. Superseded decision never republishes. |
| M03/M04/M05 Profile revision | `AL/CAS` plus exact revision/media submission identity. | Out-of-order moderation cannot republish old name/avatar. Promote create to `RC` only if no stable submission identity exists. |
| I21/I22a Account deletion | `RC`; internal Account or scoped website ownership claim + final confirmation + one deletion lifecycle. | All sessions revoked at acceptance; replay only returns safe status under current scoped proof, never restores account. Retain minimal denial/outcome as B8 permits until deletion/legal evidence closure. |
| N02/N05/N06/N07/N08 preferences/read/device binding | `AL/CAS`; Account+event/device/row/version. Server-originated notices use unique source event/recipient/day. | One inbox item across devices, concurrent read-all does not consume later arrivals, old binding cannot regain Push after revocation. |

Retention is a **B8 policy gate**: retain only minimal key/digest/outcome or denial evidence for as long as stale replay could still mutate the owning scope, then erase by the approved account/environment/content deletion policy. The B5 row's `expires_at` does not authorize expiry while a live stale key could recreate content. Phase C must prove same-store atomic receipt acceptance and concurrent replay; external AI/email delivery still needs provider reconciliation, never an exactly-once claim.

### CR-04 — API consistency and OpenAPI review

| Check | Review result and executable handoff |
| --- | --- |
| Response shape | `200` returns one authorized current representation; page returns `{items,nextCursor,hasMore}`; `202` returns request/status ID and `Location` for later read; `204` has no body. R-B6-05 resolves E05's ambiguous `202`. RFC 9457 error includes stable `code`, safe detail, correlation ID and recovery class. |
| Fields/time | Required absent is invalid; optional absent means unchanged; explicit `null` clears only allowed fields. Enums are closed to approved values. UTC instants use RFC 3339; logical day ID/ordinal is Backend-issued and preserves B1.7-R1 transitions. Internal `bigint` counters/row IDs are **not** sent as JSON numbers; only bounded public counters are JSON numbers, otherwise decimal strings with schema declaration. |
| Flutter views | I11 + E01 establish entry/active context; P01 supplies Home, L01/L02 Library, S02 Study, M01 Profile aggregate plus Environment cards, N03/N04 inbox/badge. These are owner projections, not Prisma rows. Debug Preview fixtures/routes remain isolated. |
| Error/recovery | Flutter localizes by stable `code`; `USER_FIX` edits input, `REAUTH` clears private state, `RECONCILE` reads authoritative status/version before retry, `WAIT` obeys `Retry-After`, `STOP` does not retry. Visitor registration/recovery responses remain generic before proof. |
| Cursor | Account/Environment/visibility/filter/order binding and stable tie ID; a changed scope or tampered cursor rejects. Popular feed score movement requires documented refresh behavior. Four-script search uses B5 keys, never semantic duplicate auto-merge. |
| OpenAPI | Distinct method/path and unique `operationId` for each retained operation. I20a/b and U12a/b/U13a/b are separate; revised or removed candidates change the inventory and B2 crosswalk together. Define reusable session/context/version/idempotency parameters, guarded security schemes, DTOs, error responses, success/failure examples and conditional `x-b3/x-b7/x-b8` markers. OpenAPI 3.1.2 remains a **draft target**. |
| Tooling plan | When authorized, parse/lint the assembled spec; verify unique operation IDs, request/response examples and schema refs, then compare NestJS route behavior and Flutter mapping at the HTTP seam. Assess generator compatibility against an explicitly pinned OpenAPI/NestJS/Flutter tool set before choosing generation versus manual DTO mapping. No tool was installed or run in this review. |

**Concrete shape examples (illustrative, still not final DTOs):** E02 `201` or I11 `200` returns a single object such as `{"environmentId":"11111111-1111-4111-8111-111111111111","active":true,"version":1}`. L01 `200` returns `{"items":[],"nextCursor":null,"hasMore":false}`; `nextCursor:null` is allowed by that response schema, while omitting a required request field is invalid. C01 `202` returns `{"requestId":"22222222-2222-4222-8222-222222222222","status":"PROCESSING"}` with a `Location` to C02; retry reads C02 before a new paid attempt. L06 `204` has no JSON body. A stale context returns `application/problem+json` with HTTP 409, stable `CONTEXT_INVALIDATED`, safe detail and `recovery:RECONCILE`; Flutter refreshes I11/E01 before any new user action. `learningDayOrdinal` and a genuinely unbounded internal BigInt, if exposed at all, serialize as decimal strings and are declared as such in OpenAPI; small capped counts such as `xpToday` remain JSON integers. These examples contain synthetic IDs and no provider or private storage data.

### CR-05 — Coverage and gate state

Documentary crosswalk still covers **10/10 B1 groups, 43/43 distinct B2 Use Cases, 8/8 cross-feature flows, 11/11 B4 owners and DB-01–10**. R-B6-01/02/03/05 are real design decisions, so this coverage is **not** a B6 Quality Gate Pass. D01–D11 retain their receiver, reason and completion gate in B6-12 and the Overall B1 register; D08 topic control remains absent while valid label-free Community posting remains in MVP. B3 provider proof/credential exchange, B7 media/AI/audio and B8 staff/retention/transport remain Conditional; Phase C/D/E own runtime proof. No B6 Quality Gate verdict, B6 closure or B7 start is recorded.

## Final Contract Review after owner decisions — current B6 design baseline

The earlier 105-operation review above is historical decision evidence. The owner approved its consistency corrections, and B6-03 now contains **107 unique method/path pairs and operation IDs**. The count follows the required business interfaces. `Required` means the provider-independent design interface is specified, not implemented; `Conditional` retains B3/B7/B8 or later technical proof. No operation is Deferred or left as an undecided merge candidate.

### Final endpoint delta and classification

| Change | Reason and result |
| --- | --- |
| I23 → I23a/I23b | I11 now includes current-session Account status. Separate website reads cover exact deletion request and ownership review with purpose-bound proof; B3/B8 still define carrier. Net +1. |
| P03 → L01 filter | `reviewDue=true` uses B1.7 due date, separately from displayed `Cần ôn`, and orders by due ordinal plus stable item ID. `collectionId` lists saved items in one Collection. B1.6 study selection priority is unchanged. Net −1. |
| V09 retained; V10 added | V09 reads pronunciation state for draft or saved item; V10 requests generation/refresh for exact content version. B7/B8 own TTS and delivery. Net +1. |
| N07a added | Protected per-device Push binding state/version read enables lost-response reconciliation without returning a usable Push address. B8 transport remains Conditional. Net +1. |
| No-count corrections | I13 logout-all uses valid session without new reauthentication. E05 returns 200 after atomic access/active change. I17/E05/V08/L07/U05 use POST confirmation resources, avoiding DELETE bodies. S02a has approved minimal reveal state. S01/U07/M04 use justified receipt for lost-response gaps. U01 adds image/bookmark filters; V05 binds duplicate candidate/version. |

**Counts:** Identity 29 including U19; Environment 5; Camera 5; Vocabulary 10; Library 7; Study 8; Progress 4; Community 16; Moderation 4; Profile 10; Notifications 9 = **107**. **62 Required, 45 Conditional, 0 Deferred, 0 Merge candidates.** The 107 ID and method/path pairs were checked for uniqueness at document level. Conditional retains its MVP outcome and named receiver.

### API-01/02 — Study, Quiz secrecy and Progress

Before answer acceptance, S01/S02 return a Quiz prompt and 2–4 display options only. They exclude `isCorrect`, correct answer/option ID, distractor source IDs, hidden translation or any other field that would disclose the answer. S03 returns feedback/correct answer **after** the Backend accepts the exact answer. Flashcard S02 returns the front; S02a records `study_question.revealed_at` and returns the back before S03 may accept self-rating. The Backend proves an accepted reveal action, **not** that the learner actually read it. Quiz answers lock; only a still-valid Flashcard self-rating may replace its effective assessment. Replacement retains assessment ID, original learning day/order and existing Goal/XP credit, then recomputes current state/evidence/due under B1.7-R2. Study acceptance and Progress credit/projected state share one actual same-store transaction. There is no separate client credit command.

### API-03 — Every `202` outcome and reconciliation

`202 Accepted` confirms bounded Backend acceptance, **not** completion. Apply `ACCEPTED`, `PROCESSING`, `COMPLETED`, `FAILED`, `CANCELED`, `EXPIRED` or `INVALIDATED` only where meaningful. `Location` targets a domain status read or purpose-bound recovery path, never an internal durable-job row. Loss of session/context cancels further private status reads except an approved restricted website/registration claim; an accepted result remains attached to its original scope.

| `202` operations | Status or recovery contract |
| --- | --- |
| I01/I03/I06/I09/I19a | Non-enumerating registration/restart/OTP/recovery response. Rightful user continues through purpose-bound challenge and I02/I04/I07/I19b as applicable. No public delivery-status lookup reveals Account existence; retry obeys original 168h/600s/900s and resend limits. B3 finalizes provider continuation. |
| I20a | M01 shows the signed-in owner's pending email change; I20b completes only after old/new proofs. Revoked access moves to B3/B8 ownership review, never blind retry. |
| I21/I22a | `Location` I23a provides minimal deletion-request status under exact website ownership proof after sessions are revoked. One receipt/lifecycle; seven-day active-data deadline is distinct from backup/provider erasure. |
| I22 | `Location` I23b provides exact ownership-review status to the scoped claimant, without staff evidence or Account enumeration. |
| C01/C03 | `Location` C02 gives request generation and candidate/no-result/terminal state. Read status/receipt before any second paid attempt; 60-minute image-use deadline never restarts. |
| V01/V04 | `Location` V02 gives the exact draft/generation version. V01 has one draft identity per source candidate; a late generation cannot overwrite newer text or revive image/context. |
| V10 | `Location` V09 gives exact draft/item audio state and content version. Failed audio may be retried within B7 bounds without blocking text save. |
| U03/U04 | U02 gives author-only pending/rejected revision status; public reader receives accepted projection only. Deleted/blocked/changed-origin content invalidates pending work. |
| U07/U08 | U06 gives author-only comment/revision status; public reader receives accepted comments only. U07 receipt prevents duplicate creation on lost response. |
| U15/U17 | U16 gives signed-in reporter/affected owner case status. Restricted website appeal requires a B8-scoped status route or equivalent verified website recovery **before enablement**; no staff evidence leaks. |
| M03/M04/M10 | M01 gives signed-in owner name/avatar/age-review status. Restricted website age review requires B8-scoped status recovery before enablement; stale decisions never republish. |

No generic `/jobs/{id}` public endpoint is proposed. A domain result may complete quickly, but transport success is never proof that an external AI, email or moderation effect completed. An unknown paid AI outcome is reconciled before a new inference request.

### API-04/05 — Vocabulary Save and HTTP mutation conventions

V05 requires exact draft ID/version, source request/candidate provenance, original Account/session/Environment/context, valid four-language content and **the reviewed duplicate candidate ID plus version**. A changed candidate/sense decision returns a safe conflict for deliberate re-review. Collection IDs are validated as a whole and memberships commit with the item only when explicitly requested. Failed/canceled save creates neither item nor partial membership. Draft editing never becomes unrestricted free-text vocabulary creation.

`If-Match` carries a strong server-issued resource/relation version; `If-None-Match: *` or an explicit initial generation applies to a new versioned relation. `X-Environment-Context-Version` carries original learning context. `Idempotency-Key` is required only for receipt-backed commands. Confirmation and operation-scoped reauthentication grant are carried in protected headers or POST body; **password, OTP, proof and secret never appear in URL/query**. DELETE has no body. I17/E05/V08/L07/U05 use POST confirmation resources, while simple DELETE uses headers for version. Missing precondition is validation failure; stale precondition is 412 and prompts an authoritative refresh, never silent last-write-wins.

### API-06 — Idempotency, concurrency and late requests

| Mechanism | Commands | Proof and later gate |
| --- | --- | --- |
| Owner-approved receipt subset | E02/E05, C01, V05, U03, I21/I22a | A lost response cannot be safely inferred from client state. Receipt key/fingerprint, business effect and durable intent commit together; current rights are rechecked on replay. B8 owns minimal denial/outcome retention. |
| **Additional receipt use approved with B6 Owner Acceptance** | S01, U07, M04 | These create server-ID resources. Two identical independent study sessions, comments or avatar submissions may be deliberate, so content equality cannot identify a retry. Without `RC`, lost-response safety would need new per-table client-key columns. A distinct user intent gets a distinct key; no new table is proposed. |
| Aggregate-local | V01 one draft per Account+source request+candidate; V04 same draft/version; L03 normalized unique Collection name; M03 one pending name revision+expected Profile version; U15 `moderation_case.submission_key`; S03 one assessment/question; N06 fixed visible-set watermark | V01 retry gets the same draft; V04 reads V02 before another paid request. L03 gets the existing named Collection. M03 reads M01 pending/accepted result. U15 repeated key finds one case while new evidence uses a new key. S03/N06 cannot double-credit or consume later notices. Phase C must prove the exact constraints/races. |
| Versioned relation toggles | U10/U11/U12a/b (Like/Bookmark), U13a/b (Block), N07/N08 (device binding) | Require current relation generation for every opposite action. U02 supplies interaction versions, U14 exact-target reconciliation supplies own block version, N07a supplies device binding version. B5 adds `community_interaction.version`; existing `account_block.version` and `device_push_binding.token_version` apply. Old opposite requests fail 412. B8 owns tombstone/key retention. |

Receipt/fingerprint/log contain no password, OTP, provider token, raw image, private key or sensitive payload. Canonical fingerprint is a digest of validated intent plus scope; same key/different intent is 409. An old accepted receipt cannot restore revoked access or a deleted target. External AI/email delivery still needs provider reconciliation; receipt does not prove exactly-once external effects.

### API-07/08/09/10 — Coverage, authorization, pronunciation and moderation

- **Coverage:** L01 `collectionId` lists one Collection's saved items; U01 `bookmarkedByMe` yields a private bookmark view in the active language and `hasImage` filters accepted visible images. `topicId` remains unavailable until D08 owner list approval. L01 `reviewDue=true` uses due ordinal separately from displayed `Cần ôn`. E01/M01/P01/N03/N04 serve Home, Library, Profile and Inbox without exposing ORM metadata or needing P02 once per Environment card.
- **Authentication:** I13 logout-all needs a valid LINGOLENS session under B1.1-17d; no new reauthentication is added. I14's fresh 300-second grant remains bound to Account/current session/operation; I18 additionally needs current password; recovery creates no session; link/unlink prevents last-method loss; suspension revokes sessions and restore creates none. Provider, credential, website and staff proof remain B3/B8 Conditional.
- **Pronunciation:** V09/V10 support both draft and saved item, EN/ZH/JA/KO current text/reading and matching content version. `AVAILABLE`, `PROCESSING`, `UNAVAILABLE` and `FAILED` are distinguishable; refresh is bounded to that version. Edited text invalidates old audio; temporary TTS failure leaves valid text saveable. B7/B8 own provider, transport, caching and privacy proof.
- **Moderation and media:** U03/U04/U07/U08 and M03/M04 bind submitted content/media to exact Account, origin Environment, target/revision and intent. Public readers see accepted projections; authors see their own pending state. U18 rechecks current revision/live target; U05/U09 remain author deletion. Reports expose neither reporter nor private evidence; block applies reciprocally; late decisions cannot republish removed content. B8 owns staff authority and media screening operations.

### OpenAPI, eight flows and B7 handoff

OpenAPI **3.1.2 remains a draft target**, not a tooling-verified final version. The assembled spec must enumerate all **107 unique method/path pairs and operation IDs**, revised DTO discriminators and nullability, conceptual opaque-session security scheme, reusable `If-Match`, context and receipt headers, domain `202 Location` or privacy-preserving continuation, bodyless `204`, RFC 9457 errors and synthetic success/failure examples. B3/B7/B8 conditional operations are marked explicitly. When authorized, parse/lint the spec, validate refs/examples and compare NestJS and Flutter HTTP behavior; no generator, NestJS plugin or Flutter client has been selected or run.

F1–F8 in B6-10 retain the accepted order: Auth→Environment→Home; Camera→object→draft→save; Vocabulary→Library→Collection→Study; Study→Progress→Home/Profile; Progress→Notifications; Community→Profile→Moderation→Notifications; account/session/Environment across devices; distinct deletion scopes. Negative branches include pre-answer Quiz secrecy, reveal before Flashcard assessment, no paid AI retry before status read, receipt reconciliation for S01/U07/M04, stale toggle 412, E05 200 after atomic access/active change, I21 202 with I23a scoped status, and no revival of deleted targets. These are contract checks, not executed sequence tests.

| B7 subject | B6 handoff and later evidence |
| --- | --- |
| Object detection | C01–C05: one in-app still, multiple distinct instances, valid bounding boxes/list correspondence, orientation, uncertainty and no-result; evaluate real-device false positive/negative and localization. |
| Image input/privacy | B1.3: image use ends 60 minutes after Backend receipt; active copies cleaned within one hour after terminal/no-longer-needed and by two hours after receipt. B7 selects format/transform/transport; B8 verifies processor, backup and deletion. |
| Vocabulary generation | V01–V05: exact selected object, four-language output, Vietnamese meaning/examples/translation, controlled correction and duplicate review; B7 measures quality separately by EN/ZH/JA/KO. |
| Pronunciation/TTS | V09/V10: version-bound audio for draft and saved item; B7 tests quality, retry, failure and delivery without blocking valid text save. |
| Lifecycle/quality/cost | C02/V02/V09 status, bounded retry and paid-attempt reconciliation; preliminary B1.3 detection p95 ≤10 seconds remains an unproven product target. B7 pilot proposes measurable quality/cost gates before provider/model choice. |

The separate [B6 API Contracts Quality Gate](PHASE_B6_QUALITY_GATE.md) records the proposed verdict and conditions. This document does not close B6 or start B7.
