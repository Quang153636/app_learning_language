# C7.2 — Local API Contract Finalization & Camera Bug Diagnosis

**Checked:** 2026-12-19. **Verdict:** Scoped Local Verified for the selected contract and reproduced Camera overlap defect; Owner review pending. C7.3 and Phase D have not begun. [C7.1 audit](PHASE_C7_1_BACKEND_COVERAGE_READINESS_AUDIT.md) remains the 107-operation baseline; [updated matrix](PHASE_C7_1_API_COVERAGE_MATRIX.md) and [Phase D local handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) provide the operation-level result. All production claims, B3/B8, Manual Verification, real AI/TTS/Push and deletion/provider obligations remain open.

## Contract decision and source cross-check

The 54 matching B6 HTTP routes are partitioned for this handoff: **22 learning routes** are eligible for controlled Flutter local integration using a valid Backend opaque session and synthetic/seeded data; **8 Identity routes** are a B3/B8-conditional dev/test bootstrap; **24 HTTP routes** remain outside the handoff because of fixture, deletion, policy, moderation, delivery, profile projection or reauthentication gates. The catalog still has **107 operations: 54 HTTP, 27 internal-only, 26 absent; 0 Production Verified**. No internal interface was promoted to an HTTP operation. A new static checker matches the 30 selected ID/method/path pairs against the B6 catalog and Nest decorators: **30/30 PASS**. It does not substitute for live authorization/DTO tests or a formal OpenAPI schema.

| Finding | C7.2 disposition |
| --- | --- |
| I11 previously omitted Account status and absolute/idle session deadlines required by B6 `SessionContext`. | HTTP RED then GREEN: the response now projects `status`, `absoluteExpiresAt`, `idleExpiresAt`, Account/session IDs and active Environment/context from the exact guarded session. Source also rechecks revocation at projection time; that narrow race is not separately stress-tested. B3 secure Flutter carrier remains conditional. |
| `ProblemFilter` rendered 412/428/422 as `Internal Server Error` despite the correct HTTP status and sometimes a correct application code. | 428 and I11 HTTP RED; 422 unit RED; 412/428/422 now use `Precondition Failed`, `Precondition Required`, `Unprocessable Content`. Stable `AuthHttpError` codes are preserved. E2E asserts 412 and 428 bodies; unit asserts 422. |
| B6 general list page convention versus E01; E02 201 Location; Study resume helper; M01 private projection; P04/P05 HTTP. | E01 explicitly specifies `EnvironmentSummary[]` in its approved B6 row, so no response change. E02 returns an ID and supports idempotent replay/E01 reconciliation but lacks a resource-specific `Location`; its exact status URL remains a contract decision before generated client use. Resume is an extra guarded route outside B6 and outside the handoff. M01 remains partial; P04/P05 remain internal. No route was opened to mask a gate. |
| S01 supports a Quiz branch in source; C3 quality evidence does not approve broad multilingual Quiz. | Handoff limits the local client to `mode=FLASHCARD`; Quiz awaits separate quality/readiness evidence. V06/V07 require seeded owned items; arbitrary-camera vocabulary remains fixture-only. |

The handoff maps body/query DTOs, opaque session, context/version headers, idempotency, cursor scope, HTTP status and problem codes. It uses source-backed examples rather than ORM rows. E01/E02/E03/E04, L01–L06, S01/S02/S02a/S03–S07, P01/P02 and V06/V07 are the 22 learning operations. I01/I03–I05/I10–I13 are the eight conditional bootstrap operations. The 24 excluded HTTP routes are enumerated in the handoff; all other internal/absent rows remain in the matrix.

## Camera diagnosis: feedback loop and cause boundary

Historical observations remain unchanged: [C5.1](PHASE_C5_1_PROFILE_SETTINGS_FOUNDATION.md) recorded **71/72 integration** while integration and E2E shared one test DB concurrently, then isolated **72/72**; [C6.2](PHASE_C6_2_NOTIFICATION_SCHEDULING_DURABLE_JOBS.md) recorded **22/23 E2E** with Camera HTTP 200 but zero candidates, then passing reruns; [C6.5D](PHASE_C6_5D_ACCOUNT_DELETION.md) recorded **25/26 E2E** with the same empty-candidate symptom, then passing reruns. None of those old runs had a worker trace proving a single historical cause.

The new PostgreSQL integration test constructs a committed Camera job, holds a fixture detector while one `CameraWorker.tick()` is active, then calls `tick()` again as an explicit caller. It asserts that the second call remains pending until detection is committed. Before the fix it failed deterministically with `Expected false, Received true`: the second call had returned while the first was still processing. This is the exact observation gap in the HTTP tests, which call `await tick()` and then read candidates. The existing one-second background timer makes that overlap possible. After the fix, overlapping callers receive the same active cycle Promise; job claim remains single and no retry, sleep, timeout increase or provider behavior changed.

**Confirmed:** `tick()` could report completion without waiting for an in-flight cycle; a controlled test reproduced it against PostgreSQL and fixture detection. **Source-supported but unproven for old traces:** this could explain the empty-candidate E2E runs, since both call explicit ticks under a timer. **Unresolved for 71/72:** shared-DB concurrent suites and competing workers were present; the old test expected `OUTCOME_UNKNOWN` but saw `PROCESSING`. No retained trace separates DB contention from worker overlap for that run. In the new deterministic repro, the job was already committed, the fixture detector was deliberately held and the assertion failed before a test timeout; transaction visibility, fixture digest and test timeout did not cause *that* failure. A future recurrence requires capturing request/job status, claim owner and tick overlap at the failure point, without logging image or provider payload.

| RED–GREEN check | Before fix | After fix |
| --- | --- | --- |
| `npm run test:int -- --runTestsByPath test/camera.int-spec.ts -t 'waits for an in-flight detection'` | 0/1; overlapping tick settled early | 1/1; waits for committed result |
| `npm run test:e2e -- --runInBand -t 'keeps Profile revision\|creates, resolves and revokes'` | 0/2; I11 fields absent and 428 title misleading | 2/2; I11 fields and 412/428 title checked |
| `npm test -- --runInBand --runTestsByPath src/platform/http/problem.filter.spec.ts` | 0/1; 422 title misleading | 1/1; safe 422 problem |

After the worker fix, the **entire 10-test Camera integration file passed in 10/10 sequential runs**. The two Camera C01 and Camera→V01 HTTP scenarios passed in **8/8 sequential runs**. These runs establish repeatability in the local setup; they do not erase the 71/72, 22/23 or 25/26 observations or prove absence of all intermittent causes.

## Final verification and controls

| Check | Result |
| --- | --- |
| Static selected contract | 30/30 B6 and Nest signatures match |
| Prisma validate | PASS |
| Dev and test schema diff | No difference detected; no migration needed or created |
| Build / lint | PASS / PASS |
| Unit | **67/67**, 24 suites |
| PostgreSQL integration | **150/150**, 17 suites, run before E2E |
| HTTP E2E | **26/26**, 2 suites |
| Camera repeat | 10/10 whole Camera integration runs; 8/8 selected HTTP runs |

All tests used fixtures/local PostgreSQL. CameraModule still binds `FixtureObjectDetectionAdapter`; the local `.env` parser check found `GEMINI_PILOT_MODE=off` and `GEMINI_PILOT_OWNER_APPROVED=false` without printing the API key. No Gemini/FCM/Cloud call, billing change, Flutter edit, migration, stage, commit or push occurred. Git index remained unchanged.

## C7.3 handoff and Owner gate

1. Exercise the selected Account→Environment→seeded Vocabulary→Flashcard→Progress path across session/context changes, deletion and late worker results using the current module interfaces. Keep Quiz, arbitrary images and Cloud adapters out of scope until their existing gates pass.
2. Close or explicitly approve remaining local contract drift: E02 reconciliation/`Location`, Study resume's B6 status, the full M01 projection, P04/P05 HTTP, and a formal OpenAPI schema with response/error examples for the *selected* Phase D subset. Do not infer readiness from a decorator alone.
3. Add targeted failure observability for Camera job/tick state if another intermittent failure appears; rerun DB suites sequentially. Keep the historical three failures visible in the Final Quality Gate register.
4. Maintain B3/B8/Manual Verification, Community Rules, staff authority, Notification delivery, Account Deletion HTTP, media/provider retention and real AI/TTS as separate gates. A production-ready Backend or MVP is not claimed.

**Owner review gate:** accept or revise the 22-route learning handoff, eight conditional Identity bootstrap routes and C7.3 priorities. C7.3 and Phase D have not started.
