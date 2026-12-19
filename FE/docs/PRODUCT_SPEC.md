# LINGOLENS — Product discovery specification

**C7 Owner-accepted local overlay (2026-12-19):** The Backend [Final Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md) is **Conditional Pass for Scoped Phase D Local Integration**. The selected handoff remains 22 learning and eight B3-conditional Identity bootstrap APIs; 24 other HTTP routes are excluded. The unexplained Notification Preferences timeout is monitored local risk under [QG-01](PHASE_C7_4_BLOCKER_REGISTER.md), with historical Fail evidence preserved. This does not change product requirements, close B3/B8, verify AI/provider delivery, or complete Manual Verification. The earlier C7.4 Fail overlay below is a historical checkpoint; no Phase D code began in this documentation turn.

**C7.4 current-state overlay (2026-12-19; Owner review pending):** The Backend [Final Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md) is **Fail** because full PostgreSQL integration and HTTP E2E timed out in this run. C7.3 remains Owner Accepted — Scoped Local Verified for the prior fixture/local flow. The [Phase D handoff](PHASE_D_BACKEND_HANDOFF.md) limits planned local integration to 22 learning APIs and eight B3-conditional Identity bootstrap APIs; 24 other HTTP routes are excluded. This does not change the confirmed product requirements, close B3/B8, authorize Camera/AI production, or start Phase D. [Blocker Register](PHASE_C7_4_BLOCKER_REGISTER.md) keeps Manual Verification and provider/retention obligations open.

**Status:** Phase 0 product decisions and open questions, with a Phase A implementation snapshot below; not a final Backend/API contract. Phase A closed with Owner Accepted Conditional Pass on 2026-12-13. B1.1–B1.10 and Overall B1 closed with Owner Accepted Requirements Quality Gate Pass. B2 Functional Scope & Use Cases closed with Owner Accepted Quality Gate Pass in `PHASE_B2_FUNCTIONAL_SPEC.md`. B3 is Partially Completed — Owner-approved Deferral: Prisma ORM, Managed Authentication direction and Backend-owned opaque sessions are approved; the provider and Authentication gates remain Open, and CG-B3-01 has limited isolated evidence in `PHASE_B3_TECHNOLOGY_EVALUATION.md`. B4 is Completed — Owner Accepted Conditional Pass in `PHASE_B4_BACKEND_ARCHITECTURE.md` and `PHASE_B4_QUALITY_GATE.md`. B5 Database Design & ERD is Completed — Owner Accepted (Conditional Pass): the owner approved the 49-table design catalog and DB-09 policy; `PHASE_B5_QUALITY_GATE.md` records Owner Accepted Conditional Pass. B6 API Contracts is Completed — Owner Accepted (Conditional Pass) with 107 operations (62 Required, 45 Conditional), including S01/U07/M04 receipt use; see `PHASE_B6_API_CONTRACTS.md` and `PHASE_B6_QUALITY_GATE.md`. B7 AI Architecture & Provider Selection is Completed — Owner Accepted (Conditional Pass / Free-tier Development Scope); see `PHASE_B7_AI_ARCHITECTURE.md`, `PHASE_B7_FREE_TIER_RESEARCH.md` and `PHASE_B7_QUALITY_GATE.md`. B8 Security, Privacy & Infrastructure is Completed — Owner Accepted (Design Quality Gate: Conditional Pass) in `PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md`. Phase B Final Quality Gate is Conditional Pass for provider-independent C0 in `PHASE_B_FINAL_QUALITY_GATE.md`; C0 local Backend foundation is implemented. B3 Authentication and full B5/B6 product-database verification remain outstanding. Current approved product rules are in `PHASE_B1_DISCOVERY.md`; older open-question wording below is historical where those rules now resolve it.
**Workspace paths:** This file is at `FE/docs/PRODUCT_SPEC.md`; `lib/` and `docs/` paths below are relative to `FE/`.
**Evidence:** original product brief and nine Figma screenshots (2026-12-09), later references under `design-system/lingolens/references/`, current source, `docs/ARCHITECTURE.md`, and approved `design-system/lingolens/MASTER.md` v0.4.0.
**Scope:** product decisions and unresolved behavior, with current Phase A UI status for context. No Backend/API behavior is asserted.

## 1. Product summary

LINGOLENS is intended to help people learn English, Simplified Chinese, Japanese or Korean by scanning familiar objects with an AI camera, turning selected objects into vocabulary, and reviewing vocabulary with flashcards. Learning progress is presented separately for each language environment. The designs combine onboarding/authentication, language setup and switching, a progress dashboard, image recognition, vocabulary review and flashcard study.

The repository now contains Stage 1–11.1 Phase A UI and interactive previews. Welcome, Register and Login are production-entry presentation screens; EN/ZH learning screens, Community, Library, Profile, Theme Settings and Notifications are debug-and-opt-in previews. `lib/app/router/app_router.dart` owns the current routes; `docs/PROJECT_MAP.md` records verified topology. Production authentication, learning data, camera/AI, social operations and persistence remain Integration Pending. No feature is fully implemented. Feature-First + Clean Architecture (Data, Domain, Presentation) with Riverpod state/DI remains the required direction; presentation-only features do not need empty Data/Domain layers.

## 2. Evidence and confidence labels

- **Confirmed requirement:** stated in the user's request or project architecture instructions.
- **Confirmed product decision:** explicitly approved by the project owner in Phase 0.1.
- **Design-derived:** visible in the supplied mockups; useful for planning, not sufficient to establish hidden business behavior.
- **Open:** requires product-owner decision or a verified external contract.
- **Deferred:** intentionally outside the decision needed for the current phase; revisit before the dependent feature.
- All names, counts, XP, streaks, rank, confidence scores, sample people, words and progress shown in screenshots are illustrative fixtures, not production data.

## 3. Screen inventory and inferred journey

This table is the original Phase 0 nine-screen inventory. Later supplied references and implemented Phase A pages, including Login, Community, Library, Profile, Theme Settings and Notifications, are indexed in `docs/PROJECT_MAP.md` and `docs/DEVELOPMENT_ROADMAP.md`.

| Ref | Screen and purpose | Visible content / actions | Evidence and unresolved behavior |
|---|---|---|---|
| 01 | Welcome — explain camera-based language learning and offer entry | Brand, four language chips, illustration, “Bắt đầu học”, login | Current UI uses informational chips and opens Register/Login. Production post-auth entry still awaits authentication integration. |
| 02 | Register — create account | Name, email, password/confirmation, password hints, terms consent, Google registration, login link | Authentication and all three MVP methods are confirmed. Registration verification, password, account and completion rules are in `docs/PHASE_B1_DISCOVERY.md`; exact Terms/Privacy content is due before production. |
| 05 | Choose language — establish initial study environment | EN/ZH/JA/KO single choice, daily goal 5/10/20 words, continue | B1.2-01 confirms explicit language and goal selection, at most one environment per language, and consistent first creation/activation. B1.2-02 separately confirms 5/10/20 as allowed goal values with no automatic 10 default; what earns daily progress belongs to B1.7. |
| 06 / 08 | Home — summarize the current environment and suggest a next action | Greeting, active-language switcher, streak/XP/rank, camera hero, daily goal, review card, league/community previews, bottom navigation | EN/ZH debug preview destinations exist. B1.1/B1.2/B1.7 confirm entry, Goal/XP/Streak and environment rules; data integration remains pending. Rank/League fixtures are outside MVP. |
| 07 | Switch learning environment — choose another language without mixing its progress | Active environment, other environments and progress, add/switch action, isolation notice | B1.2-03 confirms one Backend-authoritative account-level active environment, deliberate switching, unsaved-work protection and failure/concurrency behavior. B1.2-04 confirms add/delete and no separate reset; B1.2-05 confirms owner-only summaries and active-context writes. B1.2 Requirements Quality Gate Pass is Owner Accepted. |
| 10 | AI object detection — choose one recognized object from a captured image | In-app camera preview precedes capture; after capture show the still image, bounding boxes/labels/confidence, detected-object list, one selected item, retake and generate actions | B1.3 confirms still capture, multi-object localization, uncertainty, retry and selection. Gallery/live detection are outside MVP; provider/contract and actual quality verification remain Deferred. Preview scores/counts are illustrative. |
| 11 | Vocabulary result — inspect and act on a generated entry | Language, confidence, part of speech, word, pronunciation/audio, Vietnamese meaning, example/translation, edit, save, add to set, study, scan another | One EN preview example is illustrative. B1.4/B1.5 confirm four-language content, review/save, duplicate handling and private Collections; provider/audio implementation and persistence remain Deferred. Part of speech or reading is displayed only when grounded. |
| 16 | Flashcard — practice recall and record self-assessment | Language, position/progress, front word/pronunciation/audio, flip hint, previous/next, “Chưa nhớ”/“Đã nhớ” | B1.6/B1.7 confirm content, source, session and result/progress rules; implementation remains pending. Adaptive Spaced Repetition is outside MVP. |

### Confirmed authentication and entry policy (Phase 0.1)

- Registration or login is required before creating a learning environment or using language-learning features. MVP has no Guest Mode.
- An unauthenticated user is routed to Welcome and Authentication.
- An authenticated user with no learning environment is routed to language and daily-goal selection.
- An authenticated user with at least one learning environment is routed to Home.
- Vocabulary, XP, streak, daily goals and flashcard progress are scoped to the account and to each learning environment. Switching languages preserves the prior environment's data and progress.
- Guest Mode may be reconsidered later; do not build guest-specific abstractions or behavior for MVP.
- MVP sign-in methods are Email/Password, Google Sign-In and Sign in with Apple. Implement in that order and verify all three before MVP acceptance. LINGOLENS account identity is independent of method; equal email alone never links accounts. Explicit linking rules are Confirmed in `docs/PHASE_B1_DISCOVERY.md`.
- Managed Authentication direction and Backend-owned opaque LINGOLENS sessions were selected in B3; the provider, detailed session storage and API contract remain Open for the applicable design/gates. XP/Streak formulas and B1.2 learning-environment rules are Confirmed in `docs/PHASE_B1_DISCOVERY.md`.

### Design-derived primary journey

Welcome → register/login → choose first language and goal → language-specific Home → Camera Preview → Capture Image → AI Object Detection → Detection Result → select one object → Generate Vocabulary → Vocabulary Result. From Detection Result, the learner may retake the image. B1.4–B1.7 confirm explicit vocabulary saving, Library/Collections, Flashcard/Quiz and progress rules after this handoff; the production integrations remain pending.

## 4. Candidate feature set and interactions

1. **Onboarding:** welcome presentation and entry choices.
2. **Authentication:** Register and Login presentation screens exist from later supplied references. B1.1 verification, recovery and session business rules are Confirmed; provider integration and production behavior remain pending implementation. Social sign-up is a visible affordance only.
3. **Learning environment:** language and daily-goal setup, environment listing, add and switch. This is the owner of active-language context and per-language separation policy.
4. **Home:** compose summaries from environment-scoped progress, goal, review and community/league information; provide bottom navigation destinations.
5. **Camera/recognition:** in-app preview, still capture, post-capture recognition, multi-object result, single-object selection and retake. Gallery and real-time detection are excluded from MVP. Camera coordinates and overlays must correspond to the displayed captured image.
6. **Vocabulary:** generation result, editing, saving and collection action. Do not treat AI confidence as correctness.
7. **Flashcard:** session display, flip, navigation and self-assessment.
8. **Collections, community, profile, notifications:** the original nine-screen set only hinted at these. Later Figma references and Stage 8.1–11.1 tasks supplied EN/ZH UI previews for Community, Vocabulary Library collections display, Profile, Theme Settings and Notifications. Collection/social/account/notification services and persistence remain Integration Pending; the preview layouts do not approve their production contracts.

### Reusable UI patterns suggested by the mockups

- Language chip/card and selected state; primary/outline/tonal action buttons; labeled form fields and visibility controls.
- Progress/stat cards and language-aware dashboard hero; review prompt and bottom navigation.
- Camera preview with selectable detection overlays plus an equivalent accessible candidate list.
- Vocabulary result card with audio control; flashcard with front/back and assessment actions.

These are design-analysis notes from Phase 0. Dart now includes approved design tokens/theme and the feature-independent `AppBottomNavigation` under `lib/core/design_system/`; the Notifications bell is reused from its feature. MASTER v0.4.0 remains the approved baseline. QG3.3 verified the shared navigation on Android debug EN Light/Dark; this is not production integration or release verification.

## 5. Requirements and state model

### Confirmed

- Flutter/Dart project, Feature-First + Clean Architecture (Data–Domain–Presentation), Riverpod for state and DI.
- MVP fully supports four learning languages: English (EN), Simplified Chinese (ZH), Japanese (JA) and Korean (KO). Each has an independent learning environment and progress.
- All four languages must support the core learning capabilities: AI Camera, vocabulary generation, pronunciation, vocabulary saving and flashcards.
- Delivery is phased in this order: EN vertical slice first; ZH next to validate environment/progress isolation; JA and KO after core flows are stable. This is sequencing, not reduced MVP language scope.
- Reuse the same features, shared components, domain logic and business flows where appropriate. Do not create four language-specific feature/source trees, hardcode an English-only architecture or add speculative abstractions. Support language-specific variation through justified configuration/data when implementation needs are verified.
- UI display language is Vietnamese only in the MVP. It is independent of the selected learning language and does not change when the learner switches environments.
- Build the localization foundation in the first app slice with Flutter's official `flutter_localizations`, `gen-l10n` and ARB resources, centralized under `lib/l10n/` or an architecture-approved equivalent. Keep static user-facing UI strings out of Widgets; support parameters and plurals where needed.
- Keep UI strings separate from vocabulary, learning content and API data. Do not put dynamic business data in ARB files, add UI-language selection, or create EN/ZH/JA/KO UI translations for MVP.
- UI text and layouts must support Vietnamese and the scripts used by all four learning languages, including content whose length varies.
- MVP targets Android and iOS phones, with consistent learning behavior and the same Design System. Web and desktop are out of scope.
- Both platforms must support the complete confirmed MVP core: AI Camera, vocabulary generation, pronunciation, vocabulary saving and flashcards.
- Use one Flutter source codebase. Develop and verify on Android first from the current Windows/VS Code setup; preserve iOS compatibility in source and technical choices, then complete iOS-specific configuration and verification on macOS/Xcode when available.
- Do not put platform-dependent behavior in Domain. Split platform implementation only for a verified technical difference; evaluate any chosen package against both Android and iOS and the project's Flutter version.
- Before marking platform-dependent features complete, check camera/gallery permissions where applicable, camera and app lifecycle, secure storage, TTS, safe areas/system insets, navigation/back behavior, responsive layout and multilingual script rendering. AI Camera requires a real-device check on each platform.
- Track platform state explicitly as **Implemented**, **Android Verified**, **iOS Pending Verification** or **iOS Verified**. Do not claim iOS verification without actually testing on iOS; MVP is complete only after both platforms meet their checks.
- Confirmed Camera flow: Home → Camera Preview → Capture Image → AI Object Detection → Detection Result → select one detected object → Generate Vocabulary → Vocabulary Result. Retake is available from Detection Result.
- Show Camera Preview to help frame the image; run AI only after capture on the still image. No real-time object detection or Gallery image selection in MVP.
- One captured image may contain multiple detected objects. Show the actual detection list and matching bounding boxes; learner selects one object for vocabulary generation. Do not hardcode sample counts, names or confidence values.
- Detection and vocabulary generation use the currently active learning environment. They must not change or mix other environments' data.
- Handle camera initialization/permission, ready, capture, AI processing, success, no objects, error, selected object and retake states. Prevent repeated capture/AI submissions while busy; invalidate old results after retake or environment change; dispose camera resources and respect camera/app lifecycle.
- Camera owns capture, detection-result presentation and object selection; Vocabulary owns vocabulary generation and its domain rules. Use app flow coordination/public contracts; Widgets do not call AI APIs, and one feature does not access another feature's Data Layer.
- Gallery selection and real-time detection are **Deferred** for possible future scope; do not create abstractions for them in MVP.
- Confirmed AI processing topology: Flutter Mobile App → LINGOLENS Backend → Cloud AI Provider. The app never calls the provider directly or contains its secret API key. Cloud processing requires Internet; network/service failures show an appropriate Vietnamese state and allow retry.
- Keep Object Detection (identify multiple objects and locations in the captured image) and Vocabulary Generation (create learning content for one selected object in the active environment) as distinct business responsibilities. They may share a provider, model or API; no technical split is assumed.
- The backend authenticates and validates requests, orchestrates AI, and normalizes provider responses. The app will communicate through a LINGOLENS Backend API contract; its details, backend framework/deployment architecture and provider remain open.
- Use HTTPS. Do not commit or log API keys, tokens, original images or other sensitive data. Validate image type, size and content before processing; remove unnecessary image metadata where appropriate; include duplicate-request controls, rate limiting and AI usage limits.
- Tell users clearly why the captured image is sent to Cloud and do not use it for a purpose outside the disclosed and appropriately accepted scope. B1.3 confirms active-image use and cleanup deadlines; deletion mechanisms, backup and provider data-retention terms remain Deferred to B7/B8 and Phase E verification.
- No on-device, hybrid or offline AI detection is included in MVP. These are **Deferred**; the AI flow requires Internet.
- Product concept: AI camera/object recognition → vocabulary → flashcards; learner-specific environments and progress per language.
- Authentication gate, no-guest MVP, post-auth routing, and account-plus-environment-scoped learning data are confirmed in §3.
- Switching environments preserves the prior environment's data and progress.
- Phase 0 discovery did not implement Dart or choose production integrations; subsequent Phase A UI work is tracked in `docs/DEVELOPMENT_ROADMAP.md`.
- Do not infer API contracts or turn sample screenshot content into production data.

### Design-derived, pending behavioral approval

- The mock shows 5/10/20 and marks 10 as recommended. B1.2-02 independently confirms those three goal values; the mock's recommended styling does not establish a default or a separate business rule.
- Recognition result permits choosing detected objects before vocabulary generation.
- Vocabulary actions include save, add to a set, start flashcards, and scan another object.
- Flashcards expose both “not remembered” and “remembered” responses.

### Confirmed language rollout and design scope

- Use the supplied EN and ZH Figma screens for their corresponding screen compositions and reuse the approved MASTER v0.4.0 baseline.
- Do not decide JA/KO accent colors, typography or distinct screen styling without approval. Their learning support is confirmed; their detailed visual treatment is not.
- Supporting four learning languages does not require four UI locales.
- Android and iOS phones are confirmed MVP targets, developed Android-first; web and desktop are excluded.

### Confirmed MVP UI localization

- Vietnamese is the single/default UI locale for MVP: menus, buttons, labels, guidance, navigation and user-facing messages/errors are Vietnamese.
- The active learning language and UI locale are independent; switching learning environments never changes the UI language.
- Use Flutter's official localization mechanism (`flutter_localizations`, `gen-l10n`, ARB) with centralized resources (proposed location `lib/l10n/`). Static UI copy belongs in localization resources; parameterized strings and plurals are supported where needed.
- Vocabulary, learning content and dynamic API/domain data are not UI translations and must not be stored in ARB resources.
- No UI-locale selector or non-Vietnamese UI translations are included in MVP.
- Layouts must tolerate variable text and render Vietnamese, Chinese, Japanese and Korean characters correctly.

### Deferred UI localization

- Additional UI locales and a UI-language selector are deferred beyond MVP. No EN/ZH/JA/KO interface translations are pre-created.

### Confirmed platform strategy

- One Flutter codebase targets Android and iOS phones with consistent behavior and Design System; no separate platform app source trees, web or desktop MVP.
- Develop and verify Android first in the current Windows/VS Code environment. Keep iOS compatibility in shared code and package choices; finish iOS-specific setup and verify on macOS/Xcode when available.
- Platform-specific implementation stays outside Domain and is introduced only for a real technical difference. Check package compatibility with Android, iOS and the project's Flutter version before choosing.
- Camera features require real-device verification on both platforms. Track `Implemented`, `Android Verified`, `iOS Pending Verification` and `iOS Verified` distinctly; MVP cannot be declared complete until both platforms pass.
- Minimum OS versions and camera/platform package choices remain **Open**.

### Open or deferred authentication details

- **Confirmed MVP methods:** Email/Password, Google Sign-In and Sign in with Apple; delivery order is Email/Password, Google, Apple. All three must be verified before MVP acceptance. Internal account identity is independent of method, and equal email alone never links accounts.
- **Phase B1 decision source:** `docs/PHASE_B1_DISCOVERY.md` records B1.1–B1.10 Owner Accepted Requirements Quality Gate Pass. `docs/PHASE_B1_OVERALL_QUALITY_GATE.md` records the Owner Accepted overall verdict and D01–D11. B2 use cases are in `docs/PHASE_B2_FUNCTIONAL_SPEC.md`. B3 approves Managed Authentication direction and opaque Backend session class; provider selection, API contract and detailed session storage strategy remain for later gates.
- **Deferred:** Guest Mode is not part of MVP; revisit only if product scope changes.
- The confirmed routing conditions do not prescribe a router package or route-guard implementation.

### Required UI states for later implementation planning

- **Auth:** idle, invalid fields, submitting, recoverable failure, success/next step; password visibility and consent state.
- **Environment setup/switch:** no selection, selected, saving/switching, success, failure; preserve Backend active state and unsaved work on failed switch, with the B1.2-03 owner-confirmed rules in `docs/PHASE_B1_DISCOVERY.md`.
- **Home:** loading, populated, zero/new learner, no due review, partial-data/error with retry.
- **Camera:** initialization/permission/ready, capture in progress, AI processing, detection success/no objects/error, one object selected, retake. Prevent duplicate operations and invalidate previous detections when the image or active environment changes.
- **Cloud AI:** offline/no connection, request in progress, backend/provider failure, timeout/retry (policy TBD); never show stale success after a failed or superseded request.
- **Vocabulary:** loading, populated, editable, audio unavailable/playing, unsaved/saved, duplicate, add-to-set state, operation failure.
- **Flashcard:** empty, front, back, previous/next boundary, assessment pending/recorded, loading/failure, completion.

State list comes from design and sensible UI completeness; exact labels, retry semantics and persistence require contracts. No AI result or success message should be fabricated to fill a screen.

## 6. Visual direction, responsive design and accessibility

The screenshots show a light, mobile-first, rounded-card interface: neutral canvas, violet brand actions, teal ZH treatment, compact language badges, persistent primary actions, and a five-destination bottom bar on home. MASTER v0.4.0 is approved as the MVP baseline; token values sampled from raster images remain approximate and are not exact Figma Inspect values. This approval made no token, typography, asset or brand changes. EN and ZH screen references are available; JA/KO must reuse the shared baseline where suitable, while any language-specific styling remains open. No page overrides exist.

The original exports are portrait mobile mockups; their exact device logical size, Figma variables, fonts and asset provenance are unknown. `AGENTS.md` now requires new or changed screens to support compact/standard/large phone widths, landscape and 200% text scaling with safe areas and keyboard insets. Tablet release scope remains open. These implementation rules do not establish exact Figma measurements.

### Reference consistency check

- No approved page overrides exist. `MASTER.md` v0.4.0 is the approved shared MVP baseline; it does not settle product behavior, exact Figma measurements or unapproved JA/KO styling.
- The screen 10 mockup says four objects were detected and shows four candidate chips (Cup, Laptop, Notebook, Pen), but only three bounding boxes are visible (Cup, Laptop, Notebook). Treat this as an illustrative count/overlay inconsistency; the confirmed requirement is that runtime count, list and boxes agree with actual recognition results. Do not invent a fourth box from the mockup. Other camera states (permission, capture, processing, empty/error and retake) need screen-state visual review before implementing those states.
- Screens 06 and 08 use distinct review CTA colors (teal in EN, violet in ZH), and the approved master documents these local variants. Preserve them; do not extrapolate new JA/KO palettes.
- No further direct conflict with the approved baseline was identified from the supplied nine screens. Exact Figma measurements, fonts and assets remain unverified.

Accessibility planning: semantic labels and states for icon controls, visible form labels/errors, large enough touch targets, focus visibility, text equivalents for detection boxes/progress, non-color-only selected/error/confidence communication, screen-reader order, dynamic text support, reduced-motion handling and safe-area-aware sticky controls. These are quality requirements for implementation; they have not been runtime-verified.

## 7. Decision register (historical questions with current status)

The questions below originated in Phase 0. Confirmed B1 decisions supersede the original open wording where noted; unresolved items remain with their named discovery or design receiver. The current decision source is `docs/PHASE_B1_DISCOVERY.md`.

### Product-critical

1. **Methods and B1.1 business rules confirmed:** Email/Password, Google Sign-In and Sign in with Apple; see `docs/PHASE_B1_DISCOVERY.md`. R1–R4 and B1.1 Requirements Quality Gate Pass are Owner Accepted. Provider and technical contracts remain open.
2. B1.2-01–05, B1.3-01–20 and B1.4–B1.10 decisions, with their individual and Overall B1 Requirements Quality Gate Pass, are Owner Accepted. See `docs/PHASE_B1_DISCOVERY.md` and `docs/PHASE_B1_OVERALL_QUALITY_GATE.md`.
3. **Resolved in B1.2/B1.7:** Daily Goal counts distinct vocabulary items with accepted learning results per learning day/environment; B1.7-01–16 and R1/R2 confirm timezone, day boundary and transition rules. Implementation mechanics remain for B2/B3.
4. **Resolved for LINGOLENS active images in B1.3:** image-use and active-copy cleanup deadlines are Confirmed. Provider/backup retention, deletion proof and mechanisms remain Deferred to B7/B8 and Phase E.
5. **Resolved for B1.3/B1.4 business behavior:** object detection, confidence/uncertainty presentation, failures and four-language vocabulary outcomes are Confirmed. AI contracts and provider selection remain Deferred to B7/system design.
6. **Resolved for requirements in B1.4:** language-specific vocabulary content, editing, pronunciation and media boundaries are Confirmed; provider and exact contracts remain for later design.
7. **Resolved for requirements in B1.4/B1.5/B1.6:** saving, duplicate handling, private Collections and study of saved items are Confirmed.
8. **Resolved for requirements in B1.6/B1.7:** Flashcard/Quiz content, selection, session lifecycle and result semantics are Confirmed. Adaptive Spaced Repetition is outside MVP.
9. **Resolved for learning progress and Community in B1.7/B1.8:** XP, Streak, due review, vocabulary states, Community feed and moderation business outcomes are Confirmed. Rank/League is outside the approved MVP; UGC operations and store review remain Deferred to B8/Phase E.

### Design/interaction

10. Which exact Figma values, fonts, illustration, avatar and original assets can be provided for higher-fidelity verification? MASTER v0.4.0 is approved as the MVP baseline; those precise references remain open.
11. Welcome chips are informational in the current UI, and its CTA opens Register while Login is a separate action. Do these UI choices need any change before production authentication integration?
12. What should the unprovided JA/KO home, scan permission, no-result, vocabulary-edit, production collection, flashcard-back and completion states look like? Login UI now has a supplied reference and implementation.
13. The four navigation destinations and central Camera action have debug preview routes and a shared widget. What are their production entry rules after authentication integration?
14. Are tablet and landscape layouts and Dark Mode required in the initial release? Phase A already has responsive and Light/Dark/System preview UI requirements.

### Technical / delivery

15. Which backend/auth/AI/storage/audio services are selected, and are there existing contracts or API documentation?
16. Stage 1 selected Riverpod and `go_router`; their current locked versions and app composition are recorded in `docs/PROJECT_MAP.md`. Production auth guard and session contracts remain open.
17. What are the minimum Android/iOS versions, analytics/telemetry policy and release acceptance owner? Tablet release requirements remain open.

## 8. Explicit non-decisions

This spec does not define endpoints, schemas, authentication provider/methods/session storage, backend framework/deployment architecture, AI provider/model/accuracy, image retention duration/deletion/provider terms, XP formula, league ranking, streak calculation, review scheduling, audio provider, image compression/size, confidence threshold, duplicate-detection policy, bounding-box format, timeout/retry policy, exact downstream navigation, production seed data, exact Figma measurements or future global token changes. Those require owner input or verified contracts. The authentication gate and initial post-auth routing, Vietnamese-only MVP UI locale and Flutter ARB localization foundation, four-language scope and rollout, Android+iOS phone target with Android-first verification, capture-first detection, backend-mediated Cloud AI topology and MASTER v0.4.0 baseline approval are confirmed.
