# C7.2 — Phase D local Backend interface handoff

**D13 Notifications handoff overlay:** The scoped 3011 Notifications debug lane adds the approved I18 and N03–N06 operations to the prior handoff and uses the already counted I14 under `PASSWORD_CHANGE`. The catalog remains 108. Across the two scopes there are 60 distinct handed-off operations. Use the [3011 OpenAPI](PHASE_D13_NOTIFICATIONS_3011_OPENAPI.json) and [runbook](PHASE_D13_LOCAL_OPERATOR_CHECKLIST.md) specifically for the security Inbox. Ordinary local development retains the previous 55-operation handoff.

**D12 scoped Notification Preferences overlay, 2026-12-23:** Owner added exactly N01/N02 to the controlled local Flutter handoff, increasing the cumulative ceiling to **55/108**. The [D12 OpenAPI overlay](PHASE_D12_LOCAL_OPENAPI_OVERLAY.json), [evidence](PHASE_D12_NOTIFICATION_INTEGRATION.md) and checker `node FE/scripts/check-d12-local-api-contract.cjs` cover opaque session, Account-owned DTO, ETag/If-Match and the two approved optional Settings switches. N03–N06 now have a separate [HTTP test-harness contract](PHASE_D12_N03_N06_HARNESS_OPENAPI.json), but are absent from AppModule and remain **excluded from Flutter handoff** under the [Owner-approved A batch](PHASE_D12_COMPLETION_OWNER_DECISION_BATCH.md) until a real accepted security source and B8 local evidence exist. N07/N07a/N08 and real Push/Email remain B8 Blocked/Deferred. Historical exclusions below are snapshots at their original dates.

**D11 scoped overlay, 2026-12-22:** The Owner approved U13a/U13b/U14, and only these Community routes, for local Flutter adapter/test work. [D11 OpenAPI overlay](PHASE_D11_LOCAL_OPENAPI_OVERLAY.json) and `node FE/scripts/check-d11-local-api-contract.cjs` cover the three-operation contract. The cumulative scoped ceiling is **53/107**; D11 adds no Community UI, public UGC/report/staff route or production permission. A real target Account source and UI exception remain Pending; Rules, age, moderation and B8 gates remain Blocked. D10 Owner acceptance covers only Android behavior actually tested.

**D10 Completion overlay, 2026-12-21:** The four conditional bootstrap routes I01/I03/I04/I05 now have an Owner-approved, debug-only Flutter Register/OTP binding under the D10 local Terms/Privacy v2. The exact method/path/DTO contract remains the original C7.2/OpenAPI scope; no extra HTTP route was added and the cumulative scoped ceiling stays **50**. I10/I11 and D2 Environment routing remain the login/Choose Language continuation. Live Android registration is Pending Owner verification; M03 and production gates remain closed. See [D10 evidence](PHASE_D10_IDENTITY_PROFILE_SETTINGS_INTEGRATION.md). The next paragraph is historical.

**D10 scoped Profile/Settings overlay, 2026-12-21:** Owner approved M01/M06 for synthetic local integration; these two routes join the already selected 48-route local ceiling, now **50**. [D10 OpenAPI overlay](PHASE_D10_LOCAL_OPENAPI_OVERLAY.json) and [D10 evidence](PHASE_D10_IDENTITY_PROFILE_SETTINGS_INTEGRATION.md) describe the DTO, Profile ETag/If-Match and Flutter binding. P04/P05 were selected at D9D and now have Flutter Settings binding. I01/I03/I04/I05 remain conditional bootstrap routes, but the D10 Flutter client is adapter only until new local Terms/Privacy approval. No other operation, production gate or B6 count changes. Older ceilings below are historical.

**D9D current overlay, 2026-12-20:** Owner approved P04/P05 as two additional scoped local Backend HTTP contracts. See [implementation evidence](PHASE_D9D_CALENDAR_TIMEZONE_IMPLEMENTATION.md) and [OpenAPI overlay](PHASE_D9D_LOCAL_OPENAPI_OVERLAY.json); checker `npm run contract:d9d` covers 2/2. Backend local route ceiling is 48; Flutter integration/handoff remains 46 until the D10 Settings UI decision. Both routes use opaque Account session, P05 requires strong calendar `If-Match`, and pre-E02 Accounts receive `409 CALENDAR_NOT_INITIALIZED`. Earlier pending-decision wording is historical. No B3/B8 or production gate changes.

**D9B/C scoped local overlay (2026-12-20; Owner review pending):** The Owner separately authorized V08/L07 and I14/E05 only for controlled, disposable-account local development. [D9B/C OpenAPI](PHASE_D9BC_LOCAL_OPENAPI_OVERLAY.json) and `node FE/scripts/check-d9bc-local-api-contract.cjs` verify the four additional routes; the original 30/30 checker remains historical. The cumulative local ceiling is 46 operations. V08/L07 require exact context and strong resource ETag; I14 is scoped to `ENVIRONMENT_DELETE`, and E05 also requires a fresh grant, confirmation, replacement when needed and a retained idempotency key. No development data was deleted; Android deletion and production B8/D04 remain Pending/Blocked. P04/P05 await [D9D Owner decision](PHASE_D9D_CALENDAR_TIMEZONE_DESIGN.md). Older exclusions below describe earlier checkpoints.

**D8 Owner overlay (2026-12-20):** The Owner approved a conditional, synthetic-data-only local Quiz mode on the already selected S01/S02/S03/S05 routes. For S01, send `mode:"QUIZ"` with the existing `sourceKind`/optional `collectionId` and idempotency key. S02 returns frozen `direction` and 2–4 `{id,text}` choices, while omitting `correctOptionId`, `correctAnswer` and `isCorrect` until the exact question is `ANSWERED`. S03 sends `{optionId,expectedVersion}` and returns Backend-authoritative result, correct answer and Progress; S05 completes after accepted answers. S06 remains **DELETE = abandon** and S02 remains **GET = session detail**. S07 remains the scoped, redacted history read. V07 is integrated only for non-colliding edits: the current conflict response lacks review candidate IDs/versions, so colliding edits show `DUPLICATE_REVIEW_REQUIRED` and remain Blocked. The C7.3 30-route OpenAPI/checker remains historical for Flashcard mode; D8 Flutter contract tests and [D8 evidence](PHASE_D8_LEARNING_FEATURE_COMPLETION.md) verify the conditional Quiz payload. D07 four-language distractor quality, Manual Verification and production readiness remain Pending.

**Checked:** 2026-12-19. **Owner Accepted C7.2; C7.3 overlay pending Owner review.** **Scope:** controlled development/test with synthetic Accounts and seeded learning data. This handoff selects **22 learning routes** for Flutter local integration with an already valid Backend session. **Eight Identity bootstrap routes** are a separate conditional lane while B3/B8 settle the app's credential entry, session carrier and secure storage. This is neither production authorization nor a promise that fixture AI, Community, Push or deletion is ready. [B6](PHASE_B6_API_CONTRACTS.md) remains the business contract; [C7.1 matrix](PHASE_C7_1_API_COVERAGE_MATRIX.md) lists every operation. The selected [OpenAPI artifact](PHASE_C7_3_LOCAL_OPENAPI.json) and [C7.3 evidence](PHASE_C7_3_CROSS_MODULE_CONTRACT_COMPLETION.md) describe the current local transport contract and its explicit exceptions.

## Transport and scope

Base path is `/api/v1`; JSON uses camelCase. `A` means `Authorization: Bearer <Backend opaque session>`; a provider token or Account ID cannot replace it. `X` means `X-Environment-Context-Version: <decimal string>` from I11/E03; an Environment path ID must be the exact active ID for X routes. `K` means a new `Idempotency-Key` per distinct intent, retained for replay. `M` means the exact strong `If-Match` value read from a prior response. Use `Content-Type: application/json` on writes. The server emits `x-correlation-id` and `Cache-Control: no-store`; preserve the correlation ID for support without logging credentials. A list is an `{items,nextCursor,hasMore}` envelope unless its accepted operation explicitly specifies an array: E01 is `EnvironmentSummary[]`.

Decimal context versions and learning-day ordinals are strings; resource versions in JSON are numbers. Treat 409/412 as a need to read current state and ask the user before a new mutation. A 401 clears private client state. Never send a stale operation automatically under a newly selected Environment. The table records the **actual local wire shape**; exact field constraints and conditional fields are in the linked [Backend DTOs](../../BE/be-db/src/modules).

<!-- C7.2 local contract rows begin -->
| ID | Method/path | Lane | Headers | Request / query | Success |
| --- | --- | --- | --- | --- | --- |
| I01 | `POST /api/v1/registrations/email` | Bootstrap, B3 conditional | — | `email,displayName,password,termsAccepted,privacyAcknowledged,termsVersion,privacyVersion` | 202 pending attempt/continuation |
| I03 | `POST /api/v1/registrations/{attemptId}/verification-requests` | Bootstrap, B3 conditional | — | `flowSecret` | 202 generic accepted |
| I04 | `POST /api/v1/registrations/{attemptId}/email-verifications` | Bootstrap, B3 conditional | — | `flowSecret,code` | 200 verification result |
| I05 | `POST /api/v1/registrations/{attemptId}/completion` | Bootstrap, B3 conditional | — | `flowSecret,termsVersion,privacyVersion,termsAccepted,privacyAcknowledged` | 201 `accountId`; no login |
| I10 | `POST /api/v1/sessions` | Bootstrap, B3 conditional | — | `email,password,rememberMe` | 201 Backend token, session ID, absolute expiry |
| I11 | `GET /api/v1/me/session` | Bootstrap, B3 conditional | A | — | 200 Account status, absolute/idle deadlines, active Environment/context |
| I12 | `DELETE /api/v1/me/session` | Bootstrap, B3 conditional | A | — | 204 empty body; current session revoked |
| I13 | `DELETE /api/v1/me/sessions` | Bootstrap, B3 conditional | A | — | 204 empty body; all sessions revoked |
| E01 | `GET /api/v1/me/environments` | Local learning | A | — | 200 owned `EnvironmentSummary[]` with Progress |
| E02 | `POST /api/v1/me/environments` | Local learning | A,K | `language,goal,confirmedLearningZone` (zone on first creation) | 201 Environment summary; same-key replay reconciles |
| E03 | `PUT /api/v1/me/active-environment` | Local learning | A | `environmentId,expectedContextVersion` | 200 new `environmentId,contextVersion` |
| E04 | `PATCH /api/v1/me/environments/{environmentId}/goal` | Local learning | A,M `"goal-N"` | `goal` ∈ 5/10/20 | 200 current/pending Goal; `ETag: "goal-M"` |
| L01 | `GET /api/v1/environments/{environmentId}/vocabulary` | Local learning, seeded items | A,X | optional `q,sort,limit,cursor,collectionId,status,reviewDue` | 200 `VocabularyPage` |
| L02 | `GET /api/v1/environments/{environmentId}/collections` | Local learning | A,X | no cursor (bounded 50 Collections) | 200 page envelope |
| L03 | `POST /api/v1/environments/{environmentId}/collections` | Local learning | A,X | `name` | 201 Collection ID/name/version/count |
| L04 | `PATCH /api/v1/collections/{collectionId}` | Local learning | A,X,M `"collection-N"` | `name` | 200 updated Collection |
| L05 | `POST /api/v1/environments/{environmentId}/collection-memberships` | Local learning | A,X | `pairs:[{collectionId,itemId,expectedVersion}]` | 200 accepted pairs + updated Collections |
| L06 | `DELETE /api/v1/collections/{collectionId}/items/{itemId}` | Local learning | A,X,M `"collection-N"` | — | 204 empty body |
| V06 | `GET /api/v1/vocabulary-items/{itemId}` | Local learning, seeded items | A,X | — | 200 item/content/Progress; `ETag: "vocabulary-N"` |
| V07 | `PATCH /api/v1/vocabulary-items/{itemId}` | Local learning, seeded items | A,X,M `"vocabulary-N"` | supplied text/reading fields; `duplicateReview` if required | 200 updated item/content version; new ETag |
| S01 | `POST /api/v1/environments/{environmentId}/study-sessions` | Local learning, Flashcard; **D8 conditional synthetic Quiz overlay above** | A,X,K | `mode:"FLASHCARD"` or D8 `"QUIZ"`, `sourceKind:"ALL"` or `"COLLECTION"`, optional `collectionId` | 201 Study session/questions |
| S02 | `GET /api/v1/study-sessions/{studySessionId}` | Local learning | A,X | — | 200 own original-context session/questions |
| S02a | `POST /api/v1/study-sessions/{studySessionId}/questions/{questionId}/reveal` | Local learning | A,X | `expectedVersion` | 200 exact revealed Flashcard |
| S03 | `PUT /api/v1/study-sessions/{studySessionId}/questions/{questionId}/assessment` | Local learning, Flashcard; **D8 conditional synthetic Quiz overlay above** | A,X | Flashcard `rating,expectedVersion`; Quiz `optionId,expectedVersion` | 200 accepted result/Progress; idempotent assessment identity |
| S04 | `POST /api/v1/study-sessions/{studySessionId}/pause` | Local learning | A,X | `expectedVersion` | 200 paused session/count |
| S05 | `POST /api/v1/study-sessions/{studySessionId}/completion` | Local learning | A,X | `expectedVersion` | 200 completed session/count |
| S06 | `DELETE /api/v1/study-sessions/{studySessionId}` | Local learning | A,X,M `"study-N"` | — | 204 empty body |
| S07 | `GET /api/v1/environments/{environmentId}/practice-history` | Local learning | A,X | optional `cursor,limit,fromDayOrdinal,toDayOrdinal` | 200 signed-cursor page of accepted/redacted history |
| P01 | `GET /api/v1/environments/{environmentId}/progress/overview` | Local learning | A,X | — | 200 exact Environment/day/Goal/XP/Streak/due counts |
| P02 | `GET /api/v1/environments/{environmentId}/progress/statistics` | Local learning | A,X | `range` is `day`, `week` or `overall` | 200 period statistics |
<!-- C7.2 local contract rows end -->

**Limits of this selection:** D8 separately authorizes a conditional synthetic-data-only local Quiz mode on S01/S02/S03/S05; multilingual distractor quality and production remain Pending. Study's `POST /study-sessions/{id}/resume` exists locally but is outside B6 and this handoff until its method/status contract is approved. V06/V07 require owned seeded items; arbitrary-photo creation remains a fixture-only workflow. E01 is an approved array response despite the B6 general page convention. P04/P05 have internal calendar logic but no HTTP route.

## Synthetic request/response examples

Use generated UUIDs, versions and dates from the server. Values below illustrate the fields a client must carry between calls; no example is a credential or a public production URL.

```http
POST /api/v1/me/environments
Authorization: Bearer <local-session>
Idempotency-Key: <new-intent-key>
Content-Type: application/json

{"language":"EN","goal":10,"confirmedLearningZone":"Asia/Ho_Chi_Minh"}
```

```json
{"id":"11111111-1111-4111-8111-111111111111","version":1,"environmentEtag":"\"environment-1\"","language":"EN","active":true,"currentGoal":10,"pendingGoal":null,"pendingFromOrdinal":null,"goalVersion":1,"goalEtag":"\"goal-1\""}
```

I11 returns the active Environment ID and its context generation after E02/E03. `idleExpiresAt` is derived from the current session's last accepted activity and idle interval; the Backend is authoritative if a concurrent revocation or expiry occurs.

```json
{"accountId":"22222222-2222-4222-8222-222222222222","sessionId":"33333333-3333-4333-8333-333333333333","status":"ACTIVE","absoluteExpiresAt":"2026-12-26T12:00:00.000Z","idleExpiresAt":"2026-12-20T12:00:00.000Z","activeEnvironmentId":"11111111-1111-4111-8111-111111111111","contextVersion":"1"}
```

For a seeded Flashcard item, S01 accepts `{ "mode":"FLASHCARD", "sourceKind":"ALL" }` with A/X/K. S02 returns a front without the back; S02a accepts the question's current `expectedVersion` and returns the revealed question; S03 accepts `{ "rating":"REMEMBERED", "expectedVersion":1 }` for the initial assessment of this fixture and returns `assessmentId`, the original logical day/order, effective result and Progress. Later requests must use the current version returned by the server. Reuse the same assessment identity on a permitted replacement; never calculate XP or Goal in Flutter. L01/S07 use their returned `nextCursor` only with the same Account, Environment/context, filter and sort.

```http
POST /api/v1/environments/11111111-1111-4111-8111-111111111111/study-sessions
Authorization: Bearer <local-session>
X-Environment-Context-Version: 1
Idempotency-Key: <new-study-intent-key>
Content-Type: application/json

{"mode":"FLASHCARD","sourceKind":"ALL"}
```

```json
{"id":"44444444-4444-4444-8444-444444444444","environmentId":"11111111-1111-4111-8111-111111111111","mode":"FLASHCARD","sourceKind":"ALL","sourceCollectionId":null,"status":"ACTIVE","version":1,"questions":[{"id":"55555555-5555-4555-8555-555555555555","itemId":"66666666-6666-4666-8666-666666666666","sequence":1,"front":"cup","revealed":false,"version":1,"status":"FROZEN"}]}
```

```json
{"items":[{"id":"66666666-6666-4666-8666-666666666666","environmentId":"11111111-1111-4111-8111-111111111111","term":"cup","readingText":null,"readingKind":null,"meaningVi":"cốc","exampleTarget":"This is a cup.","exampleVi":"Đây là một cái cốc.","savedAt":"2026-12-19T12:00:00.000Z","contentVersion":1,"materialVersion":1,"status":"NOT_STUDIED","reviewDue":false}],"nextCursor":null,"hasMore":false}
```

## Error mapping and remaining contract gates

Failures use `application/problem+json` with `{type,title,status,detail,code,correlationId,retry}`. The client keys on `code` and status, not English `detail`. 412 now has `Precondition Failed`, 428 `Precondition Required`, and 422 `Unprocessable Content` instead of a misleading server-error title. Representative handling:

```json
{"type":"about:blank","title":"Precondition Failed","status":412,"detail":"Precondition Failed","code":"VERSION_CONFLICT","correlationId":"77777777-7777-4777-8777-777777777777","retry":"none"}
```

| Status/code | Local client action |
| --- | --- |
| `400 VALIDATION`, `CONTEXT_VERSION_REQUIRED`, `GOAL_VERSION_REQUIRED`, `HISTORY_QUERY_INVALID` | Correct request; never guess a missing version. |
| `401 UNAUTHENTICATED` or `SESSION_EXPIRED` | Clear private state; acquire a valid Backend session through the approved local bootstrap path. |
| `404 ENVIRONMENT_UNAVAILABLE`, `ITEM_UNAVAILABLE`, `COLLECTION_UNAVAILABLE` | Remove stale resource references from the current screen; do not disclose foreign ownership. |
| `409 CONTEXT_CONFLICT`, `CONTEXT_INVALIDATED`, `DUPLICATE_REVIEW_REQUIRED`, `IDEMPOTENCY_KEY_REUSE` | Re-read the original scoped resource; ask before a new intent. |
| `412 VERSION_CONFLICT` | Re-read the same resource and use its current ETag; no silent overwrite. |
| `428 VERSION_REQUIRED` | Send the required strong precondition. |
| `422 QUERY_TOO_BROAD` or `SOURCE_TOO_BROAD` | Narrow the query or source; no automatic retry. |
| `429 RATE_LIMITED`, `503 DEPENDENCY_UNAVAILABLE` | Show a bounded retry affordance only where the operation is safe to repeat. |

The 24 other B6 HTTP routes remain outside this local handoff: I14; E05; C01–C05; V01–V05/V08–V10; L07; U13a/U13b/U14; M01/M03/M06; N01/N02. They retain separate reauthentication, synthetic deletion, fixture, policy, private-projection or delivery gates in the [matrix](PHASE_C7_1_API_COVERAGE_MATRIX.md). Public Community/Moderation, Notification Inbox/Push, Account Deletion HTTP and P04/P05 have **no** ready HTTP interface. C4.2D/real AI, production TTS and media/provider deletion remain Deferred/Blocked by their existing decisions. No route is Production Verified.

## Contract reconciliation

The [local contract checker](../../BE/be-db/scripts/check-local-api-contract.cjs) now compares the 30 rows above against B6 method/path, Nest controller decorators and the [C7.3 OpenAPI artifact](PHASE_C7_3_LOCAL_OPENAPI.json). HTTP E2E validates representative live responses against its schemas. The artifact is scoped to these 30 operations and does not prove every DTO variant or authorize a generated client for gated operations. E02 still omits B6's `Location` header because no resource-specific GET URI is approved; use E01/I11 reconciliation locally and keep the URI/waiver decision open. Study resume remains outside B6 and the artifact. [C7.3 evidence](PHASE_C7_3_CROSS_MODULE_CONTRACT_COMPLETION.md) records the checks and remaining gates.

**D9A local overlay (2026-12-20):** Owner approval adds exactly V09 `GET /api/v1/pronunciations` and V10 `POST /api/v1/pronunciation-requests` for local fixture use, bringing the scoped ceiling to 42 operations after the D7 ten-route overlay. The original C7.2 30-route list and historical exclusion counts below remain unchanged as evidence of that gate. The guarded `GET /api/v1/pronunciations/audio` is a version-bound playback helper, not a new B6 business operation. See [D9A OpenAPI](PHASE_D9A_LOCAL_OPENAPI_OVERLAY.json) and [evidence](PHASE_D9A_PRONUNCIATION_FIXTURE_INTEGRATION.md). No Cloud TTS or production rights are implied.
