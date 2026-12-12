# LINGOLENS — Architecture

**Required architecture:** Feature-First + Clean Architecture (Data – Domain – Presentation) + Riverpod for state management and dependency injection. The architecture is confirmed by the project owner; exact filenames below are proposed and must be reconciled with the actual repository. Create folders only when needed.

```text
lib/
  main.dart
  app/
    app.dart
    router/
    di/                       # app-wide composition and overrides
    flows/                    # cross-feature orchestration
  core/
    design_system/
      tokens/                 # colors, typography, spacing, radius, elevation
      theme/                  # ThemeData, semantic colors, learning palette
      components/             # reusable, feature-agnostic visual widgets
    network/
    storage/
    errors/
  l10n/
  features/
    auth/
      data/
        datasources/
        models/
        mappers/
        repositories/
      domain/
        entities/
        repositories/
        usecases/
      presentation/
        pages/
        widgets/
        controllers/
        states/
      di/
        auth_providers.dart
    onboarding/               # welcome and onboarding presentation
    learning_environment/     # select/switch language, daily goal
    home/                     # dashboard, composed from feature contracts
    camera/                   # capture, object detection and selection
    vocabulary/               # generated vocabulary, saved words and sets
    flashcard/                # study session and assessment
    community/                # future scope; designs not supplied
    profile/                  # future scope; designs not supplied
test/
  core/design_system/
  features/                   # mirror relevant lib feature paths
integration_test/
```

Each feature uses the same layer convention where applicable. Presentation-only features need not contain empty data/domain layers. Do not create speculative repositories or use cases just to satisfy the folder tree.

## 1 Layer boundaries (MUST)

- Domain: pure Dart entities, repository contracts and use cases for meaningful business rules. No Flutter, Riverpod, HTTP clients, JSON DTOs, or imports of data/presentation/DI.
- Data: API/local data sources, DTO models, mappers and implementations of domain repositories. Convert DTOs to domain entities at the boundary; no widget or controller imports.
- Presentation: pages, feature-local widgets, UI state and Riverpod controllers. Consume domain contracts/use cases; never construct repository implementations or call raw data sources in widgets.
- Feature DI: Riverpod providers compose data sources, repository implementations, use cases and controllers. DI is a composition boundary, not a fourth Clean Architecture business layer. Keep provider declarations separate from pure domain classes. Presentation may watch the feature's provider declarations; separate controller classes from their wiring to avoid import cycles.
- App: router, shared provider scope/overrides and cross-feature flow coordination. A flow orchestrates navigation and public feature operations; DI wires dependencies. Neither owns feature business rules.
- Core: feature-independent infrastructure and design system; must not import app or feature modules. Shared visual components accept values and callbacks, never feature controllers or repositories.
- Cross-feature dependencies: use explicit public contracts; avoid direct access to another feature's data layer or private controllers. App flows can coordinate camera selection → vocabulary generation → flashcard entry. Keep language-scoped data isolated by learning environment.
- Confirmed Camera-to-Vocabulary flow: Camera owns preview, still capture, post-capture detection result and selection of one object from possibly multiple detections. Vocabulary owns generation and vocabulary rules. App flow passes the selected object and active environment through public interfaces; Widgets do not call AI APIs, and features do not reach into another feature's Data Layer. Gallery import and real-time detection are deferred, with no MVP abstraction for either.
- Camera state must reject duplicate capture/detection while busy, clear prior results after retake or active-environment change, and dispose camera resources across camera/application lifecycle transitions. Keep camera and AI implementation out of Domain except for platform-neutral contracts and business rules.
- Confirmed AI topology: Flutter Mobile App → LINGOLENS Backend → Cloud AI Provider. Flutter calls only the Backend over HTTPS; provider API keys/secrets remain server-side. The Backend authenticates/validates requests, orchestrates AI and normalizes provider responses. Backend framework/deployment, AI provider/model and the app-facing API contract remain open.
- Keep Object Detection and Vocabulary Generation as distinct domain responsibilities even if the Backend later implements them through the same provider, model or endpoint. Use only the interfaces and Data adapters needed for the approved contract; do not add multi-provider abstractions without a real variation requirement. Domain must not depend on provider SDKs or response types.
- Cloud AI requires Internet. Represent offline, processing, timeout/provider-error and retry states truthfully; prevent duplicate requests. Validate captured images, avoid logging original photos or credentials, and remove unnecessary metadata where appropriate. Data minimization is confirmed direction; retention duration, deletion mechanism and provider retention terms remain open. Clearly disclose the Cloud processing purpose and do not use images beyond the disclosed/accepted purpose.
- On-device AI, hybrid AI and offline detection are deferred from MVP.
- Confirmed entry policy: resolve authentication before learning-environment setup. Unauthenticated users enter Welcome/Authentication; authenticated users without an environment enter setup; authenticated users with an environment enter Home. Keep this decision at the app/router composition level; do not add Guest Mode abstractions for MVP.
- Confirmed data ownership: vocabulary, XP, streak, daily goals and flashcard progress are scoped to both account and learning environment. Environment switching preserves each environment's data. Language-scoped feature operations must carry enough identity to prevent cross-account or cross-environment data mixing; auth provider, token/session storage and API contract remain open.
- Confirmed four-language MVP: EN, Simplified Chinese (ZH), Japanese (JA) and Korean (KO) each use an independent learning environment and support AI Camera, vocabulary generation, pronunciation, vocabulary saving and flashcards. Roll out and verify in order EN → ZH → JA → KO; EN is the first vertical slice and ZH validates environment isolation.
- Reuse feature modules, shared UI and domain flows across languages. Do not create per-language feature/source trees or hardcode English-only assumptions. Where real language variation requires it, represent it as data/configuration at an appropriate existing seam; define that shape only after vocabulary, pronunciation and AI contracts are confirmed. Do not introduce speculative language abstractions.
- The learning language is independent of UI localization. Confirmed MVP UI is Vietnamese only, and switching learning environments does not change it. Additional UI locales and a UI-language selector are deferred.
- EN and ZH screens have supplied Figma references. JA/KO must not receive distinct accent colors, typography or styling without approval; use approved shared design rules and request a page-level decision if a screen needs a lasting exception.

## 3.2 Platform compatibility and verification

- Confirmed MVP target is Android and iOS phones, using one Flutter codebase with consistent business behavior and the same Design System. Web and desktop are out of scope.
- Develop and verify Android first in the current Windows/VS Code environment. Keep shared code and package choices compatible with iOS; complete iOS-specific configuration and verify on macOS/Xcode when available.
- Do not put Android/iOS-dependent behavior in Domain. Keep shared Presentation, Domain, Data and design system code when behavior is the same. Add a platform-specific implementation only for a verified technical difference, without creating a speculative platform-adapter layer.
- Before selecting a package, verify compatibility with both Android and iOS and the actual project Flutter version. Minimum OS versions and package choices remain open until their relevant implementation stage.
- Platform-sensitive features must verify applicable camera/gallery permissions, camera and application lifecycle, secure storage, TTS, safe areas/system insets, navigation/back behavior, responsive layout and multilingual script rendering. AI Camera requires a real-device check on each platform.
- Report feature status as `Implemented`, `Android Verified`, `iOS Pending Verification` or `iOS Verified`. Do not claim iOS verification without iOS evidence; MVP completion requires required checks to pass on both platforms.

## 2 Riverpod conventions

- Bootstrap a ProviderScope at the app root. Use Provider for dependency construction and the installed Riverpod version's supported Notifier/AsyncNotifier APIs for mutable or asynchronous UI state; retain established compatible patterns if migrating existing code.
- Use ref.watch for reactive rendering and dependency tracking, ref.read for event handlers, ref.listen for appropriate one-off UI effects. Do not perform network calls directly in build methods.
- Use immutable state, explicit loading/error/data states, and keyed providers for language-specific resources where appropriate. Dispose screen-scoped state when no longer needed; keep session/active-language state at its intended lifetime.
- Test with ProviderContainer/ProviderScope overrides and fake domain repositories. Do not put Riverpod in domain entities or shared visual widgets solely for convenience.

### App composition and routing

- `lib/main.dart` starts `ProviderScope(child: LingoLensApp())`; `lib/app/app.dart` composes `MaterialApp.router`, Vietnamese locale, Light/Dark themes and the application-level in-memory `appThemeModeProvider`.
- `lib/app/router/app_router.dart` exposes the app router as an overridable `Provider<GoRouter>`. The provider disposes its router; the initial route is `/` and resolves to the Welcome screen. Add authentication redirects only when real auth state and its public contract exist.
- Stage 2.2 adds `/register`. App routing coordinates Welcome push and Register back navigation through callbacks; the auth Presentation page owns only its form-local state and validation. No auth provider, Data/Domain modules, API, storage or guard exists before an approved Authentication contract.
- `go_router` is the Stage 1 router because it uses Flutter's Router API and supports declarative routes and future auth redirects. Current locked package version: 18.2.0.
- Riverpod is used for the app router dependency and composition; no placeholder product providers or business state are created. Current locked `flutter_riverpod` version: 3.5.0.

## 3 Design system ownership

- `design-system/lingolens/MASTER.md` v0.4.0 is approved as the MVP visual baseline. Raster-derived values remain approximate, and approval did not change tokens; exact Figma Inspect data and JA/KO-specific styling remain open.
- `core/design_system/tokens/`: raw design constants; `theme/`: ThemeData, ColorScheme, TextTheme and ThemeExtension (copyWith/lerp); `components/`: shared UI primitives. Feature-specific compositions stay in `features/<feature>/presentation/widgets/`.
- Global brand tokens remain stable across languages. Resolve the active learning palette from application/feature state at the composition boundary and pass semantic theme values to widgets. Theme classes must not import language feature providers.
- Use localized strings in resources, not hardcoded widget text. Prefer existing assets and packages; document dependencies and licenses. Stage 10.2 uses Material 3 Dark generated from the approved brand color by explicit product approval; no hand-authored Dark palette or persistence is introduced. Screen-specific fixed colors need semantic contrast review when Dark is enabled.
- Confirmed MVP UI localization: Vietnamese only, independent of the active learning environment. Use Flutter's official `flutter_localizations`, `gen-l10n` and ARB workflow; keep source ARB resources centralized under `lib/l10n/` (or an approved equivalent) and use the generated localization API at the app/presentation layer. Do not add a UI-locale selector or pre-create other locale files for MVP.
- Static user-facing text, including buttons, labels, navigation and errors, belongs in ARB resources; use generated parameter/plural APIs where needed. Keep vocabulary, learning content and dynamic API/domain values out of ARB. Domain code should expose behavior/results rather than localized presentation text; map those results to Vietnamese messages at the presentation boundary.
- UI locale is app-level state/configuration and does not follow the active learning language. Keep layout and text rendering able to display Vietnamese, Simplified Chinese, Japanese and Korean content with variable lengths.
- Avoid unnecessary abstractions; extract reusable patterns only when justified. Raw color values belong in token definitions except documented technical exceptions.
- Stage 1 keeps shared controls in Flutter `ThemeData` component themes; it does not add wrapper widgets where theme configuration is sufficient. Tokens are in `lib/core/design_system/tokens/`, and `AppTheme` maps them to a light Material 3 `ThemeData`.
- With the installed Flutter 3.50 SDK, Material widgets are imported from the standalone `package:material_ui/material_ui.dart` package (locked version 1.13.0). Flutter `flutter_localizations`, `gen-l10n`, and the Vietnamese ARB catalog remain the source for app strings; `material_ui` supplies Material and Widgets localization delegates.
- No Figma font files or exact font identity were supplied. Stage 1 uses the platform/system font fallback; exact cross-script glyph coverage and final typography remain device verification items.

## 3.1 Image-driven feature implementation

Task-attached images define screen presentation, not architecture or business logic. Before UI editing read the master and relevant override, inspect images and locate the actual feature using PROJECT_MAP. Map each visual region to an existing shared primitive or feature-local widget. Only introduce tokens/components for justified reuse; no raw screenshot as a screen, no fixed layout copied from raster pixel coordinates, no fixture user data in production. A presentation-only task need not create data/domain folders. New behavior must use verified domain contracts and feature DI; no invented endpoints, repositories or mock success to make the screen look complete. A screenshot may imply a button exists but not what backend request it makes. Use app flows for cross-feature navigation when appropriate. Test the actual interactions and visual states against the reference; expand dependency review only as required. Follow MASTER §1.1 for conflicts and AGENTS.md for skill routing.

## 4 Screen ownership

| Figma screens | Feature | Example page |
|---|---|---|
| 01 Welcome | onboarding | welcome_page.dart |
| 02 Register | auth | register_page.dart |
| 05 Choose language | learning_environment | choose_language_page.dart |
| 06 EN / 08 ZH Home | home | home_page.dart (shared layout) |
| 07 Switch language | learning_environment | switch_environment_page.dart |
| 10 AI detection | camera | object_detection_page.dart |
| 11 Vocabulary result | vocabulary | vocabulary_result_page.dart |
| 16 Flashcard | flashcard | flashcard_page.dart |

Illustrative token snippet (not a complete runnable theme):

```dart
import 'package:material_ui/material_ui.dart';

abstract final class AppColors {
  static const primary = Color(0xFF5045E6);
  static const canvas = Color(0xFFF9FBFC);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF101828);
  static const zhAccent = Color(0xFF0E766E);
}

abstract final class AppSpacing {
  static const double xs = 4, sm = 8, md = 12, lg = 16, xl = 24;
}
```


## UI-first previews and the integration seam

UI-first changes delivery order; it does not change the confirmed product requirements or the Feature-First + Clean Architecture + Riverpod direction.

- Keep fixture models and sample states in the owning feature's Presentation preview area or test fixtures. They describe display scenarios only; they are not Domain entities, persistence models or Backend contracts.
- Use local Presentation state for screen-only interactions. Add Riverpod state when it is shared across screens or needs a real lifecycle; do not create empty Data/Domain layers, mock repositories or fake data sources to make a prototype appear integrated.
- Preview fixtures may render loading, error, empty, populated and designed success states. Label or isolate fixture-only entry points so preview output cannot be mistaken for production data or a completed operation.
- Development preview seam: `lib/app/router/app_router.dart` registers `/__preview/choose-language`, `/__preview/home/en`, `/__preview/home/zh`, `/__preview/switch-language/en` and `/__preview/switch-language/zh` only when both `kDebugMode` and the explicit `LINGOLENS_ENABLE_UI_PREVIEW=true` compile-time define are active. With that opt-in, the router starts at Choose Language; otherwise normal startup remains `/` (Welcome). Preview routes are absent in profile/release builds even if the define is set. Choose Language passes the selected EN/ZH and goal to a presentation-only Home fixture. Home opens the shared switch screen; query parameters carry independent EN/ZH preview goals across confirm and cancel transitions. No fixture state is persisted. These routes do not create an authenticated state, bypass a production guard or establish Guest Mode. Add future preview destinations only with their screen tasks.
- At integration, keep the screen interface stable where practical and replace its fixture input with approved feature state. App/feature Riverpod composition injects the approved Domain use case or public interface; Data adapters implement the external contract. Widgets must not depend on raw HTTP, database or provider clients.
- Production success, account/session state and AI results must come from confirmed behavior. Preview state transitions remain separate from those production outcomes.

## Change discipline
Inspect existing conventions and installed Riverpod version before editing. Use public feature contracts, follow dependencies and tests, and expand discovery when changing shared contracts. Record approved architectural decisions in this file or linked ADRs. Do not perform a migration merely to match this proposed tree.
