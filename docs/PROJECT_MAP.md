# LINGOLENS — Project map

Verified on 2026-12-11 from the current workspace. This map documents the Stage 1 foundation, Stage 2.1–2.3 screens, Stage 3.1 Choose Language, Stage 4.1 Home EN/ZH, and Stage 4.2 Switch Learning Environment UI, alongside proposed later product features.

## Current delivery strategy

UI-First is approved; Phase A is current and Stage 2.4 Authentication Integration is deferred until Phase D. Welcome, Register, Login, Choose Language, Home EN/ZH and Switch Learning Environment are UI Implemented and Android UI Verified; production authentication, learning-environment setup and Home data integration remain Integration Pending. Stage 3.1 selections, Stage 4.1 Home metrics, and Stage 4.2 environment switching are temporary preview state, not saved defaults, persisted progress, or a created/switched production environment. Phase and status details live in `docs/DEVELOPMENT_ROADMAP.md`.

## Verified repository topology

| Area | Existing path | Verified contents / status |
|---|---|---|
| Flutter entry point | `lib/main.dart`, `lib/app/app.dart` | `ProviderScope` composition root and `LingoLensApp`; Material UI theme, generated Vietnamese localization and Router configuration are connected |
| Router / app DI | `lib/app/router/app_router.dart` | `appRouterProvider` owns and disposes a `GoRouter`; `/` Welcome, `/register` Register, `/login` Login. With debug plus `LINGOLENS_ENABLE_UI_PREVIEW=true`, Choose Language, Home EN/ZH, and Switch Environment EN/ZH preview routes are registered. Choose Language sends the selected EN/ZH and goal to Home; Home opens the switcher and each environment keeps its separate preview goal while switching. Normal startup remains Welcome; no production auth guard exists |
| Onboarding | `lib/features/onboarding/presentation/pages/welcome_page.dart` | Welcome composition and static four-language chips; app router handles the Register and Login pushes |
| Auth presentation | `lib/features/auth/presentation/pages/` | Register and Login forms own local state; `validators/auth_validators.dart` shares basic email validation. No Data/Domain layer, auth provider, backend, credentials storage or session persistence |
| Welcome illustration | `assets/images/welcome_illustration_temporary.png` | Temporary generated replacement for the unavailable Figma illustration; replace when the approved original asset is available |
| Design system | `lib/core/design_system/tokens/`, `lib/core/design_system/theme/` | Approved color, spacing, radius and typography tokens mapped to a light Material 3 theme; Flutter themes cover buttons, fields, cards and progress indicators. No custom shared widget wrappers |
| Localization | `lib/l10n/app_vi.arb`, `l10n.yaml` | Flutter `gen-l10n` source catalog, Vietnamese only; generated API is `lib/l10n/app_localizations.dart` |
| Home presentation | `lib/features/home/presentation/pages/home_page.dart`, `lib/features/home/presentation/widgets/home_widgets.dart`, `lib/features/home/presentation/preview/home_preview_fixtures.dart` | One shared EN/ZH Home composition uses feature-local header, metrics, hero, goal, review, community and navigation widgets with isolated display fixtures. No fake authenticated user, persistence, business metrics, backend, or JA/KO Home styling |
| Tests | `test/app_test.dart`, `test/features/learning_environment/presentation/choose_language_page_test.dart`, `test/features/home/presentation/home_page_test.dart`, `test/features/learning_environment/presentation/switch_environment_page_test.dart` | The full suite passes 37 tests. Choose Language has five opt-in preview tests, Home ten, and Switch Environment eight; each preview suite includes default-startup opt-out coverage. Switch tests cover active data, EN/ZH switching, close/system-back cancellation, goal isolation, JA/KO pending feedback and 320x640 at 200% text |
| Dependencies | `pubspec.yaml`, `pubspec.lock` | `flutter_riverpod 3.5.0`, `go_router 18.2.0`, `material_ui 1.13.0`, Flutter `flutter_localizations`, `intl 0.20.3`; unused `cupertino_icons 1.0.9` remains pending removal (non-blocking) |
| Platform shells | `android/`, `ios/` | Stage 2.3 auth, Stage 3.1 Choose Language and Stage 4.1 Home EN/ZH and Stage 4.2 Switch Environment debug UI run on Android emulator (Android 17/API 37); iOS pending macOS/Xcode |
| Product/design docs | `docs/ARCHITECTURE.md`, `design-system/lingolens/MASTER.md` | Required architecture; MASTER v0.4.0 approved as MVP baseline, with raster-derived values still approximate |
| Design overrides | `design-system/lingolens/pages/` | Directory does not exist; no page override files found |
| Skills | `.agents/skills/` | Local skill folders include `codebase-design`, `design-system`, `grill-me`, `grill-with-docs`, `to-spec`, `ui-ux-pro-max`, among others |

Git is available in this workspace. The Stage 1 foundation source is present in the `e641814` baseline commit; `main` was the active branch at the 2026-12-10 quality-gate remediation check. These are repository history/context, not claims about a future working-tree state.

## Feature map

The following map records implemented onboarding and planned responsibilities derived from the supplied designs and `docs/ARCHITECTURE.md`. Planned rows do not assert existing Dart paths, APIs, route names or backend contracts.

| Feature | Proposed responsibility | Design coverage | Dependencies / public interactions |
|---|---|---|---|
| `onboarding` | Welcome and product entry | 01 | Welcome is implemented at `/`; its account-entry actions open `/register` or `/login`. MVP has no Guest Mode |
| `auth` | Register and Login presentation screens are implemented; authentication integration remains open | 02 register; 03 login | `/register` and `/login` provide local form behavior only. Authentication provider/session contract remains TBD; no account/session is created by these screens |
| `learning_environment` | Initial language/goal setup, add and switch language | 05, 07 | Choose Language UI is implemented at `lib/features/learning_environment/presentation/pages/choose_language_page.dart` with local EN/10 preview state, four language choices, three daily goals and preview-only CTA feedback. The shared `switch_environment_page.dart` presents active EN/ZH and the other existing fixture, keeps JA/KO unstarted, and confirms/cancels through debug-only GoRouter routes. Both screens use opt-in debug preview only; there is no persistence or production environment creation, and setup remains behind the confirmed auth gate |
| `home` | One language-aware dashboard composition and bottom navigation shell | 06 EN, 08 ZH supplied; four-language MVP confirmed | UI is implemented as one shared EN/ZH screen with Presentation-only fixtures and debug preview routes. Camera, Learning, Community, Profile, review, league, notifications and other bottom-tab destinations remain pending. Figma 07 environment-switch preview UI is implemented; production switching remains pending. Production account/environment summaries are Integration Pending; JA/KO designs remain open |
| `camera` | In-app preview, still capture, post-capture multi-object Cloud detection, single-object selection and retake; shared across languages | 10 | Confirmed flow passes selected object and active environment to Vocabulary through app/public interfaces. App → LINGOLENS Backend → Cloud AI Provider. Gallery, on-device, hybrid and real-time detection deferred; provider/API contract open |
| `vocabulary` | Request language-aware vocabulary generation, review/edit generated entry, save and add to collection across four languages | 11 EN supplied; four-language MVP confirmed | Generation is Backend-mediated; receives selected object and environment language. Schema/pronunciation contract open; may start flashcard flow |
| `flashcard` | Shared session navigation, flip and self-assessment across four languages | 16 EN supplied; four-language MVP confirmed | Receives environment-scoped session source; language content and persistence/scheduling rules TBD |
| `collections` (candidate) | Vocabulary collections/sets referenced by “Thêm vào bộ” | No screen supplied | Scope and ownership need confirmation; may be part of vocabulary if small |
| `community` (future) | League and study-group destinations/cards | Home previews only | Not enough design or business detail to establish feature contract |
| `profile` (future) | Personal account/settings destinations | Bottom-nav label only | No screen or requirements supplied |
| `core` (proposed) | Truly feature-independent errors, storage/network adapters and shared design system | Shared | Must not depend on `app` or feature modules |
| `app` (proposed) | Bootstrap, router, global provider scope and cross-feature flow coordination | Cross-feature | Coordinates public feature interfaces; must not own feature business rules |

## Recommended ownership and navigation seams

- Keep each capability in `lib/features/<feature>/` with `data/`, `domain/`, `presentation/` only when those layers have real responsibilities, and a small `di/` composition file when dependencies need wiring. Do not create empty layer folders.
- Use `lib/app/` for route definitions, root `ProviderScope`, app-wide overrides and orchestration. Candidate routes should be named only after the flows are agreed.
- Use `lib/core/design_system/` for shared tokens/theme and feature-agnostic primitives. Keep screen compositions in feature presentation.
- Localization resources are implemented under `lib/l10n/` for Vietnamese static UI copy; generated localization is consumed by app/presentation, while dynamic vocabulary and API data stay outside ARB.
- Confirmed platform plan: one Flutter codebase for Android and iOS phones; Android-first development on Windows/VS Code; iOS configuration and verification on macOS/Xcode when available. Track `Implemented`, `Android Verified`, `iOS Pending Verification` and `iOS Verified` separately. Stages 2.1 Welcome, 2.2 Register and 2.3 Login are Android Verified; iOS remains pending macOS/Xcode.
- Model language/environment identity as an explicit input to environment-scoped reads and writes. Keep feature modules from reaching into another feature's data layer; expose only the smallest needed domain-facing interface or app-level flow.
- Confirmed entry path: unauthenticated → Welcome/Authentication; authenticated with no environment → environment setup; authenticated with environment → Home. Suggested learning path after Home: camera capture/selection → vocabulary result/save → flashcard session → home/review. The latter remains design-derived, not a complete confirmed route graph.
- Vocabulary, XP, streak, daily goal and flashcard progress are confirmed as account-and-environment scoped; switching environments preserves each environment's data. This is a product contract, not an implemented source topology.
- Confirmed MVP learning-language coverage is EN → Simplified Chinese (ZH) → JA → KO, delivered and verified in that sequence through shared feature modules; no per-language source trees. Each language supports camera, vocabulary generation, pronunciation, saving and flashcards. This rollout is a product plan, not implemented topology.
- Confirmed camera flow: Home → Camera Preview → Capture Image → AI Object Detection → Detection Result → select one object → Generate Vocabulary → Vocabulary Result; retake is available at Detection Result. AI runs only on a captured still, supports multiple detections, and must display consistent actual counts/lists/boxes. Clear stale results and prevent duplicate requests after retake or environment changes.
- Camera owns capture/detection selection; Vocabulary owns vocabulary generation. App flow coordinates their public interfaces; no cross-feature Data Layer access. Gallery, real-time detection, processing provider/contract and image retention are deferred/open as documented in PRODUCT_SPEC.
- Confirmed AI path is Flutter app → LINGOLENS Backend → Cloud AI Provider over HTTPS. Secret provider keys stay on the Backend; provider/model, Backend framework/deployment and app API contract remain open. Object Detection and Vocabulary Generation are distinct business responsibilities but may share technical services.
- Cloud processing requires Internet; errors are retryable, image/log security and data minimization apply. On-device, hybrid and offline AI are deferred. No image retention duration is recorded as confirmed.
- EN/ZH have supplied screen references. JA/KO visual styling is open. Confirmed MVP UI locale is Vietnamese only; additional UI locales and a locale selector are deferred. The four learning languages do not imply four UI locales.
- Web and desktop are out of MVP. Minimum Android/iOS versions, tablet/landscape support and platform package choices remain open.

## Verification and maintenance

Stage 1 foundation remains in place. Stages 2.1 Welcome, 2.2 Register, 2.3 Login, 3.1 Choose Language, 4.1 Home EN/ZH and 4.2 Switch Learning Environment are UI Implemented and Android UI Verified on Android emulators; iOS remains pending macOS/Xcode. Authentication state and production learning-flow navigation remain unimplemented; Stage 2.4 is deferred until Phase D. The temporary generated Welcome illustration is a replaceable stand-in because the approved original asset was unavailable.

The current `test/app_test.dart` suite has 30 passing checks, including Welcome/Register/Login navigation and back behavior, field and validation behavior, consent, password visibility, remember-me local state, keyboard focus order, pending integration feedback, compact layouts at 200% text scale, Vietnamese locale, router override, and theme tokens. See `docs/DEVELOPMENT_ROADMAP.md` for stage details. iOS remains pending macOS/Xcode verification. The feature map below describes proposed responsibilities and contracts where no implementation exists; it does not establish API names.
