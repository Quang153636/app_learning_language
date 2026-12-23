# D11 HTTP completion checkpoint • 2026-12-23

R1–R4 were approved after this checkpoint. [The continuation record](PHASE_D11_R1_R4_CONTINUATION.md) contains the debug transport, bounded harness writes and current runtime gates. The Owner decision table below is historical.

## Scope and evidence

This checkpoint extends the **isolated Jest HTTP harness**, not `AppModule` or the D11 Owner onboarding process. The existing 108 B6 operations and 53-operation scoped Flutter handoff remain unchanged. A/B/C stay UNDER_18 with no Rules action. D/E/F are synthetic adult fixtures only in the automated test database; no runtime D/E/F Account, age action or consent was created.

| Operation | Harness outcome | Runtime/Flutter |
| --- | --- | --- |
| U01/U02/U06 | Existing Feed, Detail and Comment reads with accepted projection, author-only pending state, pagination and block visibility | Runtime closed, read adapter prepared without UI binding |
| U03/U07 | Text-only Post and Comment create with Account-scoped idempotency key, request digest and 24-hour operation receipt in the same transaction | Runtime closed, media branch excluded |
| U04/U08 | Exact author, active context and If-Match version. Edits create Pending revision while earlier Accepted text remains visible | Runtime closed |
| U05/U09 | Confirmation/version checked through CommunityDeletionFlow with dependent cleanup | Runtime closed |
| U10/U11/U12a/U12b | Like/Unlike and Bookmark/Unbookmark with relation version and no credit. Stale action returns 412 | Runtime closed, adapter prepared without UI binding |
| U13a/U13b/U14 | Existing Account-wide block interface and Flutter adapter tests | Existing route remains conditional; no target from Preview |
| U15a/U15/U16 | Existing private Report reference, Report Account/Post/Comment and own-case status harness | Runtime closed |
| U17–U19 | Staff/appeal internal harness only | Staff runtime deny-all |

The 18-operation [harness OpenAPI](PHASE_D11_HARNESS_OPENAPI.json) is separate from runtime handoff. `D11ContentController`, `D11InteractionController` and `D11SafetyController` are imported from test code only. The D11 loopback Owner server exposes onboarding and policy routes, not Community content routes.

### RED–GREEN and regression

- Like route initially returned 404, then passed through the existing CommunityFeedService. The first passing body exposed a cleanup-hook FK failure after new interactions. Deleting the test's interaction rows before Posts repaired teardown. A minor's Like initially produced a wrong error, then returned 403 after mapping the access error.
- U04 initially returned 404, then staged Pending and left accepted text visible. U08 used the same author/version seam. U03/U07 create and U05/U09 deletion were added as test-after coverage. Concurrent U03 requests with one key yielded one ID; same key with changed text yielded 409. U07 replay and deletion had analogous checks. These latter operations do not have an observed RED and must not be described as RED–GREEN.
- Backend build and lint passed. Unit 79/79, PostgreSQL integration 164/164 and HTTP E2E 37/37 passed sequentially. The targeted D11 HTTP suite passed 6/6. D11 contract checker passed 18/18 and B6/D6 retained 108 IDs.
- Flutter adapter mocks passed 3/3. The Riverpod scoped widget test passed 1/1 and demonstrated that an EN response from an old Account does not replace the current ZH view. The adapter initially invented a new interaction version after a 204 Unlike/Unbookmark response. A focused test observed RED (expected no version, received 2); the adapter now returns no version and requires a Backend refetch before another mutation. The focused adapter test passed 3/3 after this fix. `flutter analyze --no-pub` found no issues. The default suite passed 221/221 and the full Preview suite passed 506/506. The EN/ZH Community Preview golden check passed 2/2 at 720×1600 physical pixels and DPR 2 using the same Theme and data. There is no runtime Community UI binding or Android visual proof.

### B8 gate separation

Before an isolated **local runtime** Community UI can be activated, require adult D/E/F to be registered by an eligible human operator using real I01–I05, M06 and M08 actions, valid opaque sessions, exact v3 policies and current Rules, synthetic Environments and approved text-only targets, and a test instance that exposes only the approved routes. Add bounded write throttling, request validation, privacy-safe logs, deletion/receipt cleanup and an accepted-revision source with explicit provenance. Keep the reporter private, blocking reciprocal, underage Accounts denied, and test instance inaccessible to Internet clients. Confirm the D0 debug transport can reach 3011 under a separate explicit configuration. Approve the scoped Flutter handoff and UI exceptions before binding.

Before **production**, also require B8 staff identity and independent authority, triage and appeal operations, actual moderation capacity, publication and abuse operations, media/Avatar screening and cleanup, backup/provider deletion proof, policy and user notice publication, manual security and device verification, and production telemetry. None is inferred from Jest fixtures, local policy v3 or this OpenAPI artifact. No Cloud or paid service was used.

### Owner Decision Batch for Android readiness

| Decision | Recommended choice | Effect if deferred |
| --- | --- | --- |
| D11-R1 • Adult runtime cohort | Permit an eligible adult operator to register D/E/F on the isolated instance, personally accept v3 policies/Rules and truthfully declare age. Keep A/B/C unchanged. | HTTP harness remains test-only; no Android Community session. |
| D11-R2 • Accepted content source | Approve a named synthetic text-only target manifest and local test moderation provenance for D/E/F. Do not grant staff authority to ordinary Accounts or publish to production. | Feed can test empty/denied states only. |
| D11-R3 • Runtime route publication | After B8 local controls have tests, explicitly hand off the selected read, interaction, block and private report routes on loopback 3011. Stage text mutation routes separately until moderation operations and abuse controls are demonstrated in that process. | No Flutter runtime binding. |
| D11-R4 • Flutter transport and UI | Allow 3011 only in an explicit D11 debug configuration, preserving the D10 3000 guard, and approve the previously listed minimal Community UI exception for eligible text-only data. No Preview fallback. | Adapter/provider tests remain available; Android checklist cannot begin. |

The [combined Android checklist](PHASE_D11_C12_C14.md) is executable only after these local gates. Keep QG-01 and all historical evidence. Do not start D12.

### Verification limits

The D/E/F test uses synthetic adult actors in the PostgreSQL test database. It exercises Pending creation, Accepted projection, a Pending edit over Accepted content, Rejected revision and Hidden post exclusion from Feed/Detail, text deletion, interactions, reciprocal block and private reports. The new Rejected fixture initially used an invalid Post visibility value; PostgreSQL rejected it with check constraint `community_post_visibility`. The test now uses a Pending Post with a Rejected revision, matching the schema, and focused plus full HTTP E2E returned green. Report pagination is checked in the isolated HTTP harness; Feed/Comment pagination and staff decision transitions rely on earlier focused evidence and were not repeated through every new mutation HTTP path. No adult D/E/F runtime registration, human Rules acceptance, Android Community interaction, or independent visual comparison against a live Backend page occurred. Those remain Pending, not Local Runtime Verified.
