# LINGOLENS — Development roadmap

**Status:** UI-First strategy approved on 2026-12-11. Phase A is the current priority; each implementation task still requires its own screen scope. Phases B–E and Stage 2.4 are deferred as described below.
**Architecture:** Feature-First + Clean Architecture (Data, Domain, Presentation) + Riverpod. Use vertical slices; add layers only where a slice needs them.

## Planning principles

- In Phase A, build and verify the supplied screen UI, confirmed interactions, accessibility, localization and responsive behavior before production Backend requirements and integration.
- Keep UI implementation/verification separate from production integration and full-feature completion. A rendered prototype does not complete its underlying product feature.
- Retain confirmed product requirements when their implementation moves to a later phase. Resolve only decisions that materially affect the screen being implemented; defer Backend discovery to Phase B.
- Keep mock preview fixtures isolated from production data and from Domain/API contracts. Do not fake authentication, AI or persistence success in production flows.
- Prefer existing seams and the highest useful test seam. Do not add a repository/use case/abstraction solely to complete a folder template.
- Keep active language explicit in every language-scoped operation. One environment's data must not leak into another.
- AI traffic follows Flutter Mobile → LINGOLENS Backend → Cloud AI Provider. Keep provider SDKs/secrets out of Flutter; wait for the approved backend contract before implementing integration.
- Phase order may change only through an owner decision; this roadmap does not choose Backend/API, database or provider contracts.

## Delivery status vocabulary

- **UI Implemented:** the screen or interaction exists in source.
- **UI Verified:** its specified visual states and interactions were checked at a documented viewport/platform; report unverified platforms separately.
- **Integration Pending:** production data/services/contracts are not connected.
- **Feature Fully Implemented:** approved UI, business behavior, integrations and required verification are complete. UI status alone never implies this state.

## Deferred requirements and system decisions

The former Stage 0 open decisions are inputs to Phase B, not prerequisites for unrelated Phase A screens. Confirmed decisions remain in `docs/PRODUCT_SPEC.md` and `docs/ARCHITECTURE.md`; deferred choices include the auth provider/session and secure storage contract, initial environment/daily-goal defaults, Backend/API and database design, AI provider/model and image retention, vocabulary schema, metrics, save/collection behavior, and flashcard assessment/scheduling. Resolve each before the dependent integration or production feature, not through a broad Backend interview during UI work.

## Platform verification strategy (applies to every implementation stage)

- Maintain one Flutter codebase and shared behavior/design across Android and iOS phones. Develop on Android first in the current Windows/VS Code environment; account for iOS compatibility when choosing SDK APIs and packages.
- Track platform evidence separately from product delivery status: `Android Verified`, `iOS Pending Verification`, and `iOS Verified` do not by themselves mean UI verified or feature complete. Do not infer device/platform verification from compilation on another platform.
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

## Stage 2.1 — Welcome screen (completed history)

**Status:** UI Implemented; UI Verified on Android; iOS Pending Verification; Integration Pending; Feature Fully Implemented: No.

**Scope completed at Stage 2.1:** Recreated the supplied Welcome screen at `/`, using Vietnamese ARB strings, the approved visual tokens and responsive scrolling. The four learning-language chips are static display labels. At that stage, both entry buttons showed pending feedback. Stage 2.2 later routed “Bắt đầu học” to `/register`, and Stage 2.3 connected Login. The Figma illustration asset was unavailable, so a temporary generated replacement is included at `assets/images/welcome_illustration_temporary.png`.

**Verification:** `flutter test` and `flutter analyze` pass; Android debug build/run and screenshot inspection completed on Pixel 7 emulator (Android 17/API 37). iOS remains pending macOS/Xcode. The screen was compared with the supplied Welcome reference; composition and token direction were aligned, while illustration style differs and remains temporary.

**Stage 2.1 handoff:** At that point, Register/Login destinations and auth/session contracts were open. Stage 2.2 now adds Register only; Authentication integration and the login screen remain pending. The temporary Welcome illustration still needs replacement by an approved original asset.

## Stage 2.2 — Register screen (completed history)

**Status:** UI Implemented; UI Verified on Android; iOS Pending Verification; Integration Pending; Feature Fully Implemented: No.

**Scope completed:** Added `/register`; Welcome pushes to Register and the Register back button pops to Welcome. Implemented the four designed fields (name, email, password, confirmation), an initially unchecked terms-consent checkbox, inline Vietnamese validation, hidden-by-default password fields with visibility toggles, Google and login actions with pending-integration feedback, and responsive scrolling/focus traversal. No sample profile data is prefilled. Valid form submission reports that Authentication is not integrated and confirms no data was sent or saved. No account/session, API call, local persistence or authentication provider is created.

**Validation:** Name, email, password and confirmation are required; email receives basic format validation; confirmation must exactly match the entered password; consent must be selected. No minimum length, uppercase, digit or special-character password policy is enforced because that policy remains open. The screenshot’s green password-policy badges are omitted to avoid presenting an unapproved rule. The consent checkbox starts unchecked so the learner must make that choice. Terms/privacy labels show a pending message because their approved destinations/content are not available.

**Visual review:** Compared the default Register render with the supplied Figma 02 screenshot on Pixel 7 emulator (Android 17/API 37). Field order, hierarchy, colors, spacing and actions align closely. The original Figma icons are approximated with Material icons; no sample values are inserted. Captured default and validation-error states. Captured the keyboard-open state after enabling the emulator software keyboard; focused email remains visible and the form scrolls. No claim of pixel-perfect fidelity is made. iOS remains pending macOS/Xcode.

**Tests:** `flutter test` passes all 20 tests; `flutter analyze` reports no issues. Coverage includes push/pop navigation, required and malformed input, mismatched passwords, password visibility/value retention, valid submission pending feedback, Google/policy/login pending feedback, keyboard Next focus, and compact 320×480 layout at 200% text scaling with validation errors.

**Open for Authentication Integration:** Password policy; actual Terms of Service and Privacy Policy destinations/content; auth provider/session contract, server-side validation, registration and Google sign-in integrations. Do not create an authenticated session until those contracts are approved and implemented.

## Stage 2.3 — Login screen (completed history)

**Status:** UI Implemented; UI Verified on Android; iOS Pending Verification; Integration Pending; Feature Fully Implemented: No.

**Scope completed:** Added `/login` with Welcome → Login and Register → Login push actions; Login → Register replaces the current destination to avoid growing an auth-navigation loop. Back navigation returns through the existing stack and falls back to Welcome for direct route access. The screen follows supplied Figma 03 with email/password, remember-me checkbox, forgot-password action, login CTA, Google and Apple actions, and register link. The remember-me control is screen-local only and does not persist credentials or preferences. Email validation uses the same basic auth validator as Register; password is required without adding a complexity policy. Password is hidden by default and has a visibility toggle. Social/recovery actions give explicit pending-integration feedback. A valid login form reports that no request was sent and no session was created.

**Visual review:** Compared default Login with the supplied Figma 03 at a comparable phone viewport on Pixel 7 emulator (Android 17/API 37). Field order, hierarchy, violet primary action, outlined providers and bottom registration link follow the reference. Brand icon assets were unavailable: the Google mark is represented by a colored “G” and Apple by a generic phone icon. No sample email or password is prefilled. The checked remember-me state follows the screenshot but remains local; no persistence behavior is implied. Captured default, validation-error and keyboard-open states. No pixel-perfect claim is made; iOS remains pending macOS/Xcode.

**Verification:** `flutter analyze` reports no issues; `flutter test` passes all 30 widget tests. Coverage includes Welcome/Register/Login navigation, fallback back behavior, form required/malformed input, valid submission pending feedback, password visibility, remember-me toggle, provider/recovery pending feedback, keyboard focus traversal, and 320×640 at 200% text scale without overflow. Android debug build/run and three Login screenshots were checked on Pixel 7 emulator. `git diff --check` passes.

**Reused behavior:** `Auth` keeps the basic email-shape validator in `presentation/validators/auth_validators.dart`; Login and Register use it with separate localized field messages. Each screen retains its own form composition and local state; no shared widget was introduced solely because both screens contain form controls.

**Open before Authentication Integration (Stage 2.4):** Choose an authentication provider and approve its request/session contract, secure credential/session storage, server-side validation and error mapping, remember-me semantics, success/verification behavior, forgot-password flow, and Google/Apple OAuth scope. Confirm terms/privacy destination and content before real registration consent. No API, OAuth, password reset, token, account, storage or session behavior is implemented in Stage 2.3.
## Stage 2.4 — Authentication Integration (deferred)

**Status:** Deferred until Phase D. This decision changes delivery order only; the confirmed MVP authentication gate and its requirements remain in force.

**Review point:** Revisit when Phase A UI is complete and Phase B has approved the auth provider, request/session contract, secure storage, server validation/error mapping, remember-me meaning, success/verification flow, policy documents and Google/Apple scope. Do not run a broad Backend interview during Phase A.

**Integration scope when resumed:** Connect the existing Welcome/Register/Login screens to the approved auth contract, establish real session state, implement the confirmed router gate and route successful sign-in/registration according to whether a learning environment exists. Preserve form input on recoverable errors; never log credentials or create a fake production session.

## Phase A — UI & Interactive Prototype (current)

**Goal:** Implement and verify the remaining approved Figma-backed screens before production service integration.

**Screen sequence:**

1. **Choose Language and Daily Goal — Figma 05:** initial learning-environment setup screen. Include the daily-goal selector only as specified by this reference. Values/defaults used for preview are fixtures, not confirmed product defaults.
2. **Home — Figma 06 EN and 08 ZH:** one shared composition for the supplied language variants. Use preview fixtures for illustrative metrics and provide zero/loading/error states. Do not invent JA/KO-specific styling; reuse shared rules until approved references exist.
3. **Switch Learning Environment — Figma 07:** select/cancel/confirm interactions and independent progress previews. Do not persist or imply a production environment switch.
4. **AI Camera and Detection Result — Figma 10:** implement only states supported by the approved reference, including capture/result presentation and selection interactions. Do not fabricate AI results as production output.
5. **Vocabulary Result — Figma 11:** present the designed vocabulary content and local preview actions with clearly isolated fixture data.
6. **Flashcard — Figma 16:** front/back, navigation and visual assessment states as specified by the reference; do not implement scheduling or persistence rules without approval.
7. **Other MVP UI:** add a destination only when an approved reference and scope exist. A bottom-navigation label or card does not by itself approve a new screen or business feature.

Welcome (01), Register (02) and Login (03) are already UI Implemented and UI Verified on Android; their production Authentication Integration remains pending. Screen 04 and other missing references are not inferred as new screens.

**Preview and data:** Use isolated Presentation preview fixtures for mock content and loading/error/empty/populated states. The proposed `kDebugMode` GoRouter preview index/routes are documented in `docs/ARCHITECTURE.md` but are not implemented or approved for source changes. A future task must authorize their implementation; production routes must not gain an auth bypass or Guest Mode.

**Acceptance:** Each supplied screen matches the current reference at a documented viewport, has localized and accessible controls, supports compact/large-text/keyboard states, and exposes only approved interactions. Widget tests cover important behavior; Android runtime/screenshots are compared with Figma. Report UI Implemented, UI Verified, Integration Pending and platform status separately. Do not mark product features fully implemented from prototype completion.

## Phase B — Requirements & System Design (deferred)

**Goal:** Resolve only the requirements and contracts needed to build and integrate the approved product features.

**Scope:** Carry forward unresolved items from the former Stage 0 and `docs/PRODUCT_SPEC.md`: Authentication provider and session/secure-storage contract; Terms/Privacy content; initial language and daily-goal defaults; vocabulary and pronunciation shape; account/environment data ownership; save/collection behavior; flashcard source/order/assessment; MVP metrics; image retention/deletion and cloud-provider privacy; Backend framework/deployment; API contracts; AI provider/model; and applicable platform/package requirements.

**Acceptance:** Mark decisions Confirmed, Open or Deferred; record owners and the phase/stage that needs each one. Keep the confirmed requirements intact and do not make UI implementation wait on unrelated Backend choices.

## Phase C — Backend Development (deferred)

**Goal:** Implement the approved LINGOLENS Backend contracts and business rules.

**Scope:** Select the Backend framework, database and deployment when authorized; implement authentication and account/session endpoints, environment/progress persistence, and Backend-mediated AI/object-detection and vocabulary endpoints as their approved contracts require. Keep provider secrets server-side and use the confirmed Flutter App → LINGOLENS Backend → Cloud AI topology.

**Acceptance:** Contract tests cover validation, authorization, account/environment isolation, errors, idempotency and data retention. No provider credentials or unapproved contract are embedded in Flutter. Backend scope follows approved MVP requirements; no speculative services are added.

## Phase D — Frontend–Backend Integration (deferred)

**Goal:** Replace Phase A preview fixtures with approved production state through feature interfaces and Riverpod DI.

**Order:** Resume deferred Stage 2.4 Authentication Integration first; then integrate environment setup and switching, account/environment-scoped Home data, camera recognition and vocabulary generation, and approved flashcard/session behavior. Add route guards only from real authentication state. Keep UI messages localized and map approved contract outcomes in Presentation.

**Acceptance:** Remove preview fixture sources from production paths; preserve screen behavior and approved navigation; report loading/error/retry states from actual operations. Never report success, account creation, saved data, AI results or session state before the corresponding contract confirms it.

## Phase E — Testing & Release (deferred)

**Goal:** Verify the integrated MVP across Android and iOS and prepare an owner-reviewed release.

**Scope:** Full unit/widget/integration/contract coverage, route and regression checks, accessibility/responsive review, privacy/security review, Vietnamese localization, EN → ZH → JA → KO environment isolation, Android/iOS builds and device checks, camera/lifecycle checks on real devices, and final Figma comparisons.

**Acceptance:** All approved MVP paths pass `flutter analyze`, relevant `flutter test`, integration and platform checks; no required screen or feature is considered complete while integration or platform verification remains pending. Web and desktop remain out of MVP.

## Dependency overview

```text
Completed UI history: Stage 1 → 2.1 Welcome → 2.2 Register → 2.3 Login
                                      │
                                      ▼
Phase A — remaining UI & interactive previews
   → Phase B — requirements and system contracts
     → Phase C — Backend development
       → Phase D — production integration (Stage 2.4 Auth first)
         → Phase E — cross-platform testing and release
```

The confirmed rollout remains EN → Simplified Chinese (ZH) → JA → KO, using shared feature modules and per-environment state. Guest Mode remains excluded. UI-first changes the order of work, not these product requirements.

## Next UI recommendation

Begin Phase A with **Choose Language and Daily Goal (Figma 05)**. It is the next supplied onboarding screen in the design sequence and can be implemented with clearly identified preview defaults without deciding Authentication or Backend contracts. A task implementing it still needs the relevant Figma reference attached/accessible and its screen-specific scope confirmed.
