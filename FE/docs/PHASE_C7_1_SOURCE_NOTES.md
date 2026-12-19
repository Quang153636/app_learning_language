# C7.1 source notes — B6 operation inventory

**Checked:** 2026-12-19. This is a source ledger for the C7.1 audit, not an API implementation verdict. Primary sources are the [Owner Accepted B6 catalog](PHASE_B6_API_CONTRACTS.md), current Backend controllers and the increment evidence linked below. No Cloud service was queried.

## Catalog reconciliation

The B6 operation rows at [Identity](PHASE_B6_API_CONTRACTS.md), [Environment through Progress](PHASE_B6_API_CONTRACTS.md), [Community/Moderation](PHASE_B6_API_CONTRACTS.md) and [Profile/Notifications](PHASE_B6_API_CONTRACTS.md) contain **107 unique IDs and 107 unique method/path pairs**. A direct regex pass over the catalog rows at lines 71–217 found zero duplicate IDs and zero duplicate method/path pairs. The family inventory below accounts for every ID. B6's owner allocation is Identity 29 *including U19*, Environment 5, Camera 5, Vocabulary 10, Library 7, Study 8, Progress 4, Community 16, Moderation 4, Profile 10 and Notifications 9: **107** ([B6 final count](PHASE_B6_API_CONTRACTS.md)). The `I` prefix itself contains 28 IDs; U19 supplies Identity's twenty-ninth. `P03` was folded into L01 `reviewDue`; it is not a missing operation.

| B6 owner | Exact catalog IDs | Count | Source segment |
| --- | --- | ---: | --- |
| Identity & Access | I01–I18; I19a, I19b, I19c; I20a, I20b; I21, I22, I22a, I23a, I23b; U19 | 29 | [B6 Identity rows](PHASE_B6_API_CONTRACTS.md), [U19 row](PHASE_B6_API_CONTRACTS.md) |
| Learning Environment | E01–E05 | 5 | [B6 E rows](PHASE_B6_API_CONTRACTS.md) |
| Camera | C01–C05 | 5 | [B6 C rows](PHASE_B6_API_CONTRACTS.md) |
| Vocabulary | V01–V10 | 10 | [B6 V rows](PHASE_B6_API_CONTRACTS.md) |
| Library | L01–L07 | 7 | [B6 L rows](PHASE_B6_API_CONTRACTS.md) |
| Study | S01, S02, S02a, S03–S07 | 8 | [B6 S rows](PHASE_B6_API_CONTRACTS.md) |
| Progress | P01, P02, P04, P05 | 4 | [B6 P rows](PHASE_B6_API_CONTRACTS.md) |
| Community | U01–U11, U12a, U12b, U13a, U13b, U14 | 16 | [B6 U rows](PHASE_B6_API_CONTRACTS.md) |
| Moderation | U15–U18 | 4 | [B6 U rows](PHASE_B6_API_CONTRACTS.md) |
| Profile | M01–M10 | 10 | [B6 M rows](PHASE_B6_API_CONTRACTS.md) |
| Notifications | N01–N06, N07, N07a, N08 | 9 | [B6 N rows](PHASE_B6_API_CONTRACTS.md) |

For exact approved methods, paths, guards and response shapes, use the linked B6 row; the C7.1 coverage matrix should be the single audit copy of those 107 method/path pairs. B6's **62 Required / 45 Conditional** classification describes design obligations, not implementation or production verification ([B6 final count](PHASE_B6_API_CONTRACTS.md)).

## Backend source cross-check

The current `src/` tree has **58 Nest route decorators**. Two belong to non-B6 health endpoints (`GET health/live`, `GET health/ready`); two are supporting routes beyond the 107 B6 business operations: Study's guarded `POST study-sessions/:id/resume` and Vocabulary's scoped fixture `GET pronunciations/audio` ([Study controller](../../BE/be-db/src/modules/study/study.controller.ts), [Vocabulary controller](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts)). The latter is explicitly described as a B7/B8 conditional helper in the [C4.4 B6 overlay](PHASE_B6_API_CONTRACTS.md). The resume route is expressly pending B6/OpenAPI alignment in [C3 evidence](PHASE_C3_STUDY_PROGRESS.md). A decorator count alone is therefore not an operation coverage count; method/path matching and controller registration are required.

| Owner/source | What the source directly establishes | Test/evidence pointer |
| --- | --- | --- |
| Identity [controller](../../BE/be-db/src/modules/identity-access/auth.controller.ts), [module](../../BE/be-db/src/modules/identity-access/identity-access.module.ts) | Local I01/I03–I05/I10–I14 routes. Internal Account deletion is in [flow](../../BE/be-db/src/flows/account-deletion/account-deletion.flow.ts), with no I21 controller. | [Authentication foundation](PHASE_C_AUTHENTICATION_FOUNDATION.md), [C6.5D](PHASE_C6_5D_ACCOUNT_DELETION.md), [HTTP E2E](../../BE/be-db/test/auth.e2e-spec.ts) |
| Environment/Progress [controllers](../../BE/be-db/src/modules/learning-environment/environment.controller.ts), [E05 flow](../../BE/be-db/src/flows/environment-lifecycle/delete-environment.flow.ts), [calendar module](../../BE/be-db/src/modules/progress/learning-calendar.service.ts) | E01–E05 and P01/P02 are local HTTP. P04/P05 have calendar logic but no matching HTTP decorator; they need explicit contract/route readiness review. E05 production retains deletion gates. | [C1](PHASE_C1_ACCOUNT_ENVIRONMENT.md), [C3](PHASE_C3_STUDY_PROGRESS.md), [C6.5B](PHASE_C6_5B_LEARNING_ENVIRONMENT_DELETION.md) |
| Camera [controller](../../BE/be-db/src/modules/camera/camera.controller.ts), [module](../../BE/be-db/src/modules/camera/camera.module.ts) | C01–C05 local HTTP use fixture object detection in development/test. The default module binding is not Gemini runtime. | [C4.1](PHASE_C4_CAMERA_AI_FOUNDATION.md), [C4.2B](PHASE_C4_2B_GEMINI_PILOT_PREPARATION.md) and [Camera integration](../../BE/be-db/test/camera.int-spec.ts) |
| Vocabulary/Library [controllers](../../BE/be-db/src/modules/vocabulary/vocabulary.controller.ts), [Library controller](../../BE/be-db/src/modules/library/collection.controller.ts) | V01–V10 and L01–L07 local HTTP routes exist; generation and TTS are fixture/local. Source provenance, deletion and audio production gates remain distinct. | [C4.3](PHASE_C4_3_AI_VOCABULARY_GENERATION_SAVING.md), [C4.4](PHASE_C4_4_VOCABULARY_LIBRARY_COMPLETION.md), [C6.5A](PHASE_C6_5A_VOCABULARY_COLLECTION_DELETION.md) |
| Study [controller](../../BE/be-db/src/modules/study/study.controller.ts), [history controller](../../BE/be-db/src/modules/study/practice-history.controller.ts) | S01–S07 local HTTP plus extra resume helper; Quiz quality and performance are distinct from route existence. | [C3](PHASE_C3_STUDY_PROGRESS.md), [Study HTTP E2E](../../BE/be-db/test/auth.e2e-spec.ts) |
| Community [block controller](../../BE/be-db/src/modules/community/community-block.controller.ts), [content module](../../BE/be-db/src/modules/community/community.module.ts) | U13a/U13b/U14 are local HTTP. U01–U12 are internal-only or blocked; unpublished Rules deny runtime UGC. | [C5.2](PHASE_C5_2_COMMUNITY_FOUNDATION.md), [C5.4](PHASE_C5_4_COMMUNITY_FEED_INTERACTIONS.md), [C6.5C](PHASE_C6_5C_COMMUNITY_MEDIA_RETENTION_CLEANUP.md) |
| Moderation [module](../../BE/be-db/src/modules/moderation/moderation.module.ts), [service](../../BE/be-db/src/modules/moderation/moderation.service.ts) | U15/U16/U18 have internal harness methods; staff authority is deny-all at runtime, and no U15–U19 HTTP controller exists. | [C5.3](PHASE_C5_3_MODERATION_REPORT_FOUNDATION.md), [Moderation integration](../../BE/be-db/test/moderation.int-spec.ts) |
| Profile [controller](../../BE/be-db/src/modules/profile/profile.controller.ts), [module](../../BE/be-db/src/modules/profile/profile.module.ts) | M01/M03/M06 local HTTP; M01 is a partial private projection. M02/M04/M05/M07–M10 remain gated. | [C5.1](PHASE_C5_1_PROFILE_SETTINGS_FOUNDATION.md), [Profile integration](../../BE/be-db/test/profile.int-spec.ts) |
| Notifications [preference controller](../../BE/be-db/src/modules/notifications/notification-preference.controller.ts), [module](../../BE/be-db/src/modules/notifications/notification.module.ts) | N01/N02 local HTTP; N03–N06 internal Inbox methods; N07/N07a/N08 internal binding/delivery preparation only. | [C6.1](PHASE_C6_1_NOTIFICATION_FOUNDATION.md), [C6.3](PHASE_C6_3_NOTIFICATION_DELIVERY_DEVICE_MANAGEMENT.md) |

## Findings to carry into the C7.1 matrix

1. Use the B6 method/path as contract truth and the controller decorator as route truth. The extra Study resume and fixture audio helper need an explicit alignment/transport decision; they do not make the B6 inventory 109.
2. `I21` has internal Account lifecycle and PostgreSQL coverage, while I21/I22a/I23a HTTP and production stay Blocked. `I17` is a separate sign-in-method removal gate ([C6.5D evidence](PHASE_C6_5D_ACCOUNT_DELETION.md)).
3. C5 Community feed/content/moderation and C6 Notification Inbox/delivery have internal interfaces and tests, yet route exposure is intentionally absent. Count these as internal or conditional, never as HTTP-ready ([C5.4](PHASE_C5_4_COMMUNITY_FEED_INTERACTIONS.md), [C6 coverage](PHASE_C6_5D_ACCOUNT_DELETION.md)).
4. Historic Camera 71/72 integration and 22/23 E2E observations, plus the C6.5D 25/26 E2E intermittent candidate absence, remain open even though later runs pass ([C6.5D evidence](PHASE_C6_5D_ACCOUNT_DELETION.md)).
5. The B6 source overlays are chronological. Earlier lines that say an operation has not begun are historical where a later Owner Accepted C increment exists. Use [Roadmap](DEVELOPMENT_ROADMAP.md) and the latest phase evidence for verification status; use B6's catalog rows for the stable 107 operations.
6. P04/P05 have a `LearningCalendarService` implementation but no B6 HTTP route. The C7.1 matrix must distinguish internal calendar behavior from Flutter-ready reads and timezone mutation.
