# LINGOLENS — Development roadmap

**Status:** Proposed sequence for review after Phase 0. No implementation work is authorized by this roadmap.  
**Architecture:** Feature-First + Clean Architecture (Data, Domain, Presentation) + Riverpod. Use vertical slices; add layers only where a slice needs them.

## Planning principles

- Agree behavior, external contracts, and design references before implementing dependent slices.
- Build one observable user journey at a time, with UI, domain rules, data adapter (when a real source exists), Riverpod wiring and focused tests together.
- Prefer existing seams and the highest useful test seam. Do not add a repository/use case/abstraction solely to complete a folder template.
- Keep active language explicit in every language-scoped operation. One environment's data must not leak into another.
- Mock external dependencies at their public interface in tests. Never present mock AI/auth success as production behavior.
- AI traffic follows Flutter Mobile → LINGOLENS Backend → Cloud AI Provider. Keep provider SDKs/secrets out of Flutter; wait for the approved backend contract before implementing integration.
- Proposed architecture and stage ordering can change after owner decisions; this document does not choose backend/API or package contracts.

## Stage 0 — Product and contract decisions

**Goal:** Resolve the open items in `PRODUCT_SPEC.md` needed for the first end-to-end slice.

**Scope:** Confirmed auth gate, UI locale, Android+iOS phone targets, capture-first camera flow, backend-mediated Cloud AI topology and MASTER v0.4.0 approval are carried forward; decide initial environment/default goal; image retention/deletion and provider privacy terms; Backend API contract; AI provider/model; auth/storage contracts; vocabulary shape; save/collection behavior; flashcard session/assessment; definition of MVP metrics; exact Figma measurements and missing screen states. Minimum OS versions and feature packages remain open until their dependent stages.

**Features:** Product-level, no feature implementation.

**Prerequisites:** Phase 0 discovery docs reviewed by the owner.

**Acceptance criteria:** Decisions are labeled approved or explicitly deferred; first-slice user journey and data ownership are agreed; external services and contracts needed for that slice are documented; approved design baseline and remaining reference gaps are recorded.

**Tests:** Review the proposed acceptance cases against the approved behavior; no code tests.

**Definition of Done:** Product owner accepts the slice scope, unresolved dependencies are listed with owners, and no implementation detail is mistaken for an approved product rule.

## Platform verification strategy (applies to every implementation stage)

- Maintain one Flutter codebase and shared behavior/design across Android and iOS phones. Develop on Android first in the current Windows/VS Code environment; account for iOS compatibility when choosing SDK APIs and packages.
- For each feature, report one of these exact states: `Implemented`, `Android Verified`, `iOS Pending Verification`, `iOS Verified`. Do not infer device/platform verification from compilation on another platform.
- Verify and test each vertical slice on Android first. Complete iOS-specific project configuration and build/test on macOS/Xcode when available. Keep iOS pending explicitly until that evidence exists.
- Apply Android-first verification to the language rollout EN → ZH → JA → KO without creating a second platform codebase; then complete the corresponding iOS configuration and verification before MVP release sign-off.
- Camera and other hardware/lifecycle-dependent behavior require a real-device check on Android and iOS. Check applicable permissions, app/camera lifecycle, secure storage, TTS, system insets, back behavior, text/script rendering and responsive layouts.
- Do not put platform-specific logic in Domain. Add platform-specific implementation only for a demonstrated technical difference. Before selecting a package, verify Android and iOS support plus compatibility with the actual Flutter version.
- MVP release readiness requires the approved core feature checks on both platforms. Web and desktop are excluded.

## Stage 1 — App shell, localization foundation and design primitives

**Goal:** Establish only the stable app composition and reusable visual foundations needed by the first screens.

**Scope:** Root app/bootstrap, route approach, ProviderScope, Flutter localization setup (`flutter_localizations`, `gen-l10n`, ARB) with Vietnamese as the only MVP UI locale, centralized static UI copy under `lib/l10n/` or an approved equivalent, approved light theme/tokens, a few justified primitives, error/loading conventions, app and feature provider test overrides. Do not add other UI translations or a locale selector.

**Features:** `app`, `core/design_system`; no business feature layer unless a screen requires it.

**Prerequisites:** Confirmed Vietnamese-only MVP UI localization and Android+iOS phone scope; MASTER v0.4.0 approved as the MVP visual baseline; owner approval to begin Phase 1. Within this stage, verify the actual Flutter SDK and select compatible Riverpod/routing dependencies before implementation. Adding source changes or dependencies requires Phase 1 approval.

**Acceptance criteria:** App starts through the agreed composition root; routes can be exercised; generated Vietnamese strings resolve from ARB; static user-facing strings are not embedded in Widgets; parameters/plurals work where used; vocabulary/API content stays outside localization resources; UI locale remains independent of learning environment; theme uses approved master values; a provider can be overridden in a test; core imports no feature/app modules.

**Tests:** App bootstrap/route smoke test, Vietnamese localization lookup and parameter/plural cases, theme/token mapping, provider override and import-boundary review; verify dynamic vocabulary/API data is not treated as a UI translation; Android-first build/run and retain iOS compatibility with an iOS pending-verification status until macOS/Xcode checks are performed.

**Definition of Done:** `flutter analyze` and relevant tests pass; no feature business logic is embedded in core or app composition; no unused speculative abstractions remain.

**Stage 1 prior verification (2026-12-10, before quality-gate remediation):** The recorded Android shell checks were: static analysis and all four foundation tests passed; debug APK built, installed and launched on the Pixel 7 emulator (Android 17/API 37); runtime screenshot inspection found no clipping or safe-area overlap. This evidence applies to the pre-remediation test/token state and only to the foundation shell, not the Welcome, Register or Home product screens.

**Stage 1 post-remediation record (2026-12-10; superseded by Stage 2.1 below):** `test/app_test.dart` renders the actual Foundation Page at 320×640 with 200% text scaling and verifies its title, description, icon, scroll access, and absence of widget-test exceptions. `AppSpacing.section` matches the approved 24 px section gap. `flutter analyze` reported no issues and `flutter test` passed all four tests after remediation. Flutter 3.50.0, Dart 3.14.0, Python 3.15.2, and the UI UX Pro Max search script were verified in Codex. A temporary TDD smoke test produced the expected RED (`formatProgressLabel` undefined, exit 1) and GREEN (test pass, exit 0); the temporary file was removed. TDD readiness is READY; REFACTOR was not required. Android Verified remains based on the pre-remediation Pixel 7 debug build/run and screenshot inspection; no Android build/run was repeated after remediation. iOS remains pending macOS/Xcode. The router still disposes through `ref.onDispose`; a direct lifecycle regression test was not added and is non-blocking. Removal of unused `cupertino_icons` is deferred until official dependency resolution and is non-blocking.

**Implemented Stage 1 foundation:** `ProviderScope` app composition, overridable/disposable `GoRouter`, Vietnamese Flutter ARB localization, approved light theme/tokens, and ThemeData component styling. Stage 1 did not add Welcome, Register, Home or product feature behavior.

## Stage 2.1 — Welcome screen

**Status:** Implemented; Android Verified; iOS Pending Verification.

**Scope completed at Stage 2.1:** Recreated the supplied Welcome screen at `/`, using Vietnamese ARB strings, the approved visual tokens and responsive scrolling. The four learning-language chips are static display labels. At that stage, both entry buttons showed pending feedback. Stage 2.2 now routes “Bắt đầu học” to `/register`; the login action remains pending. The Figma illustration asset was unavailable, so a temporary generated replacement is included at `assets/images/welcome_illustration_temporary.png`.

**Verification:** `flutter test` and `flutter analyze` pass; Android debug build/run and screenshot inspection completed on Pixel 7 emulator (Android 17/API 37). iOS remains pending macOS/Xcode. The screen was compared with the supplied Welcome reference; composition and token direction were aligned, while illustration style differs and remains temporary.

**Stage 2.1 handoff:** At that point, Register/Login destinations and auth/session contracts were open. Stage 2.2 now adds Register only; Authentication integration and the login screen remain pending. The temporary Welcome illustration still needs replacement by an approved original asset.

## Stage 2.2 — Register screen

**Status:** Implemented; Android Verified; iOS Pending Verification.

**Scope completed:** Added `/register`; Welcome pushes to Register and the Register back button pops to Welcome. Implemented the four designed fields (name, email, password, confirmation), an initially unchecked terms-consent checkbox, inline Vietnamese validation, hidden-by-default password fields with visibility toggles, Google and login actions with pending-integration feedback, and responsive scrolling/focus traversal. No sample profile data is prefilled. Valid form submission reports that Authentication is not integrated and confirms no data was sent or saved. No account/session, API call, local persistence or authentication provider is created.

**Validation:** Name, email, password and confirmation are required; email receives basic format validation; confirmation must exactly match the entered password; consent must be selected. No minimum length, uppercase, digit or special-character password policy is enforced because that policy remains open. The screenshot’s green password-policy badges are omitted to avoid presenting an unapproved rule. The consent checkbox starts unchecked so the learner must make that choice. Terms/privacy labels show a pending message because their approved destinations/content are not available.

**Visual review:** Compared the default Register render with the supplied Figma 02 screenshot on Pixel 7 emulator (Android 17/API 37). Field order, hierarchy, colors, spacing and actions align closely. The original Figma icons are approximated with Material icons; no sample values are inserted. Captured default and validation-error states. Captured the keyboard-open state after enabling the emulator software keyboard; focused email remains visible and the form scrolls. No claim of pixel-perfect fidelity is made. iOS remains pending macOS/Xcode.

**Tests:** `flutter test` passes all 20 tests; `flutter analyze` reports no issues. Coverage includes push/pop navigation, required and malformed input, mismatched passwords, password visibility/value retention, valid submission pending feedback, Google/policy/login pending feedback, keyboard Next focus, and compact 320×480 layout at 200% text scaling with validation errors.

**Open for Authentication Integration:** Password policy; actual Terms of Service and Privacy Policy destinations/content; auth provider/session contract, server-side validation, registration and Google sign-in integrations. Do not create an authenticated session until those contracts are approved and implemented.
## Stage 2 — Welcome and account entry vertical slice

**Goal:** Let a new learner move from welcome into the agreed account flow and onward to initial setup.

**Scope:** Welcome, registration and login entry; field validation, policy consent, loading/failure/success; real auth integration only if selected and contracted.

**Features:** `onboarding`, `auth`, `app` flow coordination.

**Prerequisites:** Stage 1; the auth gate is confirmed (authentication required, no Guest Mode in MVP); before real integration, approve provider/session contract, terms/privacy destinations, success/verification behavior and assets.

**Acceptance criteria:** Unauthenticated users enter Welcome/Authentication; successful registration or login establishes valid authenticated state; users without an environment proceed to setup and users with one proceed to Home; required fields validate per approved rules; password controls and consent expose accessible state; failures preserve recoverable input. Google sign-in is real or omitted per separately approved scope.

**Tests:** Domain validation/policy tests as needed; form widget tests for invalid, submitting, failure and success; provider tests with fake auth interface; route tests for signed-out and signed-in paths.

**Definition of Done:** One full account-entry path is usable with deterministic test adapters; no credentials are logged; no fake production success or unapproved validation rule.

## Stage 3 — Initial learning environment setup

**Goal:** Create or select the learner's first language environment and agreed daily goal.

**Scope:** EN, Simplified Chinese (ZH), JA and KO language cards; goal selection, initial save/create, loading/error, route into the selected environment. Exact defaults remain open.

**Features:** `learning_environment`, `app`.

**Prerequisites:** Stage 2 is required because authentication gates environment creation; Stage 0 decisions for defaults, word-count meaning and environment persistence.

**Acceptance criteria:** The learner can select any of the four confirmed MVP learning languages; exactly one valid language is selected when required; chosen language and goal are persisted through the approved interface; navigation uses the resulting environment identity; retry does not create duplicates.

**Tests:** Domain rules for valid choices/defaults; widget tests for select/change/disabled/submitting; provider tests for success/failure/retry; route handoff test.

**Definition of Done:** New learner reaches the correct environment-aware home context without screenshot fixture data.

## Stage 4 — Environment-aware home and switching

**Goal:** Show a useful dashboard for the active environment and switch without mixing progress.

**Scope:** One shared language-aware dashboard composition, zero/loading/error states, goal/review summaries, active language selector, switch/add flows, bottom navigation destinations only as approved. EN/ZH use supplied screen references; JA/KO use shared composition without unapproved language-specific styling.

**Features:** `home`, `learning_environment`, `app`; later `community` only if approved.

**Prerequisites:** Stage 3; approved definitions/contracts for each displayed metric and destinations. Returning authenticated users with an existing environment resolve directly to Home.

**Acceptance criteria:** Every summary is keyed to the authenticated account and active environment; switching updates visible data consistently while preserving each environment's vocabulary, XP, streak, goal and flashcard progress; failed switch retains prior context; zero/no-review states are clear; all four language environments can use the shared composition without cross-language data leakage.

**Tests:** Provider tests for language-keyed data; widget tests for loading/zero/error/populated dashboard; behavior test that switching does not mix values; navigation tests for each in-scope destination.

**Definition of Done:** Supplied EN and ZH home variants render from the same state model; shared home composition accepts any of the four supported environments; real contract-backed or explicitly empty states are used, with no hardcoded sample stats.

## Stage 5 — Camera input and recognition selection

**Goal:** Obtain an image, recognize candidate objects through the selected service, and let the learner choose candidates.

**Scope:** In-app camera permission and preview, still-image capture, post-capture AI processing, multi-object overlays/list, single-object selection, retake, no-object/error/retry and busy states. Gallery selection and real-time detection are deferred. Complete and verify the first working language path in EN; keep the camera feature and recognition flow language-neutral so the confirmed ZH, JA and KO rollout can reuse it.

**Features:** `camera`, `app` flow; shared environment context.

**Prerequisites:** Stage 4; approved image transmission/retention notice and deletion policy; LINGOLENS Backend recognition request/response contract and provider choice; supported camera package/platform setup; overlay coordinate semantics.

**Acceptance criteria:** Camera preview and capture are available; a still image is sent only after capture via the LINGOLENS Backend over HTTPS; recognition can return multiple detections; displayed count/list/bounding boxes match actual results; the learner selects one object before handoff; retake is available; offline, no-object, timeout and service-error states are truthful and retryable per approved policy; repeated capture/request is blocked while busy; old results are cleared after retake or environment change; selected object and active environment pass through the approved Camera → Vocabulary flow; image is validated and sensitive image/auth data are not logged; no Gallery, on-device, hybrid or real-time detection behavior is included.

**Tests:** Pure coordinate mapping tests; single-selection/result state tests; permission/empty/offline/failure/busy widget states; provider tests for stale-result invalidation after retake/environment change; Backend contract tests with a deterministic Cloud AI adapter and controlled captured-image fixture; ensure no secret/original image is logged; real-device preview/capture/lifecycle verification on Android and iOS before declaring the camera feature fully verified.

**Definition of Done:** Still-image detection selection is reliable across supported preview geometry and platforms, stale and duplicate operations are prevented, and one selected-candidate contract can be passed to Vocabulary without crossing feature Data Layers.

## Stage 6 — Vocabulary generation and learner actions

**Goal:** Turn selected candidate(s) into inspectable vocabulary and support approved edit/save/collection actions.

**Scope:** Generation request/result, language-specific fields, confidence display, audio, edit, save, duplicate/failure feedback, collection action only if approved, scan another, flashcard handoff.

**Features:** `vocabulary`; optional `collections`; `app` orchestration.

**Prerequisites:** Stage 5; approved Backend-mediated vocabulary-generation contract, schema and language-specific field rules, edit policy, audio contract, persistence and duplicate semantics.

**Acceptance criteria:** Results correspond to the selected object and environment language; vocabulary generation is requested through the LINGOLENS Backend rather than a direct provider SDK; confidence is labeled without claiming certainty; missing fields/media degrade safely; edit/save outcomes reflect confirmed state; duplicate and failed operations are explicit; no unrequested sample result is shown. EN is the first end-to-end vertical slice; the shared feature supports language-specific data without an English-only domain contract.

**Tests:** Domain mapping/validation tests; repository adapter contract tests; controller tests for load/error/edit/save/duplicate; widget tests for audio unavailable and action feedback; flow test for selected object to result.

**Definition of Done:** One real generated entry can be reviewed and the approved actions operate end-to-end behind tested interfaces.

## Stage 7 — Flashcard study vertical slice

**Goal:** Study an approved vocabulary source, reveal card content, navigate and record self-assessment.

**Scope:** Session start, front/back, audio, previous/next, assessment, progress, completion/empty/error states and return path.

**Features:** `flashcard`; `vocabulary` public session source; `app` orchestration.

**Prerequisites:** Stage 6 or an independently approved saved-vocabulary session source; defined back face, ordering, answer persistence, session end and scheduling policy.

**Acceptance criteria:** Session contains only intended language/content; flip exposes agreed fields; navigation respects boundaries; one assessment action is recorded once despite rapid taps; progress/completion reflects session state; scheduling behavior matches approved rules. Complete EN first, then reuse the same session feature for the confirmed ZH, JA and KO rollout.

**Tests:** Session/domain tests for boundaries and assessment idempotence; provider tests for loading/failure/persistence; widget tests for front/back/controls/accessibility; flow test from vocabulary result and from due-review entry where in scope.

**Definition of Done:** A complete finite session can start, progress, record answers and terminate according to agreed rules without fabricated persistence.

## Stage 8 — Complete language coverage and release readiness

**Goal:** Complete the confirmed four-language MVP in the approved rollout order, then verify approved remaining destinations and the end-to-end product.

**Scope:** After EN, extend the same camera, vocabulary generation, pronunciation, save and flashcard flows to ZH, then JA, then KO. Validate language-specific content/scripts and independent environment progress. Also implement only approved remaining destinations (learning tab, collections, community, profile, notifications), account recovery/verification, platform layouts and telemetry as approved. Keep Vietnamese as the sole UI locale; additional UI locales and a UI-language selector are deferred. Do not select JA/KO colors, typography or distinct styling without design approval.

**Features:** Add `collections`, `community`, `profile` only when scope and contracts justify them; reuse existing modules for small capabilities.

**Prerequisites:** Prior slices as needed and explicit scope for each destination.

**Acceptance criteria:** Each of EN, ZH (Simplified), JA and KO completes the core learning path: AI Camera, vocabulary generation, pronunciation, saving vocabulary and flashcard study. The same feature/domain flows are reused; language variation is configured from verified requirements; account/environment isolation and switching preserve progress. Core checks pass on Android and iOS phones, with real-device checks for AI Camera on both. All in-scope navigation has a meaningful destination; JA/KO scripts render correctly without invented visual themes; accessibility, responsive, privacy, offline/slow-network and error expectations are met; no placeholder control implies unavailable functionality.

**Tests:** Full approved route coverage; per-language integration/contract tests in order EN → ZH → JA → KO; regression tests proving shared flows and environment isolation; script/pronunciation/TTS checks against approved language data; accessibility and device matrix checks; Vietnamese-only UI localization checks; visual comparisons at documented states/viewports. Do not treat four separate duplicated feature implementations as language coverage.

**Definition of Done:** Product owner/reviewer accepts the declared MVP checklist; `flutter analyze`, relevant `flutter test`, Android and iOS build/run checks, integration checks and per-platform real-device checks for AI Camera pass in the chosen CI/device matrix. Report platform statuses explicitly; do not mark MVP complete while any required iOS verification remains pending. Record outstanding issues.

## Dependency overview

```text
Stage 0 decisions
  → Stage 1 app shell
    → Stage 2 auth/entry
      ├─ no environment → Stage 3 setup ─┐
      └─ has environment ────────────────┴→ Stage 4 Home
                                              → Stage 5 camera/recognition
                                                → Stage 6 vocabulary
                                                  → Stage 7 flashcards
                                                    → Stage 8 approved remaining scope/release
```

Authenticated returning users with an existing environment may enter Stage 4 without repeating setup. Guest Mode is excluded from MVP. The four-language MVP rollout is EN → ZH → JA → KO; EN is the first end-to-end vertical slice and ZH validates multi-environment isolation before proceeding. If flashcards can use unsaved vocabulary, the first flashcard slice may branch from Stage 6 according to the agreed rule. Each stage can be reviewed independently; later stages must not be treated as approved implementation scope merely because their dependency is complete.

## First implementation recommendation

After the owner resolves remaining Stage 0 decisions, start with **Stage 1 only as a small enabling slice** if app composition/provider setup is needed, then implement **Stage 2 → Stage 3 → Stage 4** as the first learner-visible path. The authentication gate and route conditions are confirmed. The camera-to-vocabulary loop is the product's differentiator, but it depends on AI, privacy, language schema and persistence contracts; do not choose it as the first build slice until those are confirmed.
