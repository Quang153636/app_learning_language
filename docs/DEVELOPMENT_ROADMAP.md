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

## Stage 3.1 — Choose Language and Daily Goal UI

**Status:** UI Implemented; Android UI Verified. Production learning-environment setup remains Integration Pending. Stage 2.4 authentication is still deferred until Phase D.

**Reference and behavior:** Implemented from the supplied Figma 05 screenshot. The screen presents EN, ZH, JA and KO as single-select language cards and daily goals of 5, 10 or 20 words. EN and 10 are initial preview selections because the reference shows them selected; they are not confirmed product defaults. Selection stays in local Presentation state. Continue displays a localized preview-only summary and does not save data, create an environment, authenticate the user or navigate to an unimplemented screen.

**Debug preview:** `/__preview/choose-language` is registered only when `kDebugMode` is true and `LINGOLENS_ENABLE_UI_PREVIEW=true` is supplied at compile time. The opt-in starts at this screen; normal startup remains Welcome. Back exits to Welcome when opened directly. The route is excluded from profile/release builds, and no fake user, session, token, auth guard or Guest Mode is introduced. Open it on the connected Android emulator with:

```powershell
flutter run -d emulator-5554 --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true
```

**Verification:** Five preview-enabled widget tests cover route access, language and goal selection, preview feedback, back navigation and 320×640 at 200% text scale; the default build has a separate route opt-out test. On the Android 17 emulator (1080×2400 screenshot), the debug preview rendered the supplied content and selected EN/10 state. The profile APK built with the preview define and launched at Welcome, confirming the opt-in did not change the non-debug entry screen. `flutter analyze` and `git diff --check` pass. No production environment or backend integration is included.

## Stage 4.1 — Home UI (EN and ZH)

**Status:** Shared Home UI Implemented; Android UI Verified on Android 17/API 37 emulator. iOS Pending Verification. Home data, authentication, learning-environment switching and destination screens remain Integration Pending. This stage does not mark the Home product feature fully implemented.

**Reference and shared structure:** Figma06 EN and Figma08 ZH share the greeting/language header, three learning statistics, camera hero, daily goal/progress, review card, league/community cards and five-item bottom bar with a centered camera action. EN uses a violet hero and teal flashcard CTA with due-word copy. ZH uses a teal hero and violet CTA and replaces the flashcard copy with 杯子 · bēizi and its HSK 1 note. Fixtures also keep XP, streak, rank, goals, progress, counts, community copy and member totals isolated by language. The Home display name and metrics are illustrative only. A profile-photo asset was not present in the approved references available to source, so the header currently uses an accessible person-icon placeholder.

**Architecture and interactions:** `lib/features/home/presentation/pages/home_page.dart` is one data-driven Home composition; `lib/features/home/presentation/widgets/home_widgets.dart` contains its feature-local header, metrics, camera hero, daily goal, review, community cards and bottom navigation; `lib/features/home/presentation/preview/home_preview_fixtures.dart` owns EN/ZH preview content. No Home Data/Domain layers or backend contracts were added. Route entries `/__preview/home/en` and `/__preview/home/zh` exist only under the existing `kDebugMode && LINGOLENS_ENABLE_UI_PREVIEW` guard. Choose Language continues directly to the selected EN/ZH page and carries the selected 5/10/20 goal as a preview query value. JA/KO show localized feedback that their Home variant is pending. Normal startup remains Welcome. Buttons whose destinations are not implemented show localized pending feedback and do not navigate or report success. No session, API, persistence, XP/streak calculation or environment is created.

**Run and access previews:** In PowerShell, run `flutter run -d emulator-5554 --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true`; the app opens Choose Language. Select English or Chinese and tap **Bắt đầu hành trình** to open the matching Home. Choose a daily goal first to see it reflected in the Home preview. The equivalent route paths are `/__preview/home/en` and `/__preview/home/zh`, behind the same debug/opt-in guard.

**TDD and verification:** The EN continue-to-Home widget test was written before the route and Home UI; its initial RED was the missing Home screen after continuing, and it passed after the shared Home/route implementation. Responsive EN and ZH tests produced valid overflow RED results at 320×640 and 200% text; compact header and adaptive navigation changes resolved them. The ZH data-isolation, goal transfer, JA/KO feedback, camera and review pending behaviors pass. A semantic-summary test checks the localized daily-goal progress label. The ZH matcher was corrected to assert the rendered combined `杯子 · bēizi` text; no pre-implementation RED is claimed for the ZH slice. At handoff, the default suite, five Choose Language preview tests, ten Home preview tests, analysis, and diff whitespace checks pass. Android debug runtime screenshots were captured at the emulator's 1080×2400 physical viewport; the shared Home renders both references and their language variants. Visual differences: avatar is a generic person icon because the approved user-photo asset is unavailable; emulator viewport differs from the Figma frame and the reference is raster-based, so exact spacing/typography is approximate. Android accessibility semantics are present and a widget check covers the goal summary, but TalkBack/VoiceOver were not tested. Profile runtime opt-out is verified separately below after the profile build; no release build was run.

**Evidence and pending work:** `build/screenshots/home_en.png` and `build/screenshots/home_zh.png` are local runtime captures (build output, not source assets). Android debug build and run succeeded. Preview restrictions have source verification (all route registration is inside the `kDebugMode && opt-in` branches), default-startup/route widget tests, and a profile runtime check: `flutter build apk --profile --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` built a 68 MB profile APK and it launched at Welcome. No release APK was built or run. iOS remains Pending Verification. Authentication, Home API/data, persistence, camera, vocabulary, flashcards, league/community and other bottom-tab destinations remain deferred. Figma07 Switch Learning Environment is implemented as preview UI in Stage 4.2 below.

## Stage 4.2 - Switch Learning Environment UI (Figma 07)

**Status:** Shared switch page and EN/ZH preview navigation implemented; Android debug UI verified on the Android 17/API 37 emulator. iOS Pending Verification. Production environment creation/switching, persistence, and environment-scoped data remain Integration Pending.

**Reference and behavior:** Figma 07 is a full page with close/title header, independent-data notice, active environment card, other existing environment card, unstarted JA/KO rows, and a bottom-pinned confirm CTA. The selected destination remains pending until confirm. Close/system back returns to the active Home. JA/KO add controls report localized pending feedback and do not create environments or route through setup. EN and ZH display their existing isolated Home fixtures, palettes and language-specific metrics.

**Architecture and preview state:** `lib/features/learning_environment/presentation/pages/switch_environment_page.dart` composes shared controls from `presentation/widgets/switch_environment_widgets.dart`; it receives active/other `HomePreviewData` and callbacks. Existing Home fixtures are reused. The app router registers `/__preview/switch-language/en` and `/__preview/switch-language/zh` under the existing `kDebugMode && LINGOLENS_ENABLE_UI_PREVIEW` guard. Query values carry separate EN and ZH daily-goal previews across switches; no values are persisted and no session, API, fake service, or production environment is created. Normal startup remains Welcome.

**TDD and verification:** The primary EN open/switch/cancel and separate-goal tests were written before implementation. The initial RED was the missing switch page after tapping the Home language chip; after implementation those tests passed. JA/KO pending feedback, system-back cancellation, and 320x640/200% text coverage pass. Those tests were added after the first implementation, so no pre-implementation RED is claimed for those cases. The full suite passes 37 tests; preview runs pass Choose Language 5, Home 10, and Switch Environment 8. `flutter analyze` reports no issues and `git diff --check` passes. Android debug build/run succeeded. The profile APK built with the preview define and launched to Welcome after startup, confirming routes are excluded outside debug. No release runtime was checked.

**Visual review:** Runtime captures are `build/screenshots/stage42_switch_en.png`, `stage42_switch_zh.png`, `stage42_home_en.png`, and `stage42_home_zh.png`. At 1080x2400 the full-page composition, mint notice, language palette, status data and pinned CTA correspond to Figma 07. The emulator logical viewport is wider/taller than the Figma frame and the reference is raster-based, so spacing and typography remain approximate. No TalkBack/VoiceOver claim.

**Pending integration:** Real environment list/status, persisted independent progress and daily goals, confirm-switch business operation, authentication/session integration, and loading/error/retry states require approved contracts. Figma 07 UI completion does not mark environment switching fully implemented.

## Stage 5.1 - AI Camera UI (Figma 10)

**Status:** Shared EN/ZH Camera detection-result preview implemented and run on the Android 17/API 37 emulator. iOS Pending Verification. Camera hardware, actual capture, object detection, AI and Vocabulary integration remain pending.

**Reference and state:** Figma 10 depicts a post-capture detection-result page: close/language/flash header, still image with labeled boxes, detected-object summary and choices, and pinned Retake/Create Vocabulary actions. The supplied design shows four candidates but only three boxes; PRODUCT_SPEC requires the runtime count, candidate list and boxes to agree, so this preview uses three matching fixtures (Cup, Laptop and Notebook) and no unsupported Pen box. No original photo asset was supplied. `assets/images/camera_preview_temporary.png` is a generated temporary desk photo used only as the preview surface; it is not the Figma image or detection output.

**Architecture and preview:** `lib/features/camera/presentation/pages/ai_camera_page.dart` is one feature-local page for EN/ZH; `presentation/preview/camera_preview_fixtures.dart` owns the display image path, object labels, confidence examples and normalized rectangles. Selection and flash state are local to the page. Home routes `/__preview/camera/en` and `/__preview/camera/zh` are registered inside the existing debug-plus-opt-in guard. Home passes the active language and both preview goals; Close returns to the same Home. Retake restores the initial selected fixture, and Create Vocabulary reports that Figma 11 is pending. No hardware, permission, API, AI, vocabulary record, persistence, authentication or fake session is introduced.

**TDD evidence:** Valid focused REDs were observed before their corresponding behavior implementations for EN Camera navigation (route absent), EN/ZH result rendering (language header absent), object selection (selectable semantic object absent), Retake (Cup remained unselected after tapping Retake), pending vocabulary feedback (message absent), flash state (enabled-state tooltip absent), responsive layout (RenderFlex overflow by 123 px at 320×640/200% text), and Close navigation (close control absent). Each corresponding focused test passed after the minimal behavior was added. Refactor was not required after those GREENs. The EN/ZH daily-goal return flow, opt-out route check, and route semantic label were covered with tests after their implementation; those are not claimed as RED-verified. See the Stage 5.1 task report for commands and failure details.

**Verification:** Default `flutter test` passes 34 tests; `flutter analyze` reports no issues. Preview tests pass Choose Language 5, Home 10, Switch Environment 8, Camera rendering/interactions 7 and Camera navigation 3. `dart format` and `git diff --check` pass. Android debug build/run succeeded. Runtime captures: `build/screenshots/stage51_camera_en.png` and `build/screenshots/stage51_camera_zh.png`; Home context captures are `build/screenshots/stage51_home_en.png` and `build/screenshots/stage51_home_zh.png`. The generated image allows the normalized boxes to align with visible cup, laptop and notebook. Composition, language badge, selected violet outline, summary card and pinned actions follow Figma 10. The source photo is a temporary substitute; exact Figma font/measurement data are unavailable, and the emulator screenshot includes OS bars and uses a different viewport. No pixel-perfect, TalkBack/VoiceOver, release or iOS verification is claimed. The route remains under the source guard and the default-startup widget test confirms the Camera page is unavailable without preview opt-in.

**Pending integration:** Camera permissions/lifecycle, static image capture, approved Cloud AI contract and real detection output, no-result/error/loading states, vocabulary generation/save, and actual hardware behavior are deferred. Figma 10 UI completion does not mark Camera or AI detection fully implemented. Figma 11 result UI is delivered in Stage 6.1 below.

## Stage 6.1 - Vocabulary Result UI (Figma 11)

**Status:** Shared EN/ZH Vocabulary Result preview UI implemented and Android runtime verified. iOS Pending Verification. Vocabulary generation, pronunciation audio, saving, collection membership and flashcard behavior remain Integration Pending; this stage does not create vocabulary records.

**Reference and display:** Figma 11 shows the EN Cup result: selected-object image, language badge, confidence and noun badges, word and IPA with pronunciation action, Vietnamese meaning, example and translation with audio action, save/add-to-collection actions, and bottom Flashcard/scan-another actions. The supplied reference is raster-based; spacing and typography are approximated from its 360×800 composition. The ZH result adapts the shared layout using Simplified Chinese and Pinyin fixtures because no separate ZH result design was supplied.

**Architecture and preview flow:** `lib/features/vocabulary/presentation/pages/vocabulary_result_page.dart` is a shared page backed by `presentation/preview/vocabulary_preview_fixtures.dart`. Fixtures map the selected Cup, Laptop or Notebook and active EN/ZH language to display-only data; unsupported input renders a localized invalid-preview state instead of falling back. The existing debug-plus-opt-in GoRouter registers `/__preview/vocabulary/:language/:objectId`; Camera pushes the selected object ID and language, and Back returns to the retained Camera selection and then Home. No new package, repository, domain model, AI, TTS, persistence or destination screen was introduced.

**Interactions:** Pronunciation, edit, save, add-to-collection, Flashcard and scan-another actions provide localized pending-integration feedback. They do not report playback, edit, save, collection or flashcard success. The selected object image is a crop of the existing temporary camera desk preview asset, not an original Figma asset.

**TDD and verification:** Camera-to-result navigation, selected-object fixture mapping, ZH language rendering, core EN result rendering and save-pending feedback have recorded valid RED and GREEN evidence in the Stage 6.1 implementation report. Later-added ZH detail, remaining action, back/route-restriction and responsive tests are classified Test-after. Default and preview suite counts, analysis, Android build/run and runtime screenshots are recorded in the task completion report; see `build/screenshots/stage61_vocabulary_en.png` and `build/screenshots/stage61_vocabulary_zh.png`. Visual review follows Figma 11's hierarchy; the reference provides no original object image, inspect values or separate ZH screen, and Android system bars differ from the Figma frame. No pixel-perfect, release/profile, TalkBack/VoiceOver or iOS claim is made.

**Pending integration:** Actual AI vocabulary generation and confidence, audio/TTS, editing, saving, collection persistence, flashcard route/scheduling, and vocabulary API/schema contracts are deferred. Stage 6.1 delivers the preview UI only; it does not mark the Vocabulary feature fully implemented.

## Responsive Design Audit — Stage 6.2

**Status:** Responsive audit and remediation completed for the 12 implemented phone screen variants. Android debug runtime checked on the connected Android 15 device. Flashcard UI and production integration remain deferred.

**Findings and remediation:** The compact Home ZH header overflowed at 320×640; its language chip now moves to a second row when the header's available width is below 300 logical pixels. At 200% text, Home review and community content and navigation labels were truncated; content now wraps and the bottom navigation moves its camera action to a second row so all four labels have enough width. The Switch Environment title, confirmation action, environment statistics and language/status labels were clipped at large text; the header can grow and these labels wrap. The 480×960 Choose Language and Switch Environment views left excessive empty regions above their pinned actions; both scroll contents now fill and distribute available height when they fit.

**Verification:** `test/responsive_design_audit_test.dart` checks all 12 screen variants at the seven requested portrait phone sizes plus 640×360 landscape at default text. Large-text checks cover 125%, 150% and 200% at representative portrait and landscape risk viewports. Focused tests cover Register/Login with a 300 px keyboard inset, Home content/navigation at 200%, Choose Language and Switch Environment whitespace at 480×960, Switch Environment title/actions/cards at 200%, and Camera detection-box geometry at 320 and 480 logical width. Default `flutter test` passes 35 tests; the directly run preview-specific suites pass 57 tests; `flutter analyze` and `git diff --check` pass.

**Android runtime and visual review:** Debug UI was run on Android 15 / SM A546E, initially 720×1280 physical pixels at density 320 and font scale 1.0 (360×640 logical). Temporary checks used 640×1280 physical (320×640 logical) and 960×1920 physical (480×960 logical), including font scale 2.0; device size, density and font scale were restored to their recorded initial values. Captures are in `build/screenshots/responsive_choose_language_android15.png`, `responsive_home_zh_android15.png`, `responsive_home_zh_320_android15.png`, `responsive_home_zh_320_200_android15.png`, `responsive_home_zh_480_android15.png`, `responsive_switch_zh_320_200_android15.png` and `responsive_switch_480_android15.png`. The captures were reviewed against the implemented layouts. No task-attached Figma image or original Inspect data was supplied, so this is source/runtime review and not a Figma comparison. Android release/profile, iOS, TalkBack/VoiceOver and real camera hardware were not tested.

**Policy and scope:** `AGENTS.md` now includes the shared Responsive Design Policy. No design token, Theme, PRODUCT_SPEC, MASTER, dependency or production integration changed. Phase A remains current; Stage 7.1 is recorded below.

## Stage 7.1 — Flashcard UI (Figma 16)

**Status:** UI Implemented for the shared EN/ZH preview page. Phase A Quality Gate remains pending; this screen does not complete Phase A or begin production integration.

**Reference mapping:** The supplied raster shows the Figma frame heading outside the app page; the page itself contains a close control, language badge, current/total count and violet progress bar, centered white card with face label/audio/word/pronunciation/POS/flip hint, previous/next controls and red/green assessment actions. No original Figma Inspect values, reverse-face reference, or EN/ZH separate variant was supplied. The implementation reuses existing app tokens and Vocabulary fixtures rather than introducing new palette values.

**Implementation and behavior:** `lib/features/flashcard/presentation/pages/flashcard_page.dart` is a presentation-only stateful screen. The debug-only, opt-in route `/__preview/flashcard/:language/:objectId` is reached from Vocabulary Result with the selected language and object; Back returns to that result. Home's existing “Ôn ngay” action opens its language's preview fixture and Back restores Home. The available preview set has three cards per language (Cup, Laptop, Notebook), so count/progress reflect that set rather than Figma's illustrative 4/10. The front uses the fixture word, pronunciation and part of speech; the reverse shows Vietnamese meaning and the existing example/translation fields. Flip, navigation and ratings are transient screen state. Rating never advances or persists. Previous/next stop at the first/last card. Unsupported language/object input shows an invalid-preview message and does not substitute another card. Audio gives pending-integration feedback; no playback, TTS, persistence, completion state or spaced-repetition algorithm is implemented.

**Responsive and accessibility checks:** Tests cover 320×640, 360×800, 412×915 and 480×960 logical sizes; 125%, 150% and 200% text scales at compact, standard and large widths; long ZH Laptop reverse content at 200%; scrollable card content; progress text; button states; and selected rating semantics. At 200% text, the card's face-label/audio row stacks vertically to prevent a measured 28 px horizontal overflow. Compact layouts stack navigation and rating controls; all essential actions remain available.

**Verification:** The final verification record and TDD evidence are included in the Stage 7.1 completion report. The debug preview was run on the Pixel 7 AVD (Android 17/API 37), at its recorded 1080×2400 physical size, density 420, font scale 1.0. A temporary 320×640 logical / 200% text check was performed and the original emulator configuration was restored. Runtime captures are `build/screenshots/flashcard_front_pixel7_android17.png`, `flashcard_back_pixel7_android17.png`, `flashcard_home_pixel7_android17.png` and `flashcard_200_pixel7_android17.png`. The EN Cup front/back captures were reviewed against Figma16 at a comparable 360×800 logical viewport. At 200%, action controls remain on screen and long card content is scrollable within the card; widget coverage includes 320×640 through 480×960 and 125–200% text. No release/profile, iOS, TalkBack/VoiceOver, or audio hardware check is claimed.

## Phase A — UI & Interactive Prototype (current)

**Goal:** Implement and verify the remaining approved Figma-backed screens before production service integration.

**Screen sequence:**

1. **Choose Language and Daily Goal — Figma 05:** UI is implemented; production setup remains pending. EN/10 values used for preview are not confirmed product defaults.
2. **Home — Figma 06 EN and 08 ZH:** shared composition and EN/ZH preview UI are implemented in Stage 4.1; production states remain pending integration. Do not invent JA/KO-specific styling; reuse shared rules until approved references exist.
3. **Switch Learning Environment — Figma 07:** preview UI is implemented in Stage 4.2; production environment operations remain deferred.
4. **AI Camera and Detection Result — Figma 10:** shared EN/ZH preview UI is implemented in Stage 5.1; hardware, production detection and vocabulary creation remain deferred.
5. **Vocabulary Result — Figma 11:** shared EN/ZH preview UI is implemented in Stage 6.1; generation, audio and persistence remain deferred.
6. **Flashcard — Figma 16:** shared EN/ZH preview UI is implemented in Stage 7.1; session content beyond approved fixtures, completion, persistence and scheduling remain open or deferred.
7. **Other MVP UI:** add a destination only when an approved reference and scope exist. A bottom-navigation label or card does not by itself approve a new screen or business feature.

Welcome (01), Register (02) and Login (03) are already UI Implemented and UI Verified on Android; their production Authentication Integration remains pending. Screen 04 and other missing references are not inferred as new screens.

**Preview and data:** Use isolated Presentation preview fixtures for mock content and loading/error/empty/populated states. The GoRouter preview routes are debug-only and require explicit compile-time opt-in; Choose Language, Home EN/ZH, Switch Environment EN/ZH, Camera EN/ZH and Vocabulary Result EN/ZH are registered for their approved screen tasks; see `docs/ARCHITECTURE.md`. Add future preview destinations only within their screen tasks. Production routes must not gain an auth bypass or Guest Mode.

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

## Next Phase A checkpoint

Community extension approved 2026-12-12:

- Stage 8.1: Figma19 Community Feed EN/ZH UI implemented in one presentation feature. Home opens opt-in debug routes `/__preview/community/en` and `/__preview/community/zh`; back retains Home goals. Feed language selection and newest/popular/image filters are temporary page state. Likes and bookmarks now share one preview Riverpod state with Stage 8.3 Detail, keyed by language/post ID. Post fixtures and the reused temporary desk image are illustrative. Groups, leagues and sharing report pending feedback.
- Stage 8.2: Figma20 Create Post EN/ZH UI implemented in the Community presentation feature. Feed pushes `/__preview/community/create/:language` under the debug-plus-opt-in guard; close returns to the same feed state. Topic, editable draft and a zero-to-four illustrative attachment count are page-local. Both submit buttons and the camera control report pending integration; the add-image control only repeats the existing preview asset as thumbnails. No picker, capture, upload or post publication is implemented.
- Stage 8.3: Figma21 Post Detail & Comments EN/ZH UI implemented in the Community presentation feature. Feed title and comment count push `/__preview/community/post/:language/:postId` only with debug plus preview opt-in. Detail reads the same post fixture and shared reaction state as Feed; comments are preview fixtures, with page-local like/reply selection and editable comment draft. Send/report only report pending integration. Invalid language/post ID displays an explicit preview error. No comment/post mutation, API or persistence is implemented.
- Stage 8.4: Figma22 Study Friends & Groups EN/ZH tab UI implemented inside the existing Community Page. It reuses the header, language selector, tabs and bottom navigation; separate EN/ZH presentation fixtures populate my groups, friends, friend suggestions and suggested groups. Search filters local fixture cards. QR opens the Stage 8.6 preview; Message opens Stage 8.7 Chat preview; add friend and join report pending integration. Create Group opens the Stage 8.5 preview. Posts filter and shared reactions stay in memory when switching tabs. No scanner, social mutation, API or persistence is implemented.
- Stage 8.5: Figma22b Create Study Group EN/ZH UI implemented in the Community Feature. The debug-only route `/__preview/community/group/create/:language` is pushed from the Groups tab so Back preserves its language, tab, search and feed state. The form fields and topic selection are local preview state; names, goals and invite codes come from isolated EN/ZH fixtures. The QR icon is illustrative and cannot be scanned. Create/share only reports pending integration; no group or invitation is created. Form and keyboard layouts were checked at 320/390/480 logical widths and 100%/200% text scale. Phase A Quality Gate remains Pending.
- Stage 8.6: Figma22c Join Study Group EN/ZH UI implemented in one Community presentation page. The Groups tab pushes debug-only `/__preview/community/group/join/:language`; Close restores the same tab and preview state. The QR surface is illustrative, gallery action reports pending, and manual invitation codes search only the active language's preview fixture. Matching, empty and unknown-code states are distinct. Join CTA reports pending and does not add a group. Camera, scanner, picker, API and persistence remain Integration Pending.
- Stage 8.7: Figma22d shared EN/ZH Study Friend Chat UI implemented. The Groups tab pushes debug-only `/__preview/community/chat/:language/:friendId`; Back preserves its tab, language and preview state. Friend-specific conversation fixtures display illustrative bubbles and timestamps, while the shared vocabulary card reuses existing vocabulary preview data. Draft text is local; Send and Attach only report pending integration and never add a message. Invalid friend/language input shows an explicit preview state. Online status is illustrative only; no presence, messaging API, WebSocket, notification or persistence is implemented.
- Stage 9.1: Figma14 shared EN/ZH Vocabulary Library UI implemented in the Vocabulary presentation feature. Home and Community Learning tabs open debug-only `/__preview/library/:language`. Search and All/Review/Learned filters operate on language-isolated preview vocabulary; counts, statuses and collections are illustrative fixtures, not saved records or spaced-repetition rules. Flashcard opens the existing session for the active language. Quiz, collections, pronunciation, theme and notifications report pending integration. Preview goals are preserved when navigating back to Home. No API, TTS, persistence or quiz logic is implemented.
- Stage 10.1: Figma26 shared EN/ZH Profile UI implemented in `features/profile/presentation`. Home, Community and Library Profile tabs open debug-only `/__preview/profile/:language`; global account display data lives in a separate preview fixture, while EN/ZH learning cards reuse environment fixtures and preserve their daily goals. Switching uses the existing Switch Environment preview. Edit, add language, theme, posts, groups/friends, security and logout only report pending; no account mutation or session change is implemented. Phase A Quality Gate remains Pending.
- Stage 10.2: Figma27 Theme Settings UI implemented as a debug-only Profile preview. Light, Dark and System choices stay local until Apply; Back discards the draft. An application-level Riverpod provider holds the applied `ThemeMode` in memory, and `MaterialApp.router` uses the approved Light theme plus Material 3 Dark generated from the approved brand color. Theme contrast fixes cover fixed foreground/background colors in existing presentation screens; Android visual checks cover Theme Settings, Profile, Home, Community Feed and Vocabulary Library as representatives. Theme persistence, production account settings and remaining screen-by-screen Dark verification remain Pending; Phase A Quality Gate remains Pending.
- Stage 11.1: Figma06b Notifications UI implemented as one EN/ZH presentation page behind the debug-plus-opt-in `/__preview/notifications/:language` route. Home, Community, Library and Profile bells open it while preserving the source route, language, theme and preview goals. Language-isolated fixtures supply review/community items; the page filters All/Unread/Review/Community and marks cards or all items read in temporary Riverpod state shared with the bell badges. Friend request buttons report pending integration only. Android debug UI was inspected at 360×800 logical pixels for EN Light/Dark and ZH Dark; widget coverage includes 320×640 at 200% text. No notification delivery, friend mutation, API or persistence exists. Phase A Quality Gate remains Pending.
- Stage 10.1 verification: `flutter analyze` reported no issues; default `flutter test` passed 36 and the targeted Home/Community/Library/Learning Environment/Profile preview run passed 161. The Profile suite passed 10, including 320/390/480 logical widths at 100%/200% text scale. Android debug screenshots: `build/screenshots/stage101_profile_en_final.png` and `build/screenshots/stage101_profile_zh_final.png`. The unavailable portrait asset is represented by a generic avatar icon. iOS, screen readers and profile/release runtime remain unverified.
- Stage 9.1 verification: `flutter analyze` found no issues; default `flutter test` passed 36, preview `flutter test test/features --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` passed 176, and the focused Library suite passed 14. Responsive Library checks covered 320/390/480 logical widths, 100%/200% text and a keyboard inset. Android debug captures: `build/screenshots/stage91_library_en_final.png` and `build/screenshots/stage91_library_zh_final.png`. The existing temporary desk image is reused; original per-word thumbnails and Figma Inspect metrics are unavailable. iOS, screen readers and profile/release runtime remain unverified.
- Phase A Quality Gate: **Pending**, postponed for this Community extension. Production integration remains deferred.

Stage 8.1 verification: 19 preview widget checks passed, including EN/ZH at widths 320, 390 and 480 and text scale 100%/200%; default regression suite 36 passed. Navigation, image filter, reaction, language selector and Camera action checks have observed pre-implementation RED evidence; responsive checks are Test-after. Android 17/API 37 runtime captures are `build/screenshots/stage81_feed_en_final.png` and `build/screenshots/stage81_feed_zh_final.png`; iOS, screen readers and profile/release runtime remain unverified for this stage.

Stage 8.2 verification: focused RED/GREEN evidence covers Feed → Create/Close, topic and editable fields, attachment count/remove/add and thumbnails, two submit actions, camera-control pending feedback, and a 320×640/200% layout correction. Community preview widget checks cover widths 320, 390 and 480 at 100%/200% with a keyboard inset; 36 default regression tests and `flutter analyze` passed. Android debug captures are `build/screenshots/stage82_create_en.png` and `build/screenshots/stage82_create_zh.png`; the approved Figma20 photo asset is unavailable, so the existing temporary desk photo remains a visual substitute. iOS, screen readers and profile/release runtime are unverified.

Stage 8.3 verification: focused RED/GREEN tests cover Feed title/comment navigation, shared like/bookmark, post/comment rendering, local comment like/reply, pending send/report, and a narrow/large-text comment-row overflow. Invalid route and ZH isolation checks passed as Test-after. Community preview suite: 45 passed; default regression suite: 36 passed. Android debug screenshots: `build/screenshots/stage83_detail_en_top.png` and `build/screenshots/stage83_detail_zh.png`. The temporary desk photo and initial-letter avatars substitute for unavailable Figma assets. Phase A Quality Gate, production integration, iOS, screen readers and profile/release runtime remain pending.

Stage 8.4 verification: focused RED/GREEN tests cover tab switching, EN group cards, local search, empty search feedback and pending actions. EN/ZH isolation and Posts state preservation passed without observed RED; responsive widget checks cover 320/390/480 logical widths, 100%/200% text and a keyboard inset. Community preview suite: 58 passed; default regression suite: 36 passed; `flutter analyze` reported no issues. Android debug screenshots: `build/screenshots/stage84_groups_en_final.png` and `build/screenshots/stage84_groups_zh_final.png`. Initial-letter avatars replace unavailable Figma portraits/icons; the longer shared header and accessibility-sized cards make lower suggestions scrollable. iOS, screen readers and profile/release runtime remain unverified.

Stage 8.5 verification: focused RED/GREEN tests cover Groups → Create/Back, editable form, single topic selection, invitation fixture, pending CTA and ZH-specific HSK topic. The ZH context and 320/390/480 logical width tests at 100%/200% text scale with keyboard inset passed; these cases had no observed RED before the ZH topic correction. Community preview suite: 70 passed; default regression suite: 36 passed; `flutter analyze` reported no issues. Android debug screenshots: `build/screenshots/stage85_create_en_final.png` and `build/screenshots/stage85_create_zh_final.png`. The QR glyph is a non-scannable preview illustration; source Figma QR and exact font metrics were unavailable. iOS, screen readers and profile/release runtime remain unverified.

Stage 8.6 verification: focused RED/GREEN tests cover Groups → Join/Close, manual code search, empty/unknown input, pending join/gallery, QR illustration, a 320×640/200% overflow, and clearing stale results on edit. ZH isolation and the other responsive cases passed without observed RED. Community preview suite: 83 passed; default regression suite: 36 passed; `flutter analyze` reported no issues. Android debug screenshots: `build/screenshots/stage86_join_en.png` and `build/screenshots/stage86_join_zh.png`. The QR symbol cannot scan; the gallery and join actions do not import or mutate data. iOS, screen readers and profile/release runtime remain unverified.

Stage 8.7 verification: focused RED/GREEN tests cover Groups → Chat/Back, friend/language conversation isolation, invalid preview input, and draft with pending Send/Attach. Search preservation and responsive cases are Test-after; the latter cover 320/390/480 logical widths at 100%/200% text scale with a keyboard inset. The Chat suite passed 11 tests; the Community preview suite passed 94 and default regression passed 36. Android debug screenshots are `build/screenshots/stage87_chat_en_final.png` and `build/screenshots/stage87_chat_zh.png`. Initial-letter avatars substitute for the unavailable portrait asset. iOS, screen readers and profile/release runtime remain unverified.

Preview launch: `flutter run -d emulator-5554 --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true`, choose EN/ZH, continue to Home, tap Community, then tap a post title or its comment count for Detail (or Đăng bài for Create Post). No API/authentication/persistence is included.

Run the Phase A Quality Gate after the remaining approved UI tasks and review their evidence. Stage 7.1 supplies the Flashcard UI; it does not mark Phase A complete or authorize integration work.
