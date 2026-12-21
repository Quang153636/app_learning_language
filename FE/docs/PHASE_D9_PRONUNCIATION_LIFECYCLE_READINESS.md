# D9 — Pronunciation, lifecycle and advanced learning readiness

**Date:** 2026-12-20. **State:** D9A local fixture V09/V10 implemented; Owner Review Gate. The Owner kept the [D6 order](PHASE_D6_REMAINING_FEATURE_INTEGRATION_AUDIT.md): D9 covers pronunciation, scoped deletion and calendar/timezone; Profile/Identity/Settings remains D10. M03 is skipped for now. The Owner approved exactly V09/V10 for local handoff and the existing Library audio button's status-dependent action with a minimal V10 confirmation Dialog. [D9A evidence](PHASE_D9A_PRONUNCIATION_FIXTURE_INTEGRATION.md) records verification. V08/L07/E05/P04/P05 remain outside this slice.

## Operation readiness

| ID | Backend and contract | Current Flutter/handoff | D9 decision |
| --- | --- | --- | --- |
| V09 GET `/api/v1/pronunciations` | C4.4 local TTS fixture port, exact target/content version and session/context checks; default fixture map empty, so no audio is assumed. Real voice quality and provider retention Deferred. | Typed adapter supports item/draft; existing Library saved-item audio button reflects actual status. | Owner-approved local handoff; Android playback Pending an approved WAV fixture. |
| V10 POST `/api/v1/pronunciation-requests` | C4.4 local durable intent, 202/Location V09, one explicit retry after definitive failure and at most two fixture attempts; unknown outcome hard-stops. | Typed adapter supports item/draft; existing Library button opens explicit confirmation when UNAVAILABLE. | Owner-approved local handoff; no automatic mutation retry or Cloud TTS. |
| V08 POST `/api/v1/vocabulary-items/{itemId}/deletion-confirmations` | C6.5A locally verified redaction/credit preservation; production backup/provider/publication gates open. | No Flutter client or confirmation UI; outside handoff. | Possible synthetic local slice only with separate route and UI confirmation approval. |
| L07 POST `/api/v1/collections/{collectionId}/deletion-confirmations` | C6.5A locally verified Collection/membership removal without deleting Vocabulary; production gates open. | No Flutter client or confirmation UI; outside handoff. | Same separate local deletion decision as V08. |
| E05 POST `/api/v1/me/environments/{environmentId}/deletion-confirmations` | C6.5B locally verified, but requires a fresh 300-second `ENVIRONMENT_DELETE` reauthentication grant and exact replacement/last-Environment handling. Production media deadline and external deletion proof remain Blocked. | E05 and I14 grant are outside handoff; no Flutter confirmation/status UI. | Blocked for D9 Flutter until proof carrier, status/cleanup and UI scope are approved. |
| P04/P05 calendar/timezone | C7-CAL: internal Progress interfaces only; no B6 HTTP/DTO completion. | No HTTP or Flutter client. | Blocked pending Backend contract and separate handoff. |

## Proposed safe sequence for Owner decision

1. If approved, start a **V09/V10 local fixture slice** with exact target/version and Account/session/Environment checks, status polling, unknown-outcome hard stop and no automatic retry. Use only an explicitly authorized synthetic fixture. Enable an existing audio control only when Backend returns an authorized `AVAILABLE` playback reference; `FAILED`, stale content and absent fixture keep it disabled. Any new saved Detail control or additional UI needs separate approval. The C7.3 OpenAPI 30/30 and D7 overlay 10/10 do not cover V09/V10; add a separate D9 local overlay/checker before claiming contract coverage.
2. Review V08/L07 as a separate synthetic local deletion slice. The Backend already has scoped transaction evidence, but Phase D handoff and confirmation UI are absent. Retain production B3/B8/D04, backups/provider deletion and publication gates.
3. Keep E05 and P04/P05 Blocked. Do not route around I14 reauthentication or synthesize calendar data from device time.

## UI and data baseline

The existing [Library runtime](../lib/features/vocabulary/presentation/pages/local_library_page.dart), [saved Detail](../lib/features/vocabulary/presentation/pages/local_vocabulary_detail_page.dart), [Result](../lib/features/vocabulary/presentation/pages/vocabulary_result_page.dart), [Home](../lib/features/learning_environment/presentation/pages/local_learning_pages.dart) and Preview are the baseline. Library and Result render audio icons, currently disabled in runtime without playback data. Saved Detail has no audio button. No delete confirmation or learning calendar runtime surface exists. Before an authorized source edit, capture the same viewport, Theme and deterministic data for before/after Visual Regression and record any Owner-approved UI exception.

## Gates and verification plan

The [107-operation matrix](PHASE_D6_BACKEND_FLUTTER_COVERAGE_MATRIX.md) still marks these rows outside Flutter runtime. [C4.4](PHASE_C4_4_VOCABULARY_LIBRARY_COMPLETION.md), [C6.5A](PHASE_C6_5A_VOCABULARY_COLLECTION_DELETION.md), [C6.5B](PHASE_C6_5B_LEARNING_ENVIRONMENT_DELETION.md) and [C7 blockers](PHASE_C7_4_BLOCKER_REGISTER.md) retain their local/production distinctions. For any authorized slice, write focused RED–GREEN tests for exact scope, content version, duplicate intent, late result, invalidation and error mapping; then run format/analyze/full Flutter and Preview tests, Android debug build, local contract check and same-state visual comparison. Backend regression is required if Backend source changes are separately approved.

**Next Owner decision:** review D9A evidence and the [offline fixture source proposal](PHASE_D9A_OFFLINE_TTS_FIXTURE_RESEARCH.md). No WAV source was approved or registered in this increment. D10 and Phase D Final Quality Gate have not started. B3/B7/B8, D07, QG-01 and the V07 duplicate branch retain their recorded status.
