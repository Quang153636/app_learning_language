# C7.1 API Coverage Matrix — B6 107 operations

**C7.3 overlay (2026-12-19; Owner review pending):** [Selected OpenAPI](PHASE_C7_3_LOCAL_OPENAPI.json) and [cross-module evidence](PHASE_C7_3_CROSS_MODULE_CONTRACT_COMPLETION.md) cover the same 22 learning plus eight conditional Identity routes; no row changed HTTP/Internal/Absent classification. E02 `Location` remains an explicit contract exception; extra Study resume is excluded; M01 stays partial and P04/P05 stay internal. **107 operations = 54 matching HTTP + 27 internal + 26 absent; 0 Production Verified.** The other 24 HTTP routes remain outside the local handoff. The historical C7.1 rows follow.

**C7.2 update (2026-12-19):** [Phase D local handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) selects 22 learning routes and 8 B3-conditional Identity bootstrap routes from the 54 matching HTTP routes. I11 now includes Account status and absolute/idle deadlines; its local projection is verified, while the secure Flutter session carrier remains B3/B8 conditional. C7.2 changes no operation count, method/path or production status. Camera worker overlap and 412/428/422 problem titles are recorded in [C7.2 evidence](PHASE_C7_2_LOCAL_API_CAMERA_DIAGNOSIS.md). The original C7.1 audit snapshot follows.

**Audit date:** 2026-12-19. Contract source: [B6 catalog](PHASE_B6_API_CONTRACTS.md), interpreted with current overlays and [source notes](PHASE_C7_1_SOURCE_NOTES.md). This matrix is an audit of local source and prior test evidence; it is not a production or manual verification claim.

**Legend:** Section headings follow B6 catalog families; the Owner column names the implementing module (E04 belongs to Progress). `HTTP` is a Nest controller route matching the B6 method/path; `Internal` is an owner interface with no HTTP route; `Fixture` requires local/test adapters; `Absent` has no operation implementation. `Local Verified` refers only to the cited increment's scoped automated evidence. `Partial` means the current response or interface is narrower than the B6 contract. Every route remains production unverified because the C0 configuration accepts only development/test. B6 guard codes: `V` visitor, `P` pending proof, `A` active opaque session, `AE` active original Environment/context, `C` Community eligibility, `R` fresh reauth, `W` website ownership proof, `S-B8` staff authority. The guard column states the **contract**; an absent HTTP route has no live guard. Release gate names the still-open condition. `Production Verified`: **0**.

## Identity (29)

Evidence family: C Authentication/C6.5D; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| I01 | `POST /api/v1/registrations/email` | Identity | `V` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L60) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I02 | `GET /api/v1/registrations/{attemptId}` | Identity | `P` | Absent | None | Blocked B3/B8 proof |
| I03 | `POST /api/v1/registrations/{attemptId}/verification-requests` | Identity | `P` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L70) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I04 | `POST /api/v1/registrations/{attemptId}/email-verifications` | Identity | `P` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L83) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I05 | `POST /api/v1/registrations/{attemptId}/completion` | Identity | `P` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L97) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I06 | `POST /api/v1/registrations/restarts` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I07 | `POST /api/v1/registrations/restarts/verifications` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I08 | `POST /api/v1/registrations/replacements` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I09 | `POST /api/v1/registrations/social` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I10 | `POST /api/v1/sessions` | Identity | `V` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L116) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I11 | `GET /api/v1/me/session` | Identity | `A` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L129) | Local Verified SessionContext fields (C7.2) | Conditional B3 secure client carrier |
| I12 | `DELETE /api/v1/me/session` | Identity | `A` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L143) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I13 | `DELETE /api/v1/me/sessions` | Identity | `A` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L154) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I14 | `POST /api/v1/me/reauthentications` | Identity | `A` | [HTTP](../../BE/be-db/src/modules/identity-access/auth.controller.ts#L165) | Local Verified (C Authentication/C6.5D) | Conditional B3/local Email |
| I15 | `GET /api/v1/me/sign-in-methods` | Identity | `A` | Absent | None | Blocked B3/B8 proof |
| I16 | `POST /api/v1/me/sign-in-methods` | Identity | `R` | Absent | None | Blocked B3/B8 proof |
| I17 | `POST /api/v1/me/sign-in-methods/{methodId}/removal-confirmations` | Identity | `R` | Absent | None | Blocked B3/B8 proof |
| I18 | `POST /api/v1/me/password-changes` | Identity | `R` | Absent | None | Blocked B3/B8 proof |
| I19a | `POST /api/v1/password-recoveries` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I19b | `POST /api/v1/password-recoveries/{flowId}/verifications` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I19c | `POST /api/v1/password-recoveries/{flowId}/completion` | Identity | `V` | Absent | None | Blocked B3/B8 proof |
| I20a | `POST /api/v1/me/email-changes` | Identity | `R` | Absent | None | Blocked B3/B8 proof |
| I20b | `POST /api/v1/me/email-changes/{flowId}/completion` | Identity | `R` | Absent | None | Blocked B3/B8 proof |
| I21 | `POST /api/v1/me/deletion-requests` | Identity | `R` | [Internal](../../BE/be-db/src/flows/account-deletion/account-deletion.flow.ts#L27) | Local Verified internal | Blocked B3/B8 status proof |
| I22 | `POST /api/v1/ownership-reviews` | Identity | `W` | Absent | None | Blocked B3/B8 proof |
| I22a | `POST /api/v1/public/deletion-requests` | Identity | `W` | Absent | None | Blocked B3/B8 proof |
| I23a | `GET /api/v1/public/deletion-requests/{requestId}` | Identity | `W` | Absent | None | Blocked B3/B8 proof |
| I23b | `GET /api/v1/public/ownership-reviews/{reviewId}` | Identity | `W` | Absent | None | Blocked B3/B8 proof |
| U19 | `POST /api/v1/accounts/{accountId}/status-decisions` | Identity | `S-B8` | Absent | None | Blocked B3/B8 proof |

## Environment (5)

Evidence family: C1/C6.5B; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| E01 | `GET /api/v1/me/environments` | Environment | `A` | [HTTP](../../BE/be-db/src/modules/learning-environment/environment.controller.ts#L22) | Local Verified (C1/C6.5B) | Conditional local scope |
| E02 | `POST /api/v1/me/environments` | Environment | `A` | [HTTP](../../BE/be-db/src/flows/environment-lifecycle/environment.controller.ts#L81) | Local Verified (C1/C6.5B) | Conditional local scope |
| E03 | `PUT /api/v1/me/active-environment` | Environment | `A` | [HTTP](../../BE/be-db/src/modules/learning-environment/environment.controller.ts#L63) | Local Verified (C1/C6.5B) | Conditional local scope |
| E04 | `PATCH /api/v1/me/environments/{environmentId}/goal` | Progress | `A` | [HTTP](../../BE/be-db/src/modules/progress/goal.controller.ts#L27) | Local Verified (C3) | Conditional local scope |
| E05 | `POST /api/v1/me/environments/{environmentId}/deletion-confirmations` | Environment | `R` | [HTTP](../../BE/be-db/src/flows/environment-lifecycle/environment.controller.ts#L53) | Local Verified (C1/C6.5B) | Blocked production deletion/B8 |

## Camera (5)

Evidence family: C4.1; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| C01 | `POST /api/v1/environments/{environmentId}/camera-requests` | Camera | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L33) | Local Verified (C4.1) | Deferred real AI; B7/B8 |
| C02 | `GET /api/v1/camera-requests/{requestId}` | Camera | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L58) | Local Verified (C4.1) | Deferred real AI; B7/B8 |
| C03 | `POST /api/v1/camera-requests/{requestId}/detection-retries` | Camera | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L65) | Local Verified (C4.1) | Deferred real AI; B7/B8 |
| C04 | `DELETE /api/v1/camera-requests/{requestId}` | Camera | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L73) | Local Verified (C4.1) | Deferred real AI; B7/B8 |
| C05 | `POST /api/v1/camera-requests/{requestId}/selections` | Camera | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/camera/camera.controller.ts#L81) | Local Verified (C4.1) | Deferred real AI; B7/B8 |

## Vocabulary (10)

Evidence family: C4.3/C4.4/C6.5A; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| V01 | `POST /api/v1/camera-requests/{requestId}/candidates/{candidateId}/drafts` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L42) | Local Verified (C4.3/C4.4/C6.5A) | Deferred real AI; B7/B8 |
| V02 | `GET /api/v1/vocabulary-drafts/{draftId}` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L58) | Local Verified (C4.3/C4.4/C6.5A) | Deferred real AI; B7/B8 |
| V03 | `PATCH /api/v1/vocabulary-drafts/{draftId}` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L63) | Local Verified (C4.3/C4.4/C6.5A) | Deferred real AI; B7/B8 |
| V04 | `POST /api/v1/vocabulary-drafts/{draftId}/regenerations` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L70) | Local Verified (C4.3/C4.4/C6.5A) | Deferred real AI; B7/B8 |
| V05 | `POST /api/v1/vocabulary-drafts/{draftId}/save` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L75) | Local Verified (C4.3/C4.4/C6.5A) | Deferred real AI; B7/B8 |
| V06 | `GET /api/v1/vocabulary-items/{itemId}` | Vocabulary | `AE` | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L100) | Local Verified (C4.3/C4.4/C6.5A) | Conditional local scope |
| V07 | `PATCH /api/v1/vocabulary-items/{itemId}` | Vocabulary | `AE` | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L110) | Local Verified (C4.3/C4.4/C6.5A) | Conditional local scope |
| V08 | `POST /api/v1/vocabulary-items/{itemId}/deletion-confirmations` | Vocabulary | `AE` | [HTTP](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L90) | Local Verified (C4.3/C4.4/C6.5A) | Blocked production deletion/B8 |
| V09 | `GET /api/v1/pronunciations` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L131) | Local Verified (C4.3/C4.4/C6.5A) | Deferred Cloud TTS/B7 |
| V10 | `POST /api/v1/pronunciation-requests` | Vocabulary | `AE` | [HTTP + Fixture](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts#L153) | Local Verified (C4.3/C4.4/C6.5A) | Deferred Cloud TTS/B7 |

## Library (7)

Evidence family: C2/C6.5A; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| L01 | `GET /api/v1/environments/{environmentId}/vocabulary` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L227) | Local Verified (C2/C6.5A) | Conditional local scope |
| L02 | `GET /api/v1/environments/{environmentId}/collections` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L80) | Local Verified (C2/C6.5A) | Conditional local scope |
| L03 | `POST /api/v1/environments/{environmentId}/collections` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L58) | Local Verified (C2/C6.5A) | Conditional local scope |
| L04 | `PATCH /api/v1/collections/{collectionId}` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L127) | Local Verified (C2/C6.5A) | Conditional local scope |
| L05 | `POST /api/v1/environments/{environmentId}/collection-memberships` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L189) | Local Verified (C2/C6.5A) | Conditional local scope |
| L06 | `DELETE /api/v1/collections/{collectionId}/items/{itemId}` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L156) | Local Verified (C2/C6.5A) | Conditional local scope |
| L07 | `POST /api/v1/collections/{collectionId}/deletion-confirmations` | Library | `AE` | [HTTP](../../BE/be-db/src/modules/library/collection.controller.ts#L110) | Local Verified (C2/C6.5A) | Blocked production deletion/B8 |

## Study (8)

Evidence family: C3; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| S01 | `POST /api/v1/environments/{environmentId}/study-sessions` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L64) | Local Verified (C3) | Conditional local scope |
| S02 | `GET /api/v1/study-sessions/{studySessionId}` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L98) | Local Verified (C3) | Conditional local scope |
| S02a | `POST /api/v1/study-sessions/{studySessionId}/questions/{questionId}/reveal` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L115) | Local Verified (C3) | Conditional local scope |
| S03 | `PUT /api/v1/study-sessions/{studySessionId}/questions/{questionId}/assessment` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L137) | Local Verified (C3) | Conditional local scope |
| S04 | `POST /api/v1/study-sessions/{studySessionId}/pause` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L169) | Local Verified (C3) | Conditional local scope |
| S05 | `POST /api/v1/study-sessions/{studySessionId}/completion` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L210) | Local Verified (C3) | Conditional local scope |
| S06 | `DELETE /api/v1/study-sessions/{studySessionId}` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/study.controller.ts#L231) | Local Verified (C3) | Conditional local scope |
| S07 | `GET /api/v1/environments/{environmentId}/practice-history` | Study | `AE` | [HTTP](../../BE/be-db/src/modules/study/practice-history.controller.ts#L28) | Local Verified (C3) | Conditional local scope |

## Progress (4)

Evidence family: C3; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| P01 | `GET /api/v1/environments/{environmentId}/progress/overview` | Progress | `AE` | [HTTP](../../BE/be-db/src/modules/progress/progress-overview.controller.ts#L27) | Local Verified (C3) | Conditional local scope |
| P02 | `GET /api/v1/environments/{environmentId}/progress/statistics` | Progress | `AE` | [HTTP](../../BE/be-db/src/modules/progress/progress-statistics.controller.ts#L29) | Local Verified (C3) | Conditional local scope |
| P04 | `GET /api/v1/me/learning-calendar` | Progress | `A` | [Internal](../../BE/be-db/src/modules/progress/learning-calendar.service.ts#L39) | Partial internal | Blocked HTTP/DTO |
| P05 | `PUT /api/v1/me/learning-timezone` | Progress | `A` | [Internal](../../BE/be-db/src/modules/progress/learning-calendar.service.ts#L119) | Local Verified internal | Blocked HTTP/B3 |

## Community (16)

Evidence family: C5.2/C5.4/C6.5C; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| U01 | `GET /api/v1/environments/{environmentId}/community/feed` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L41) | Local Verified internal | Blocked Rules/B8 |
| U02 | `GET /api/v1/community/posts/{postId}` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L72) | Local Verified internal | Blocked Rules/B8 |
| U03 | `POST /api/v1/environments/{environmentId}/community/posts` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L153) | Local Verified pending-only | Blocked Rules/B8/media |
| U04 | `PATCH /api/v1/community/posts/{postId}` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L168) | Local Verified pending-only | Blocked Rules/B8 |
| U05 | `POST /api/v1/community/posts/{postId}/deletion-confirmations` | Community | `C` | [Internal](../../BE/be-db/src/flows/community-deletion/community-deletion.flow.ts#L19) | Local Verified internal | Blocked Rules/B8 |
| U06 | `GET /api/v1/community/posts/{postId}/comments` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L91) | Local Verified internal | Blocked Rules/B8 |
| U07 | `POST /api/v1/community/posts/{postId}/comments` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L187) | Local Verified pending-only | Blocked Rules/B8/media |
| U08 | `PATCH /api/v1/community/comments/{commentId}` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-content.service.ts#L213) | Local Verified pending-only | Blocked Rules/B8 |
| U09 | `DELETE /api/v1/community/comments/{commentId}` | Community | `C` | [Internal](../../BE/be-db/src/flows/community-deletion/community-deletion.flow.ts#L40) | Local Verified internal | Blocked Rules/B8 |
| U10 | `PUT /api/v1/community/posts/{postId}/like` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | Local Verified internal | Blocked Rules/B8 |
| U11 | `DELETE /api/v1/community/posts/{postId}/like` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | Local Verified internal | Blocked Rules/B8 |
| U12a | `PUT /api/v1/community/posts/{postId}/bookmark` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | Local Verified internal | Blocked Rules/B8 |
| U12b | `DELETE /api/v1/community/posts/{postId}/bookmark` | Community | `C` | [Internal](../../BE/be-db/src/modules/community/community-feed.service.ts#L126) | Local Verified internal | Blocked Rules/B8 |
| U13a | `PUT /api/v1/me/blocked-accounts/{accountId}` | Community | `A` | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L42) | Local Verified (C5.2/C5.4/C6.5C) | Conditional B8 abuse/retention |
| U13b | `DELETE /api/v1/me/blocked-accounts/{accountId}` | Community | `A` | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L53) | Local Verified (C5.2/C5.4/C6.5C) | Conditional B8 abuse/retention |
| U14 | `GET /api/v1/me/blocked-accounts` | Community | `A` | [HTTP](../../BE/be-db/src/modules/community/community-block.controller.ts#L33) | Local Verified (C5.2/C5.4/C6.5C) | Conditional B8 abuse/retention |

## Moderation (4)

Evidence family: C5.3; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| U15 | `POST /api/v1/community/reports` | Moderation | `C` | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L111) | Local Verified internal | Blocked Rules/B8 |
| U16 | `GET /api/v1/me/moderation-cases` | Moderation | `A` | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L99) | Partial internal exact-case | Blocked HTTP/B8 |
| U17 | `POST /api/v1/moderation-cases/{caseId}/appeals` | Moderation | `A` | Absent | None | Blocked appeal/staff/B8 |
| U18 | `POST /api/v1/moderation-cases/{caseId}/decisions` | Moderation | `S-B8` | [Internal](../../BE/be-db/src/modules/moderation/moderation.service.ts#L165) | Local Verified fixture staff | Blocked staff/B8 |

## Profile (10)

Evidence family: C5.1; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| M01 | `GET /api/v1/me/profile` | Profile | `A` | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L26) | Partial Profile DTO (C5.1) | Conditional B8 policy/avatar |
| M02 | `GET /api/v1/community/profiles/{accountId}` | Profile | `C` | [Internal](../../BE/be-db/src/modules/profile/profile.service.ts#L87) | Partial attribution only | Blocked public/B8 |
| M03 | `POST /api/v1/me/profile/name-revisions` | Profile | `A` | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L39) | Local Verified (C5.1) | Conditional B8 publication/age |
| M04 | `POST /api/v1/me/profile/avatar-submissions` | Profile | `A` | Absent | None | Blocked policy/media/B8 |
| M05 | `DELETE /api/v1/me/profile/avatar` | Profile | `A` | Absent | None | Blocked policy/media/B8 |
| M06 | `POST /api/v1/me/age-declarations` | Profile | `A` | [HTTP](../../BE/be-db/src/modules/profile/profile.controller.ts#L54) | Local Verified (C5.1) | Conditional B8 publication/age |
| M07 | `GET /api/v1/policies/current` | Profile | `V` | Absent | None | Blocked policy/media/B8 |
| M08 | `POST /api/v1/me/community-rule-acceptances` | Profile | `A` | Absent | None | Blocked policy/media/B8 |
| M09 | `PATCH /api/v1/me/optional-consents` | Profile | `A` | Absent | None | Blocked policy/media/B8 |
| M10 | `POST /api/v1/me/age-reviews` | Profile | `A` | Absent | None | Blocked policy/media/B8 |

## Notifications (9)

Evidence family: C6.1/C6.3; exact route and DTO source is linked per implemented row.

| ID | B6 method/path | Owner | Guard | Implementation | Verification | Release gate |
| --- | --- | --- | --- | --- | --- | --- |
| N01 | `GET /api/v1/me/notification-preferences` | Notifications | `A` | [HTTP](../../BE/be-db/src/modules/notifications/notification-preference.controller.ts#L28) | Local Verified (C6.1/C6.3) | Conditional runtime source/delivery |
| N02 | `PATCH /api/v1/me/notification-preferences` | Notifications | `A` | [HTTP](../../BE/be-db/src/modules/notifications/notification-preference.controller.ts#L37) | Local Verified (C6.1/C6.3) | Conditional runtime source/delivery |
| N03 | `GET /api/v1/me/notifications` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L168) | Partial internal security-only | Blocked source/B8 |
| N04 | `GET /api/v1/me/notifications/unread-count` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L192) | Partial internal security-only | Blocked source/B8 |
| N05 | `PUT /api/v1/me/notifications/{notificationId}/read` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L199) | Local Verified internal | Blocked HTTP/B8 |
| N06 | `POST /api/v1/me/notifications/read-all` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/notification.service.ts#L211) | Local Verified internal | Blocked HTTP/B8 |
| N07 | `PUT /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L43) | Local Verified fixture only | Blocked key/device/B8 |
| N07a | `GET /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L84) | Local Verified fixture only | Blocked key/device/B8 |
| N08 | `DELETE /api/v1/me/devices/{deviceId}/push-binding` | Notifications | `A` | [Internal](../../BE/be-db/src/modules/notifications/device-binding.service.ts#L97) | Local Verified fixture only | Blocked key/device/B8 |

## Reconciliation

- B6 catalog: **107** unique IDs and unique method/path pairs; this matrix has **107** unique IDs. Static source match: **54 HTTP**, **27 internal without HTTP**, **26 absent**. B6 design classification remains 62 Required / 45 Conditional; it does not change these implementation counts.
- Four controller routes are outside the 107-operation business catalog: platform `GET /api/v1/health/live`, `GET /api/v1/health/ready`, Study `POST /api/v1/study-sessions/{studySessionId}/resume`, and Vocabulary `GET /api/v1/pronunciations/audio`. The last two need explicit B6/OpenAPI alignment; they are not silently counted as extra business operations.
- HTTP route presence is static evidence from decorators and registered modules. The [C7.1 report](PHASE_C7_1_BACKEND_COVERAGE_READINESS_AUDIT.md) evaluates DTO, authorization and production gaps; internal interfaces do not make a B6 HTTP operation complete.
