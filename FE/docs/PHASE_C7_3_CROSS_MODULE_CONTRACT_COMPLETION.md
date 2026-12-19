# C7.3 — Cross-module Integration & Contract Completion

**Checked:** 2026-12-19. **Verdict:** Scoped Local Verified for the selected Phase D local interface and fixture-backed cross-module path; Owner review pending. C7.4 and Phase D have not begun. The [C7.1 coverage matrix](PHASE_C7_1_API_COVERAGE_MATRIX.md) remains the 107-operation inventory; [C7.2 handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) remains the approved selection of 22 learning routes and eight B3-conditional Identity bootstrap routes. The other 24 matching HTTP routes are not handed off. No operation is Production Verified.

## Contract drift disposition

| Item | Source-backed finding and C7.3 disposition | Gate |
| --- | --- | --- |
| E02 `Location` | The existing 201 body returns the Environment ID, E01 can reconcile it, and same-key replay returns the original result. B6 requests a `Location` header, but has no resource-specific GET URI. A collection URI would misidentify the created resource. No invented URL or route was added. | **Open:** Owner approval of a resource/status URI or explicit B6 waiver before a generated client relies on `Location`. The local handoff documents reconciliation through E01/I11. |
| Study resume | A guarded local `POST /study-sessions/{id}/resume` helper exists outside the 107 B6 operations. Its method, status and DTO are not an approved B6 contract. | **Conditional:** excluded from the 30-operation OpenAPI and Phase D handoff until B6 approves it. S02/S04/S05 remain the selected contract. |
| M01 private Profile | The current projection is narrower than B6's policy, current email-change and accepted/pending Avatar fields; the latter depend on B3/B8 and media policy. | **Conditional:** M01 stays among the 24 excluded routes. Do not present the partial shape as the approved Profile contract. |
| P04 calendar read | `LearningCalendarService.currentDay()` can open/write a day, while B6 P04 requires an account-zone, pending-transition, read-only calendar projection. | **Blocked:** no HTTP route or read-only DTO added. An HTTP GET must not cause this write. |
| P05 timezone change | Internal `changeTimezone` returns a narrower learning-day state than the B6 calendar/version response. Full concurrency and projection semantics are not represented at HTTP. | **Blocked:** no HTTP route or guessed response added. |

These decisions preserve the B6 catalog and B8 gates. E02's missing `Location` is a known **local contract exception**, not a claim of exact B6 conformance. No operation was opened to increase coverage.

## Selected OpenAPI artifact and tooling

[C7.3 local OpenAPI 3.0.3](PHASE_C7_3_LOCAL_OPENAPI.json) covers exactly the 30 selected operations on 25 paths: 22 learning routes and eight conditional Identity bootstrap routes. It describes bearer opaque-session auth, required context/idempotency/ETag headers, path and query parameters, JSON request and success schemas, no-body 204 results, shared `application/problem+json` errors, E01's array response and Flashcard-only S01. The [source generator](../../BE/be-db/scripts/generate-local-openapi.cjs) derives the selected IDs/methods/paths/header markers from the handoff table and checks that the artifact is current. The [contract checker](../../BE/be-db/scripts/check-local-api-contract.cjs) compares all 30 B6 signatures, registered controller decorators and OpenAPI operations; it rejects extra operations, missing parameters/security/problem schemas, stale references and wrong selected statuses, and compiles every component schema with Ajv. `npm run contract:local` passed **30/30**. No runtime route changed and no migration was created.

Official [Nest OpenAPI documentation](https://docs.nestjs.com/openapi/introduction) describes `@nestjs/swagger`; it is not installed here, and the current response interfaces do not provide complete decorator metadata for the selected scope. A manually maintained, checked artifact avoids accidentally publishing gated routes while preserving the accepted controller architecture. [OpenAPI 3.0.3](https://spec.openapis.org/oas/v3.0.3.html) is the artifact format. `ajv` is a local development dependency; E2E compiles the selected success schemas and validates actual I11/E02/L01/L02/V06/V07/S01/S03/S07/P01/P02 response samples. This is a selected sample check, **not** exhaustive proof for every field, error code, request variant or generated Flutter client. The [handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) supplies request/response examples and client error actions. E02's `Location` exception remains visible there.

**TDD:** before the artifact, the expanded checker failed with `Local OpenAPI artifact missing`. It next rejected five missing `If-Match` parameters; correcting the header-marker parsing made 30/30 pass. In the live E2E flow, schema validation caught no response mismatch. An initial E2E run timed out while compiling validators inside the test body; moving compilation to suite initialization restored the test without extending its timeout.

## Fixture-backed cross-module verification

The PostgreSQL HTTP E2E exercises a valid opaque session, E02 creation, Camera fixture detection and candidate selection, Vocabulary draft/generation/save, Library browse, Flashcard start/reveal/assessment, and Progress overview/statistics. It compares accepted assessment XP with P01 and validates representative responses against the OpenAPI artifact. After switching to a second Environment, a write with the original context is rejected with 409 `CONTEXT_INVALIDATED`; returning to the first Environment yields no stale Collection mutation. Existing integration and E2E coverage also exercises ownership, idempotent replay, version conflicts, session revocation, deletion/rollback and late worker invalidation. This is synthetic local data and fixture AI; it does not establish real detection quality, production security, or all cross-module permutations.

During the full E2E run, the existing E05 media cleanup scenario failed **25/26** with `ENOENT` on a local Camera fixture file. A focused run reproduced the same failure **0/1**. The fixture created a Camera request already in terminal `INVALIDATED` state, which makes it eligible for the background Camera cleanup loop before E05's own media-worker assertions. Changing that fixture to a retained `FAILED` request with a local failure code lets E05 own the cleanup path under test. The final fixture passed focused E05 **1/1** and full E2E **26/26**. An intermediate live-state fixture also passed **3/3** sequential focused repeats; those repeats do not apply to the final fixture. This is a test-fixture correction, not evidence that historical Camera 71/72, 22/23 or 25/26 empty-candidate failures are resolved. Their causes remain unproven beyond the separately reproduced overlapping `tick()` defect in [C7.2](PHASE_C7_2_LOCAL_API_CAMERA_DIAGNOSIS.md).

## Final local checks

| Check | Observed result |
| --- | --- |
| Prisma validate; schema diff from configured datasource | PASS; no difference, no migration |
| Build; lint | PASS; PASS |
| OpenAPI artifact freshness; local contract checker | PASS 30/30 |
| Unit | 67/67, 24 suites |
| PostgreSQL integration | 150/150, 17 suites; run before HTTP E2E |
| HTTP E2E | 26/26, two suites, after the focused RED–GREEN correction |

## Security and Final Backend Quality Gate handoff

**Before Phase D local integration:** use only the 22 learning routes with an already valid Backend session and seeded/fixture data; use the eight Identity routes only in the documented B3-conditional bootstrap lane. Preserve opaque token storage, exact Environment/context/version, idempotency and 401/409/412 handling in the Flutter integration design. Resolve the E02 `Location` client-generation decision and do not silently use the extra resume helper or M01/P04/P05. Keep public Community, moderation staff, deletion, Notification delivery and Camera/Vocabulary generation outside this handoff.

**Before Manual Verification:** approve B3 client credential/session carrier and privacy flows; complete relevant B8 Community Rules, media, staff authority, notification/device, lifecycle and deletion gates; run cross-device and manual user flows with approved data. No authorization bypass is acceptable.

**Before production:** clear the B3/B8 gates and production configuration, verify real AI/TTS/Push/provider and backup deletion separately, establish media/retention operations and observability, and reproduce historical Camera anomalies if they recur with bounded state evidence. C7.4 should assess these as a Final Backend Quality Gate, not infer readiness from the 26/26 local E2E run.

No Cloud AI/FCM/service call, billing change, Flutter edit, stage, commit or push was made in C7.3. Gemini pilot remains off/false and CameraModule uses the fixture adapter. Git index was unchanged.
