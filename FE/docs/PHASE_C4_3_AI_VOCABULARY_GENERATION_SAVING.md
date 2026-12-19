# C4.3 — AI Vocabulary Generation & Saving (V01–V05)

**Checked:** 2026-12-19. **Verdict:** Owner Accepted — Scoped Local Verified. This slice uses only declared development/test fixtures. No Cloud AI request, Gemini runtime integration, billing, paid fallback or Flutter source change occurred. C4.2D, Real AI Smoke Test, Gemini Runtime Integration and Detection Quality Verification remain **Owner-approved Deferred**; the C4.2B one-attempt `OUTCOME_UNKNOWN` evidence and its acceptance obligations are unchanged. C4.1 Manual Verification remains Pending.

## Implemented flow and boundaries

| Step | Local behavior and accepted seam |
| --- | --- |
| Camera → Select | Camera still owns oriented temporary image, detection candidate and original session/context checks. Vocabulary asks Camera for the exact selected candidate; arbitrary IDs and unselected objects are rejected. CameraModule still binds the fixture detector. |
| V01 Generate | One draft identity per account + source request + selected candidate. A durable `VOCABULARY_GENERATE` job records intent; the worker reads the oriented image via Camera, sends only that selected source to `VocabularyGenerationPort`, validates EN/ZH/JA/KO content, then rechecks context and selection before committing. Default fixture map is empty, so undeclared input fails safely. No automatic retry occurs. A stale running job becomes `OUTCOME_UNKNOWN` and blocks regeneration pending reconciliation. |
| V02 Review | The response exposes immutable source request/candidate/label/normalized box, current draft version/content, and same-environment duplicate candidates with versions. The draft stores text and minimal provenance, not raw image. READY text can outlive Camera media cleanup while original session and active Environment/context remain valid. |
| V03 Edit / V04 Regenerate | V03 CAS checks `expectedVersion`, revalidates content and clears old reading/audio and part of speech on a headword change. A ZH headword correction needs valid replacement Pinyin in the same patch. V04 keeps the same source and draft identity, requires a live image, and supersedes the prior completed generation. Neither route can change language, Environment or source object. |
| V05 Save → Library | Exact draft version and source refs, a fresh duplicate review, idempotency key and owned same-environment Collections are checked. A PostgreSQL advisory lock serializes same-term decisions; a second same-term save must review the new candidate. One transaction writes the item (or explicitly links the reviewed existing item), memberships through a Library-owned transaction seam, draft state and receipt. The same key replays one item. No Goal/XP credit, photo copy or image TTL extension is made. |

The shared four-language content validator requires nonblank term/meaning/examples, a target-script shape and language-matched reading shape; ZH Pinyin now requires explicit tone notation. These checks do not establish translation, pronunciation or semantic quality.

The C4.3 migration adds `vocabulary_draft` with immutable source/context fields and a unique account/request/candidate identity, plus nullable `vocabulary_item.source_draft_id` for saved provenance. It does not alter existing item rows or Camera media retention. `LibrarySaveService` is the narrow Library-owned writer invoked with the V05 transaction; Vocabulary does not query Collection tables directly. See the [B6 implementation overlay](PHASE_B6_API_CONTRACTS.md#c43-local-v01v05-implementation-overlay-2026-12-19).

## RED–GREEN and regression evidence

| Seam | RED observation | GREEN observation |
| --- | --- | --- |
| Draft policy unit | New test could not import `draft-policy`; then optional DTO fields erased generated term/examples and the regression assertion failed. | Exact duplicate snapshot, headword reading/audio invalidation and undefined optional-field handling pass. |
| PostgreSQL transaction | First V05 save failed the existing `operation_receipt_status_check` because `DONE` was not an allowed receipt status. | `ACCEPTED` receipt, one saved item, atomic membership, same-key replay, missing Collection rollback, Camera cleanup independence, context/session checks, unknown-outcome stop and concurrent same-term review pass. Test fixture setup was corrected to meet existing session/active-selection checks. |
| HTTP E2E | New controllers initially lacked the Identity guard dependency; PATCH then exposed the undefined DTO merge bug. A later full run passed all assertions but the existing 5-second `afterAll` fixture cleanup limit timed out under slower local PostgreSQL execution. | Authenticated Camera → selection → V01/V02/V03/V05 → Library path passes, including unauthenticated and fabricated-candidate rejection and replay status. The test-only cleanup hook has a 60-second cap; the final full suite passes. |

**Final automated checks:** `npx prisma validate` PASS; two migrations deployed to the existing dev/test PostgreSQL instances on ports 55432/55433 without deleting data; Prisma database-to-schema diff reports **no difference** for both; `npm run build` PASS; `npm run lint` PASS; unit **56/56 PASS**; real PostgreSQL integration **60/60 PASS**; HTTP E2E **20/20 PASS**. The new local tests use fixture ports only. Automated tests do not invoke Gemini or any Cloud AI API. Manual verification is Pending.

## Limits after owner acceptance

- This proves the local fixture transaction and HTTP path. It does **not** verify real AI output, Gemini connectivity, detection quality, production latency, production provider terms or real-device Flutter behavior.
- Draft text retention is independent from the fixed Camera image lifecycle. The broader D04/B8 retention and physical cleanup policy remains an existing release obligation; this slice does not declare that gate complete.
- The default fixture port has no content for arbitrary images. A real provider binding requires the separately deferred C4.2D/real AI verification and new Owner authorization before the related feature can open to users.
- Owner acceptance applies only to this scoped local fixture result. Do not mark the deferred C4.2 obligations, Detection Quality or Manual Verification Pass from these fixture tests.
