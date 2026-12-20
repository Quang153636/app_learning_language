# D6 — Backend–Flutter coverage matrix (107 B6 operations)

**D8 overlay, 2026-12-20:** V07 now has a guarded saved-word edit Dialog for non-colliding changes; the colliding edit branch remains Blocked. S07 has a scoped, redacted History screen. S02 remains session detail, and S06 is DELETE abandon (wired in the conditional Quiz local flow). S01/S02/S03/S05 now also have a synthetic-data-only Quiz runtime by separate Owner approval; D07 distractor quality and production remain Pending. The Backend operation count and original handoff routes do not change. See [D8 evidence](PHASE_D8_LEARNING_FEATURE_COMPLETION.md).

**D7 overlay, 2026-12-20:** Owner expanded the local debug fixture handoff by exactly C01–C05/V01–V05 and moved Camera → Draft → Save into D7. The 107-operation catalog count is unchanged. See [D7 evidence](PHASE_D7_CAMERA_VOCABULARY_INTEGRATION.md). These ten rows are local fixture only; they do not close real AI/B7/B8/production gates.

**Checked:** 2026-12-20. This matrix extends the [C7.4 operation inventory](PHASE_C7_4_API_PHASE_D_READINESS_MATRIX.md) with the actual Flutter runtime seam from D0–D5.1. `HTTP` means an exact B6 method/path exists; it does not authorize Phase D use. `Internal` is not an HTTP API. `Absent` requires Backend work and its gate. `Runtime` means Flutter has an API binding and screen/flow; `Adapter` means a client method exists without an approved UI action. All scopes are local/fixture unless a future gate explicitly changes them. No operation is Production Verified.

The original C7.2 handoff contained 30 operations: 22 learning + eight conditional Identity. D7 adds only ten fixture-debug operations by separate Owner approval, yielding a scoped 40-operation local ceiling. Its runtime subset and remaining seams are described in [D6 audit](PHASE_D6_REMAINING_FEATURE_INTEGRATION_AUDIT.md) and [D7 evidence](PHASE_D7_CAMERA_VOCABULARY_INTEGRATION.md). The Owner's D5.1 acceptance covers Android behavior actually exercised, not every row below or every manual negative case. F1–F8 and 43 B2 use cases are traced by family in D6.

| ID | B6 method/path | Owner | B6 guard | Backend | Backend source | Flutter D6 | Current release gate |
| --- | --- | --- | --- | --- | --- | --- | --- |
<!-- D6-ROWS-START -->
| I01 | `POST /api/v1/registrations/email` | Identity | `V` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L60) | Registration UI; runtime Blocked | Conditional B3/local Email |
| I02 | `GET /api/v1/registrations/{attemptId}` | Identity | `P` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I03 | `POST /api/v1/registrations/{attemptId}/verification-requests` | Identity | `P` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L70) | Registration UI; runtime Blocked | Conditional B3/local Email |
| I04 | `POST /api/v1/registrations/{attemptId}/email-verifications` | Identity | `P` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L83) | Registration UI; runtime Blocked | Conditional B3/local Email |
| I05 | `POST /api/v1/registrations/{attemptId}/completion` | Identity | `P` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L97) | Registration UI; runtime Blocked | Conditional B3/local Email |
| I06 | `POST /api/v1/registrations/restarts` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I07 | `POST /api/v1/registrations/restarts/verifications` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I08 | `POST /api/v1/registrations/replacements` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I09 | `POST /api/v1/registrations/social` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I10 | `POST /api/v1/sessions` | Identity | `V` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L116) | D1 Runtime | Conditional B3/local Email |
| I11 | `GET /api/v1/me/session` | Identity | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L129) | D1 Runtime | Conditional B3 secure client carrier |
| I12 | `DELETE /api/v1/me/session` | Identity | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L143) | D1 Runtime | Conditional B3/local Email |
| I13 | `DELETE /api/v1/me/sessions` | Identity | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L154) | D1 Runtime | Conditional B3/local Email |
| I14 | `POST /api/v1/me/reauthentications` | Identity | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L165) | No approved runtime client | Conditional B3/local Email |
| I15 | `GET /api/v1/me/sign-in-methods` | Identity | `A` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I16 | `POST /api/v1/me/sign-in-methods` | Identity | `R` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I17 | `POST /api/v1/me/sign-in-methods/{methodId}/removal-confirmations` | Identity | `R` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I18 | `POST /api/v1/me/password-changes` | Identity | `R` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I19a | `POST /api/v1/password-recoveries` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I19b | `POST /api/v1/password-recoveries/{flowId}/verifications` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I19c | `POST /api/v1/password-recoveries/{flowId}/completion` | Identity | `V` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I20a | `POST /api/v1/me/email-changes` | Identity | `R` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I20b | `POST /api/v1/me/email-changes/{flowId}/completion` | Identity | `R` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I21 | `POST /api/v1/me/deletion-requests` | Identity | `R` | Internal only | [Internal](../../BE/be-db/src/flows/account-deletion/account-deletion.flow.ts#L27) | No approved runtime client | Blocked B3/B8 status proof |
| I22 | `POST /api/v1/ownership-reviews` | Identity | `W` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I22a | `POST /api/v1/public/deletion-requests` | Identity | `W` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I23a | `GET /api/v1/public/deletion-requests/{requestId}` | Identity | `W` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| I23b | `GET /api/v1/public/ownership-reviews/{reviewId}` | Identity | `W` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| U19 | `POST /api/v1/accounts/{accountId}/status-decisions` | Identity | `S-B8` | Absent | Absent | No approved runtime client | Blocked B3/B8 proof |
| E01 | `GET /api/v1/me/environments` | Environment | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/learning-environment/environment.controller.ts#L22) | D2 Runtime | Conditional local scope |
| E02 | `POST /api/v1/me/environments` | Environment | `A` | HTTP | [HTTP](../../BE/be-db/src/flows/environment-lifecycle/environment.controller.ts#L81) | D2 Runtime | Conditional local scope |
| E03 | `PUT /api/v1/me/active-environment` | Environment | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/learning-environment/environment.controller.ts#L63) | D2 Runtime | Conditional local scope |
| E04 | `PATCH /api/v1/me/environments/{environmentId}/goal` | Progress | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/progress/goal.controller.ts#L27) | D2 Runtime | Conditional local scope |
| E05 | `POST /api/v1/me/environments/{environmentId}/deletion-confirmations` | Environment | `R` | HTTP | [HTTP](../../BE/be-db/src/flows/environment-lifecycle/environment.controller.ts#L53) | No approved runtime client | Blocked production deletion/B8 |
| C01 | `POST /api/v1/environments/{environmentId}/camera-requests` | Camera | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L33) | D7 debug runtime | Conditional fixture only; real AI B7/B8 Deferred |
| C02 | `GET /api/v1/camera-requests/{requestId}` | Camera | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L58) | D7 debug runtime | Conditional fixture only; real AI B7/B8 Deferred |
| C03 | `POST /api/v1/camera-requests/{requestId}/detection-retries` | Camera | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L65) | D7 explicit retry | Conditional fixture only; real AI B7/B8 Deferred |
| C04 | `DELETE /api/v1/camera-requests/{requestId}` | Camera | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L73) | D7 cancel/replace | Conditional fixture only; real AI B7/B8 Deferred |
| C05 | `POST /api/v1/camera-requests/{requestId}/selections` | Camera | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L81) | D7 debug runtime | Conditional fixture only; real AI B7/B8 Deferred |
| V01 | `POST /api/v1/camera-requests/{requestId}/candidates/{candidateId}/drafts` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L42) | D7 debug runtime | Conditional fixture only; real AI B7/B8 Deferred |
| V02 | `GET /api/v1/vocabulary-drafts/{draftId}` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L58) | D7 debug runtime | Conditional fixture only; real AI B7/B8 Deferred |
| V03 | `PATCH /api/v1/vocabulary-drafts/{draftId}` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L63) | D7 edit Dialog | Conditional fixture only; real AI B7/B8 Deferred |
| V04 | `POST /api/v1/vocabulary-drafts/{draftId}/regenerations` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L70) | D7 typed adapter, UI Pending | Conditional fixture only; real AI B7/B8 Deferred |
| V05 | `POST /api/v1/vocabulary-drafts/{draftId}/save` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L75) | D7 duplicate review/save | Conditional fixture only; real AI B7/B8 Deferred |
| V06 | `GET /api/v1/vocabulary-items/{itemId}` | Vocabulary | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L100) | D3 Runtime | Conditional local scope |
| V07 | `PATCH /api/v1/vocabulary-items/{itemId}` | Vocabulary | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L110) | D8 runtime non-colliding edit Dialog | Conditional local; colliding edit Blocked |
| V08 | `POST /api/v1/vocabulary-items/{itemId}/deletion-confirmations` | Vocabulary | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L90) | No approved runtime client | Blocked production deletion/B8 |
| V09 | `GET /api/v1/pronunciations` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L131) | No approved runtime client | Deferred Cloud TTS/B7 |
| V10 | `POST /api/v1/pronunciation-requests` | Vocabulary | `AE` | HTTP fixture | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L153) | No approved runtime client | Deferred Cloud TTS/B7 |
| L01 | `GET /api/v1/environments/{environmentId}/vocabulary` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L227) | D3 Runtime | Conditional local scope |
| L02 | `GET /api/v1/environments/{environmentId}/collections` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L80) | D3 Runtime | Conditional local scope |
| L03 | `POST /api/v1/environments/{environmentId}/collections` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L58) | D3 Runtime | Conditional local scope |
| L04 | `PATCH /api/v1/collections/{collectionId}` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L127) | D3 Runtime | Conditional local scope |
| L05 | `POST /api/v1/environments/{environmentId}/collection-memberships` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L189) | D3 Runtime | Conditional local scope |
| L06 | `DELETE /api/v1/collections/{collectionId}/items/{itemId}` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L156) | D3 Runtime | Conditional local scope |
| L07 | `POST /api/v1/collections/{collectionId}/deletion-confirmations` | Library | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L110) | No approved runtime client | Blocked production deletion/B8 |
| S01 | `POST /api/v1/environments/{environmentId}/study-sessions` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L64) | D4 Flashcard; D8 conditional local Quiz | Synthetic Quiz only; D07 quality Pending |
| S02 | `GET /api/v1/study-sessions/{studySessionId}` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L98) | D4 Flashcard; D8 Quiz detail/reconciliation | Conditional local scope |
| S02a | `POST /api/v1/study-sessions/{studySessionId}/questions/{questionId}/reveal` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L115) | D4 Runtime | Conditional local scope |
| S03 | `PUT /api/v1/study-sessions/{studySessionId}/questions/{questionId}/assessment` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L137) | D4 Flashcard; D8 conditional local Quiz | Backend authoritative; D07 quality Pending |
| S04 | `POST /api/v1/study-sessions/{studySessionId}/pause` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L169) | D4 Runtime | Conditional local scope |
| S05 | `POST /api/v1/study-sessions/{studySessionId}/completion` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L210) | D4 Flashcard; D8 conditional local Quiz | Backend authoritative; D07 quality Pending |
| S06 | `DELETE /api/v1/study-sessions/{studySessionId}` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L231) | D8 Quiz abandon; Flashcard adapter only | Conditional local scope |
| S07 | `GET /api/v1/environments/{environmentId}/practice-history` | Study | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/study/practice-history.controller.ts#L28) | D8 redacted History runtime | Conditional local scope |
| P01 | `GET /api/v1/environments/{environmentId}/progress/overview` | Progress | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/progress/progress-overview.controller.ts#L27) | D2 Runtime | Conditional local scope |
| P02 | `GET /api/v1/environments/{environmentId}/progress/statistics` | Progress | `AE` | HTTP | [HTTP](../../BE/be-db/src/modules/progress/progress-statistics.controller.ts#L29) | D2 Runtime | Conditional local scope |
| P04 | `GET /api/v1/me/learning-calendar` | Progress | `A` | Internal only | [Internal](../../BE/be-db/src/modules/progress/learning-calendar.service.ts#L39) | No approved runtime client | Blocked HTTP/DTO |
| P05 | `PUT /api/v1/me/learning-timezone` | Progress | `A` | Internal only | [Internal](../../BE/be-db/src/modules/progress/learning-calendar.service.ts#L119) | No approved runtime client | Blocked HTTP/B3 |
| U01 | `GET /api/v1/environments/{environmentId}/community/feed` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L41) | No approved runtime client | Blocked Rules/B8 |
| U02 | `GET /api/v1/community/posts/{postId}` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L72) | No approved runtime client | Blocked Rules/B8 |
| U03 | `POST /api/v1/environments/{environmentId}/community/posts` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L153) | No approved runtime client | Blocked Rules/B8/media |
| U04 | `PATCH /api/v1/community/posts/{postId}` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L168) | No approved runtime client | Blocked Rules/B8 |
| U05 | `POST /api/v1/community/posts/{postId}/deletion-confirmations` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/flows/community-deletion/community-deletion.flow.ts#L19) | No approved runtime client | Blocked Rules/B8 |
| U06 | `GET /api/v1/community/posts/{postId}/comments` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L91) | No approved runtime client | Blocked Rules/B8 |
| U07 | `POST /api/v1/community/posts/{postId}/comments` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L187) | No approved runtime client | Blocked Rules/B8/media |
| U08 | `PATCH /api/v1/community/comments/{commentId}` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L213) | No approved runtime client | Blocked Rules/B8 |
| U09 | `DELETE /api/v1/community/comments/{commentId}` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/flows/community-deletion/community-deletion.flow.ts#L40) | No approved runtime client | Blocked Rules/B8 |
| U10 | `PUT /api/v1/community/posts/{postId}/like` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | No approved runtime client | Blocked Rules/B8 |
| U11 | `DELETE /api/v1/community/posts/{postId}/like` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | No approved runtime client | Blocked Rules/B8 |
| U12a | `PUT /api/v1/community/posts/{postId}/bookmark` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | No approved runtime client | Blocked Rules/B8 |
| U12b | `DELETE /api/v1/community/posts/{postId}/bookmark` | Community | `C` | Internal only | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | No approved runtime client | Blocked Rules/B8 |
| U13a | `PUT /api/v1/me/blocked-accounts/{accountId}` | Community | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L42) | No approved runtime client | Conditional B8 abuse/retention |
| U13b | `DELETE /api/v1/me/blocked-accounts/{accountId}` | Community | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L53) | No approved runtime client | Conditional B8 abuse/retention |
| U14 | `GET /api/v1/me/blocked-accounts` | Community | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L33) | No approved runtime client | Conditional B8 abuse/retention |
| U15 | `POST /api/v1/community/reports` | Moderation | `C` | Internal only | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L111) | No approved runtime client | Blocked Rules/B8 |
| U16 | `GET /api/v1/me/moderation-cases` | Moderation | `A` | Internal only | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L99) | No approved runtime client | Blocked HTTP/B8 |
| U17 | `POST /api/v1/moderation-cases/{caseId}/appeals` | Moderation | `A` | Absent | Absent | No approved runtime client | Blocked appeal/staff/B8 |
| U18 | `POST /api/v1/moderation-cases/{caseId}/decisions` | Moderation | `S-B8` | Internal only | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L165) | No approved runtime client | Blocked staff/B8 |
| M01 | `GET /api/v1/me/profile` | Profile | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L26) | No approved runtime client | Conditional B8 policy/avatar |
| M02 | `GET /api/v1/community/profiles/{accountId}` | Profile | `C` | Internal only | [Internal](../../BE/be-db/src/modules/profile/profile.service.ts#L87) | No approved runtime client | Blocked public/B8 |
| M03 | `POST /api/v1/me/profile/name-revisions` | Profile | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L39) | No approved runtime client | Conditional B8 publication/age |
| M04 | `POST /api/v1/me/profile/avatar-submissions` | Profile | `A` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| M05 | `DELETE /api/v1/me/profile/avatar` | Profile | `A` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| M06 | `POST /api/v1/me/age-declarations` | Profile | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L54) | No approved runtime client | Conditional B8 publication/age |
| M07 | `GET /api/v1/policies/current` | Profile | `V` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| M08 | `POST /api/v1/me/community-rule-acceptances` | Profile | `A` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| M09 | `PATCH /api/v1/me/optional-consents` | Profile | `A` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| M10 | `POST /api/v1/me/age-reviews` | Profile | `A` | Absent | Absent | No approved runtime client | Blocked policy/media/B8 |
| N01 | `GET /api/v1/me/notification-preferences` | Notifications | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/notifications/notification-preference.controller.ts#L28) | No approved runtime client | Conditional runtime source/delivery |
| N02 | `PATCH /api/v1/me/notification-preferences` | Notifications | `A` | HTTP | [HTTP](../../BE/be-db/src/modules/notifications/notification-preference.controller.ts#L37) | No approved runtime client | Conditional runtime source/delivery |
| N03 | `GET /api/v1/me/notifications` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L168) | No approved runtime client | Blocked source/B8 |
| N04 | `GET /api/v1/me/notifications/unread-count` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L192) | No approved runtime client | Blocked source/B8 |
| N05 | `PUT /api/v1/me/notifications/{notificationId}/read` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L199) | No approved runtime client | Blocked HTTP/B8 |
| N06 | `POST /api/v1/me/notifications/read-all` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L211) | No approved runtime client | Blocked HTTP/B8 |
| N07 | `PUT /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L43) | No approved runtime client | Blocked key/device/B8 |
| N07a | `GET /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L84) | No approved runtime client | Blocked key/device/B8 |
| N08 | `DELETE /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | Internal only | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L97) | No approved runtime client | Blocked key/device/B8 |
<!-- D6-ROWS-END -->

**Reconciliation:** 107 unique IDs and method/path pairs; Backend 54 HTTP / 27 internal / 26 absent. The Flutter Runtime and Adapter labels are narrower than Backend availability. Any route outside the Owner-approved 30-operation handoff requires a separate readiness and scope decision before runtime Flutter use. Historical C7.4 test-failure wording is preserved in its source document; the later Owner-accepted Conditional Pass and QG-01 monitored risk are recorded in [Final Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md).
