# Phase C4.1 — Camera & AI Backend Foundation

**Status (2026-12-17, Asia/Saigon):** Owner Accepted (Scoped Local Verified); Manual Verification Pending. C4.1 is a local foundation increment, not Cloud AI integration, AI quality verification, Flutter Camera integration or production readiness. C3 Quiz/S01–S07/P01/P02 and E01/L01 are Scoped Owner Accepted with Manual Verification Pending; C3 remains In Progress. C0/C1 remain Completed — Owner Accepted (Local Verified). B3, CG-C-AUTH-01, D07 and D04/B8 remain open.

## Readiness and operation coverage

Real Backend-owned opaque sessions, Account ownership, active Learning Environment/context checks, PostgreSQL dev/test, Prisma migration and durable-job storage allow local C4.1. B7 Free-tier Development Scope permits only explicit dev/test fixtures without Cloud AI calls. External deployment and real-user image processing remain blocked by provider/privacy fit, operational storage/cleanup and Phase E device evidence. The Backend remains loopback-only.

| B6 operation | C4.1 behavior | Verification and limit |
| --- | --- | --- |
| C01 submit | Guarded multipart still, deliberate Cloud-purpose field, original Account/session/Environment/context and idempotency receipt; JPEG/PNG development envelope, 8 MiB upload cap, 24 MP decoder cap, oriented/metadata-stripped JPEG in private local temp storage. Durable detection intent commits with request and receipt. | Real-session HTTP E2E, PostgreSQL concurrent receipt and invalid input tests. Numeric limits are development settings; B7/Phase E must validate device/provider fit. An HTTP field cannot prove in-app capture or that Flutter showed the notice. |
| C02 status | Owner/original-session/current-context guarded status, server version, use deadline, oriented dimensions and validated candidate IDs/boxes; no private key, raw image or provider output. | Real-session HTTP E2E and PostgreSQL integration. No image retrieval route. |
| C03 retry | Requires known `FAILED` outcome, expected version and live image; reuses fixed 60-minute clock and creates one new durable generation. `OUTCOME_UNKNOWN` blocks blind retry. | PostgreSQL integration. Paid-attempt reconciliation awaits C4.2. |
| C04 cancel | Expected-version guarded terminal state; selection cleared and media cleanup due immediately. | PostgreSQL integration and real-session HTTP E2E. |
| C05 select | Exact candidate ID in the live request, expected version and original session/context; explicit single selection or replacement, without automatic generation/save/progress. | Same-class two-instance PostgreSQL test and real-session HTTP E2E with synthetic fixture. V01–V05 remain incomplete. |

**Provider boundaries:** Camera owns `ObjectDetectionPort` and a validator requiring distinct instance keys, nonempty labels, oriented normalized boxes in `[0,1]` and explicit low/medium/high uncertainty. A nonlocalized label cannot become a candidate. Vocabulary owns a separate `VocabularyGenerationPort` with source candidate/box, language and original Account/session/Environment/context. Its fixture adapter validates EN/ZH/JA/KO text through Vocabulary's existing domain rule; no V01–V05 route calls it yet. Default fixture maps are empty: arbitrary uploads fail with `PROVIDER_UNAVAILABLE` instead of invented detections. DI factories reject fixtures outside development/test; current runtime configuration itself rejects production. No Cloud AI API or real user image is sent externally.

**Lifecycle:** C01 fixes `receivedAt`, `useExpiresAt=receivedAt+60m` and the absolute active-copy ceiling `receivedAt+2h`. A worker consumes durable intents, checks original session and exact active Environment before inference and before result acceptance, and stores selectable candidates atomically. It also scans live requests for revoked sessions or changed Environment context; such results become invalid and cleanup is due immediately. Cancel/no-result/invalidation makes cleanup due immediately; a still-active request expires at minute 60 and its local copy is removed. A stalled in-flight attempt becomes `FAILED/OUTCOME_UNKNOWN`, never an automatic repeat. Old unreferenced local files are swept. This demonstrates local active-copy behavior under a controlled clock; it does not prove provider/backup deletion or worker availability during process outage.

**Persistence and ownership:** C4 adds B5-aligned `camera_request`, `camera_media` and `detection_candidate`, using existing `durable_job` and `operation_receipt`. Three C4 migrations were applied: request/receipt seam; media/candidate split to match B5; FK-name alignment. Dev/test Prisma schema diff reports no difference. Camera owns request/media/candidate data and worker; Vocabulary owns generation contract and saved-item rules. No Flutter source changed.

## Verification

| Behavior | RED evidence | GREEN evidence | Classification |
| --- | --- | --- | --- |
| Image normalization and detection contract | Tests were written first; focused Jest failed at missing modules before assertions could execute. | Focused suites passed after implementation. | RED Not Verified; missing-module failure is not claimed as assertion-level RED. |
| Oversized multipart upload has a truthful public error | Focused guarded E2E expected `PAYLOAD_TOO_LARGE` but observed HTTP 413 with `INTERNAL_ERROR`. | The same focused E2E passed with HTTP 413/`PAYLOAD_TOO_LARGE` after the shared ProblemFilter mapping was corrected. | TDD Verified for this regression. |
| C01–C05 state, receipt, context, late result, 60-minute cleanup, provider failure and concurrency | Added after first service implementation; fixture setup (`active_environment_selection_check`) and Nest DI cycle failed and were corrected. | Focused Camera integration 8/8 and guarded Camera HTTP E2E 1/1. | Test-after / regression fixes. |
| Four-language generation fixture seam | Added after port implementation. | `generation.port.spec.ts` 4/4. | Test-after. |

Final checks: `prisma validate`, Client generation, migration deploy and schema diff on distinct dev/test PostgreSQL passed. `npm run build`, `npm run lint`, unit **33/33**, PostgreSQL integration **52/52**, HTTP E2E **19/19** passed after C4 changes. Manual Verification remains Pending. `git diff --check` is included in final handoff.

## Open obligations and C4.2 gate

- **V01–V05:** Selected-object provenance exists, but Vocabulary draft, generation acceptance, duplicate-safe save and audio are not implemented. No fake production provenance or automatic progress was added.
- **B7/D05/D06:** A suitable provider needs approved project/data use, verified free-tier terms and quota, multi-instance localization, EN/ZH/JA/KO vocabulary quality, uncertainty, latency and cost evidence. Real-user image transfer requires B8 processor/privacy approval; no billing or paid fallback is authorized.
- **B8/D04:** Local private storage and cleanup do not prove backup/provider erasure, process-outage deadlines, external object-storage access control, abuse limits or residual metadata retention. Complete before exposing real-user Camera or claiming deletion.
- **Phase E:** Flutter permission/capture/notice, Android/iOS orientation and overlay tap alignment, transport and 8 MiB/24 MP device fit require device verification. Figma preview data is not detection evidence.
- **C3 carry-forward:** D07 Quiz semantic quality, D04/B8 history retention, OpenAPI resume contract and large-dataset performance remain open.

**Handoff:** C4.1 stops at Camera foundation. Before C4.2 real-provider testing, owner must approve provider/project, image rights/notice, privacy/data-use terms, quota/no-billing configuration, evaluation protocol and credential handling. A controlled synthetic fixture gate can run earlier without external calls. Do not mark C4 or V01–V05 completed from this evidence.
