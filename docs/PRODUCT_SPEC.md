# LINGOLENS — Product discovery specification

**Status:** Phase 0 product decisions and open questions, with a Phase A implementation snapshot below; not a final Backend/API contract. Phase A remains open until QG4.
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
| 02 | Register — create account | Name, email, password/confirmation, password hints, terms consent, Google registration, login link | Authentication is required (confirmed). Field validation, verification, provider integration, policy documents and supported methods are open. |
| 05 | Choose language — establish initial study environment | EN/ZH/JA/KO single choice, daily goal 5/10/20 words, continue | Authentication is required before environment creation (confirmed). Default language/goal and what a daily “word” counts as remain open. |
| 06 / 08 | Home — summarize the current environment and suggest a next action | Greeting, active-language switcher, streak/XP/rank, camera hero, daily goal, review card, league/community previews, bottom navigation | EN/ZH debug preview destinations now exist; production entry/navigation policy, data source and metric definitions remain open. |
| 07 | Switch learning environment — choose another language without mixing its progress | Active environment, other environments and progress, add/switch action, isolation notice | Per-environment progress preservation is confirmed. Whether switching requires confirmation, how another environment is initialized, and failure behavior need confirmation. |
| 10 | AI object detection — choose one recognized object from a captured image | In-app camera preview precedes capture; after capture show the still image, bounding boxes/labels/confidence, detected-object list, one selected item, retake and generate actions | Confirmed capture-first flow; no real-time detection or gallery input in MVP. Recognition provider, confidence policy, detection contract and retry policy remain open. |
| 11 | Vocabulary result — inspect and act on a generated entry | Language, confidence, part of speech, word, pronunciation/audio, Vietnamese meaning, example/translation, edit, save, add to set, study, scan another | One EN example only. Multiple results, translations, audio source, editing limits, duplicate save handling, set behavior and persistence are open. |
| 16 | Flashcard — practice recall and record self-assessment | Language, position/progress, front word/pronunciation/audio, flip hint, previous/next, “Chưa nhớ”/“Đã nhớ” | Back face content, session ordering, completion/empty states, assessment persistence and any scheduling algorithm are open. |

### Confirmed authentication and entry policy (Phase 0.1)

- Registration or login is required before creating a learning environment or using language-learning features. MVP has no Guest Mode.
- An unauthenticated user is routed to Welcome and Authentication.
- An authenticated user with no learning environment is routed to language and daily-goal selection.
- An authenticated user with at least one learning environment is routed to Home.
- Vocabulary, XP, streak, daily goals and flashcard progress are scoped to the account and to each learning environment. Switching languages preserves the prior environment's data and progress.
- Guest Mode may be reconsidered later; do not build guest-specific abstractions or behavior for MVP.
- Authentication provider, token storage, API contract, XP/streak formulas and other learning rules remain **Open**.

### Design-derived primary journey

Welcome → register/login → choose first language and goal → language-specific Home → Camera Preview → Capture Image → AI Object Detection → Detection Result → select one object → Generate Vocabulary → Vocabulary Result. From Detection Result, the learner may retake the image. Vocabulary save and subsequent flashcard rules remain owned by the Vocabulary/Flashcard decisions. This Camera-to-Vocabulary handoff is confirmed; later learning behavior remains open where not yet specified.

## 4. Candidate feature set and interactions

1. **Onboarding:** welcome presentation and entry choices.
2. **Authentication:** Register and Login presentation screens exist from later supplied references. Verification, recovery, provider integration and production session behavior remain open; social sign-up is a visible affordance only.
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
- Tell users clearly why the captured image is sent to Cloud and do not use it for a purpose outside the disclosed and appropriately accepted scope. Data minimization is the confirmed direction: avoid long-term original-image storage by default and keep copies temporarily only as required for processing. Exact retention period, deletion mechanism and provider data-retention terms remain open.
- No on-device, hybrid or offline AI detection is included in MVP. These are **Deferred**; the AI flow requires Internet.
- Product concept: AI camera/object recognition → vocabulary → flashcards; learner-specific environments and progress per language.
- Authentication gate, no-guest MVP, post-auth routing, and account-plus-environment-scoped learning data are confirmed in §3.
- Switching environments preserves the prior environment's data and progress.
- Phase 0 discovery did not implement Dart or choose production integrations; subsequent Phase A UI work is tracked in `docs/DEVELOPMENT_ROADMAP.md`.
- Do not infer API contracts or turn sample screenshot content into production data.

### Design-derived, pending behavioral approval

- Initial daily goal choices shown are 5, 10, 20 words; the mock marks 10 as recommended.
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

- **Open before real auth integration:** authentication provider, supported sign-in methods, verification/recovery behavior, API contract and token/session storage.
- **Deferred:** Guest Mode is not part of MVP; revisit only if product scope changes.
- The confirmed routing conditions do not prescribe a router package or route-guard implementation.

### Required UI states for later implementation planning

- **Auth:** idle, invalid fields, submitting, recoverable failure, success/next step; password visibility and consent state.
- **Environment setup/switch:** no selection, selected, saving/switching, success, failure; preserve the prior active environment on a failed switch (recommended by architecture/master, pending product confirmation).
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

## 7. Open decisions (resolve before dependent implementation)

### Product-critical

1. Which authentication methods, account recovery and verification flows are in scope? Is Google sign-up in the MVP, as the mockup suggests?
2. What exactly is a learning environment: can an account have multiple environments for one language? Can learners remove/reset one? What default language/goal is selected?
3. Does “words per day” count generated, saved, learned or reviewed vocabulary? What timezone/day-boundary and completion rules apply?
4. What image-retention duration and deletion mechanism apply, and what provider data-retention terms are acceptable?
5. What input/output contract, confidence display and failure behavior are expected from AI recognition and vocabulary generation for all four languages? Which Cloud AI provider owns the service contract?
6. What does a vocabulary entry contain per language (script, romanization/pronunciation, POS, translations, examples, media)? Which fields can a learner edit?
7. What are save/duplicate and collection semantics? Are collections in Phase 1? Can vocabulary be studied before being saved?
8. What does a flashcard back show? How are cards selected/ordered, what happens at session end, and how are “remembered/not remembered” answers persisted? Is any spaced repetition explicitly required?
9. What are definitions and sources for streak, XP, rank/league, due review and community counts? Are these in the first release?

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
