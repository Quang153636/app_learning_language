# Phase C4.2B — Gemini Detection Adapter & Free-tier Test Preparation

**Status (2026-12-17):** Adapter verified with mocked transport and fixtures; **Real AI Smoke Test Pending Owner Approval**. C4.2A is Owner Accepted for evaluation design; `gemini-3.8-flash` is the first **trial candidate**, not a production provider. No Cloud inference call, image transfer, account/key creation or billing activation occurred in C4.2B. [Official recheck](PHASE_C4_2B_GEMINI_SOURCE_CHECK.md), [evaluation design](PHASE_C4_2A_AI_PROVIDER_EVALUATION_DESIGN.md), [C4.1 evidence](PHASE_C4_CAMERA_AI_FOUNDATION.md), [B7 Free-tier policy](PHASE_B7_AI_ARCHITECTURE.md) and [B8 privacy gate](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md) govern the next step.

## Implemented seam and guards

- `GeminiObjectDetectionAdapter` implements Camera's existing `ObjectDetectionPort`. It uses the official `@google/genai` SDK `models.generateContent` path, pinned to `gemini-3.8-flash`, inline oriented JPEG and `responseMimeType: application/json` with JSON Schema. This supported SDK path is intentionally used instead of the newer Interactions API because `generateContent` documents an `AbortSignal` and explicit retry/continuation controls. No Files API upload or public URL is used. [SDK generateContent](https://googleapis.github.io/js-genai/release_docs/classes/models.Models.html), [config](https://googleapis.github.io/js-genai/release_docs/interfaces/types.GenerateContentConfig.html), [inline image](https://aistudio.google.com/docs/image-understanding#inline-image).
- Runtime parsing rejects absent/partial text, non-STOP finish, invalid JSON, extra fields, >30 objects, missing/empty labels, nonfinite/out-of-range/zero-area/reversed boxes and exact duplicate geometry even with different labels. It maps Google's `[ymin,xmin,ymax,xmax]` in 0–1000 to Camera's oriented normalized `xyxy`, then applies the existing `validateDetection` contract. Index-based private instance keys are unique per generation; CameraWorker still creates public UUID candidate identities. Same-label distinct instances remain distinct. All returned uncertainty is conservatively `HIGH`; no model score is treated as calibrated confidence. [Google box convention](https://aistudio.google.com/docs/image-understanding#object-detection).
- SDK automatic continuation is off and HTTP retry attempts are **one including the original call**. Each adapter instance permits at most six sent requests for smoke preparation. An already aborted request is stopped before send; an in-flight abort/timeout or ambiguous transport failure becomes `OUTCOME_UNKNOWN`, which Camera's C03 rejects for blind retry. HTTP 429 becomes `AI_QUOTA_EXHAUSTED` for a conservative stop; 400/401/403/404 become `AI_UNAVAILABLE`. Worker stores safe codes without raw provider error or response. Client-side abort does **not** prove provider-side cancellation or zero token use. [Retry option semantics](https://googleapis.github.io/js-genai/release_docs/interfaces/types.HttpRetryOptions.html), [abort warning](https://googleapis.github.io/js-genai/release_docs/interfaces/types.GenerateContentConfig.html).
- `createGeminiPilotAdapter` is **outside CameraModule**. The application's C01–C05 routes still inject the deterministic fixture adapter. The pilot factory rejects every environment except `development`, every mode except `smoke`, absent local key, and missing explicit owner/Free-tier/no-billing/quota attestations. Test mode cannot construct its live SDK path. These flags are local fail-closed controls, **not independent proof of Google's project billing tier**. No production/Flutter route can select Gemini through the current dependency injection graph.
- An isolated `npm run pilot:gemini:smoke -- --owner-approved-smoke` harness is prepared but **was not run**. It requires a six-entry local manifest, verifies rights attestations, SHA-256, oriented dimensions and a conservative owner-entered quota budget before constructing the first request. It creates a protected local `results.json` before the first send and refuses a second run while that file exists; one SDK request per image, no automatic retry. It records only normalized candidates, status and latency. The extra CLI flag is required after a **new** Owner Approval; adding this command does not grant approval.
- CameraService/Worker keep original Account/session/Environment/context/generation checks, late-result discard, 60-minute image-use clock and terminal/absolute local cleanup from C4.1. The existing local retention behavior does not establish Google's retention or deletion. Detection remains separate from Vocabulary Generation; no V01–V05 generation route was added.

## Pilot dataset manifest to prepare locally

Keep the six images and manifest under ignored `BE/be-db/.temp/gemini-smoke/` with access limited to the adult operator. Do not put images, image bytes, local paths containing personal data, or keys in Git, chat or logs. No image is downloaded or generated by this task.

| Slot | Required scene | Ground truth |
| --- | --- | --- |
| 1 | Easy, one ordinary object | One eligible physical instance and oriented box. |
| 2 | Easy, one object with a different size/viewpoint | One instance and oriented box. |
| 3 | Several different ordinary objects | Every eligible instance and box; part/whole policy recorded. |
| 4 | Two or more objects of the same type | Separate physical IDs and boxes. |
| 5 | One difficult condition: occlusion, blur, low light or clutter | Tag each condition actually present and each eligible instance. |
| 6 | No eligible object | Empty ground-truth instances; record why. |

Create `BE/be-db/.temp/gemini-smoke/manifest.json` with `{ "images": [six entries] }` and put the six files beside it. Required fields per entry: `imageId`, `fileName`, `sha256`, `sourceKind` (`synthetic` or `self-owned`), `creatorOrGenerator`, `rightsEvidence`, `evaluationUseAllowed`, `adultOperatorConfirmed`, `noPersonalDataConfirmed`, `noPeopleOrSensitiveAttributesConfirmed`, `orientedWidth`, `orientedHeight`, `conditionTags`, and `annotations`. Each annotation has a unique `instanceId`, `label`, `senseOrPartWholeNote`, `eligible`, and pixel `xywh` on the **full oriented image**. Confirm image hashes and rights before any pilot call; do not infer image rights from a dataset annotation license. A second annotator should review ambiguous or repeated-instance cases. An empty `annotations` array is valid for slot 6. Do not crop or resize in a way that changes box coordinates without recording the transform.

**Example structure only; no image or ground truth is claimed:**

```json
{
  "imageId": "smoke-01",
  "fileName": "smoke-01.jpg",
  "sha256": "<computed locally>",
  "sourceKind": "self-owned",
  "creatorOrGenerator": "<rights holder reference>",
  "rightsEvidence": "<local evidence reference>",
  "evaluationUseAllowed": true,
  "adultOperatorConfirmed": true,
  "noPersonalDataConfirmed": true,
  "noPeopleOrSensitiveAttributesConfirmed": true,
  "orientedWidth": 1000,
  "orientedHeight": 750,
  "conditionTags": ["easy", "single"],
  "annotations": [{ "instanceId": "object-1", "label": "<human label>", "senseOrPartWholeNote": "<note>", "eligible": true, "xywh": [100, 120, 300, 320] }]
}
```

After a separately approved six-image smoke succeeds technically, prepare **up to 30** disjoint exploratory images: proposed primary strata 6 easy single, 6 easy multi, 5 repeated same-class, 7 difficult and 6 no-eligible (30 total); difficult condition tags may overlap. The C4.2A **120/600** plan and its proposed acceptance thresholds remain long-term targets. Neither six nor thirty images can establish Detection Quality. Exploratory metrics are descriptive, with sample counts and failures visible.

## Metrics and zero-cost budget worksheet

For each attempted image, record local image ID/hash, model ID, request time, image dimensions, result category, candidate count, validation status, total and stage latency, and SDK-reported token use if available. Keep only normalized candidate labels/boxes in a protected local evaluation artifact; never record the raw image, raw provider response, key or full prompt in logs. Match candidates to ground truth one-to-one at IoU >=0.50 as in C4.2A. Report TP/FP/FN, precision, recall, matched IoU, false candidates on no-eligible scenes, duplicate detections, JSON/schema validity, timeout/429/other errors, P50/P95 and repeatability when repetitions are expressly budgeted. Six-image smoke checks the pipeline and safety guards; no quality threshold is passed from it.

| Field owner must read in AI Studio before a call | Recorded value now | No-cost rule |
| --- | --- | --- |
| Intended project and billing tier | Unknown | Must display Free with no linked billing/paid tier or upgrade requirement. |
| `gemini-3.8-flash` standard model access | Unknown | If absent or restricted, stop. No paid substitute. |
| RPM / input TPM / RPD and current usage | Unknown | Use live project values; public tables and extra keys do not add capacity. |
| Max input tokens/image for planned JPEG and output tokens/request | Unknown | Estimate/measure under separately authorized Free-tier capacity; if uncertain, reduce the set or stop. |
| Smoke request ceiling | **6 total sends** | SDK continuation off, SDK retries off, pilot adapter cap six; no manual retries in the same smoke budget. |
| Exploratory request ceiling | **30 additional sends maximum, after smoke review** | Requires separate enabled run mode/limit and fresh quota review; not available from the current six-call factory. |

The tentative six-image budget is at most **6 requests**, one per image. The 30-image exploratory budget would add at most **30 requests**, one per image, after a fresh gate. Before any run, compute `allowedRequests = min(scope cap, RPD remaining, floor(RPM available × scheduled minutes), floor(input TPM available / conservative input tokens per image))`, with enough reserve for other project traffic. Put the verified conservative values in the ignored `.env` as `GEMINI_PILOT_RPM`, `GEMINI_PILOT_INPUT_TPM_REMAINING`, `GEMINI_PILOT_RPD_REMAINING` and `GEMINI_PILOT_INPUT_TOKENS_PER_IMAGE_UPPER_BOUND`. The harness requires six requests and six estimated image inputs to fit **one** current TPM window, and spaces requests by the entered RPM. These values are owner attestations, not live quota telemetry; if actual image tokens cannot be bounded conservatively, stop. RPD resets at midnight Pacific time per Google's documentation. A 429 or uncertain project/billing state stops the run; no automatic paid fallback or manual quota circumvention. [Rate limits](https://aistudio.google.com/docs/rate-limits), [billing](https://aistudio.google.com/docs/billing).

## Owner steps before requesting the Real AI Smoke Test

1. As an eligible adult operator, inspect the intended existing project in [Google AI Studio Projects](https://aistudio.google.com/projects). In [Billing](https://aistudio.google.com/billing), confirm it is Free, has no billing account/paid tier and does not request verification requiring billing. If anything is unclear, stop and report the displayed state without a key.
2. In [Dashboard → Rate Limit](https://aistudio.google.com/rate-limit), select the same project and `gemini-3.8-flash` standard interactive model. Record exact RPM, **input** TPM, RPD, current usage, reset timing and a screenshot with project identifier but no secret. Check [Usage](https://aistudio.google.com/usage). If the model or free limits are absent, stop.
3. Read the current [Gemini Additional Terms](https://aistudio.google.com/docs/terms) and [Free-tier data-use terms](https://aistudio.google.com/docs/terms#data-use-unpaid). Confirm the adult-operated internal pilot and six nonpersonal images fit. The app's learning audience has not been proved 18+, so do not enable Gemini for app users. If EEA, UK or Swiss client availability is involved, Free-tier use is blocked by the documented Paid Services condition.
4. Only after those checks, if a key is needed and Google offers one **without billing**, create a key in [AI Studio API Keys](https://aistudio.google.com/api-keys) for that Free project. Do not create a key through chat or paste it into chat, Git, screenshots or a benchmark manifest. If creation asks for billing/paid upgrade, stop.
5. Store `GEMINI_API_KEY` only in the Backend's ignored local `BE/be-db/.env`, readable only by the local operator. Keep `GEMINI_PILOT_MODE=off` and all pilot verification flags `false` until the separate smoke-test approval. The server-side `createGeminiPilotAdapter` will later require `APP_ENV=development`, `GEMINI_PILOT_MODE=smoke`, `GEMINI_PILOT_OWNER_APPROVED=true`, `GEMINI_FREE_TIER_VERIFIED=true`, `GEMINI_BILLING_DISABLED_VERIFIED=true`, `GEMINI_MODEL_QUOTA_VERIFIED=true`, the four quota budget fields above, plus the key. These flags record completed checks; they cannot inspect Google's billing state. Do not put the key in Flutter.
6. Prepare the six synthetic/self-owned images and manifest locally as above. Check every image for faces, names, addresses, screens, location clues and other personal/sensitive content; verify JPEG/PNG, 8 MiB/24 MP development limits, orientation and SHA-256. Share only a redacted rights/ground-truth summary and quota values for review, not image bytes or the key.

**Stop point:** Real AI Smoke Test requires a new Owner Approval after the project tier, quota, rights manifest and six-image budget have been reviewed. Provider Integration and Detection Quality remain unverified. Production provider selection, app-user traffic, provider deletion and release latency remain separate B7/B8/Phase E gates.

## Verification evidence and limits

| Behavior | RED evidence | GREEN evidence | Status |
| --- | --- | --- | --- |
| Same-class multi-instance boxes | Focused Jest expected two candidates, received `[]`. | Focused adapter test passed with two distinct private IDs and oriented normalized boxes. | TDD Verified. |
| Malformed JSON/schema/geometry/duplicates | Focused Jest observed raw parse/type errors or accepted duplicate/extra-field results; later a different-label identical box was accepted. | Focused adapter cases reject all as `DETECTION_INVALID`; the same-class distinct case still passes. | TDD Verified. |
| Quota, ambiguous timeout, six-send cap, pre-cancellation | Focused Jest observed wrong error categories or accepted a second send past the configured cap. SDK-style timeout initially mapped to `AI_UNAVAILABLE`. | Mocked 429 maps to `AI_QUOTA_EXHAUSTED`; ambiguous abort/timeout maps to `OUTCOME_UNKNOWN`; cap and pre-cancellation stop before transport. | TDD Verified at the port seam; no real SDK request. |
| Pilot factory gates | Focused Jest expected missing-key/verification rejection but received only `PILOT_DISABLED`. | Factory tests pass for default-off, test-mode denial, missing key and each explicit gate. | TDD Verified with mocked transport. |
| Worker quota and unknown outcome | PostgreSQL integration test was added before the worker mapping, but the focused run could not connect to `127.0.0.1:55433`; its assertions did not execute. | Worker maps safe provider codes; integration GREEN could not run without the test DB. | RED Not Verified / integration pending. |

**Final local commands:** `npx prisma validate` passed; `npm run build` passed; `npm run lint` passed; `npm test -- --runInBand` passed **46/46 unit** in 16 suites; `node --check scripts/gemini-smoke.cjs` passed. `npm run pilot:gemini:smoke` without the approval flag exited with `OWNER_APPROVED_SMOKE_FLAG_REQUIRED` and sent nothing. No Prisma schema or migration changed.

**Blocked regressions:** `npm run test:int` attempted all six PostgreSQL integration suites and could not reach `127.0.0.1:55433` (**53/53 tests failed on environment connection**, including the new Camera case). `npm run test:e2e -- --runInBand` reached the HTTP harness but the same missing DB caused **17 failed, 2 passed of 19**; readiness returned 503. `docker compose ls` could not connect to the Docker Desktop Linux Engine named pipe, and no local PostgreSQL service or executable was found. These are **not** behavioral RED/GREEN evidence. C4.1's earlier **52/52 integration, 19/19 E2E** remain historical evidence; this turn does not renew them. Start the approved local Docker/PostgreSQL environment and rerun both full suites before claiming C4.2B local integration verification or moving to Real AI Smoke Test.
