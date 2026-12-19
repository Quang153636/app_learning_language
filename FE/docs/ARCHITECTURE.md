# LINGOLENS — Architecture

**C7.1 architecture audit (2026-12-19; Owner review pending):** [Coverage/readiness report](PHASE_C7_1_BACKEND_COVERAGE_READINESS_AUDIT.md) records current module seams, owner operations and transaction boundaries against B4/B6. It identifies one internal I21 E05-receipt ownership debt, partial I11/M01 DTOs, P04/P05 missing HTTP, extra Study/audio helper routes, and a production runtime limited to development/test. No architecture implementation changed; C7.2 and C7.3 are proposed, not started.

**C6.5D Backend overlay (2026-12-19; Scoped Local Verified, Owner review pending):**

[C6.5D evidence](PHASE_C6_5D_ACCOUNT_DELETION.md) adds an internal Account deletion coordinator and worker over Identity's atomic cutoff and module-owned cleanup. One B5 receipt table has nullable Account FK per Owner decision; C0 durable job and operation receipt are reused. The Account is removed only after dependent local rows; media cleanup can hold completion pending. I21/I22a/I23a HTTP and production deletion remain Blocked, including cross-Account thread policy and B3/B8 proof. Older overlays below are historical.

**C6.5C Backend overlay (2026-12-19; Scoped Local Verified, Owner review pending):** [C6.5C evidence](PHASE_C6_5C_COMMUNITY_MEDIA_RETENTION_CLEANUP.md) adds an internal Community deletion flow over Community-owned target removal, Moderation-owned audit redaction/retention and Notifications-owned notice/Inbox cleanup. PostgreSQL row locks serialize deletion with report/review intake. Existing C0 durable jobs handle E05 private-media retry; the worker no longer marks a post-deadline removal complete. No UGC/Avatar media pipeline or public route is opened. C6.5A/B are Owner Accepted; production B3/B8/D04 gates remain. Older overlays below are historical.

**C6.5B Backend overlay (2026-12-19; Scoped Local Verified, Owner review pending):** [E05 evidence](PHASE_C6_5B_LEARNING_ENVIRONMENT_DELETION.md) records an Environment-owned deletion flow that coordinates module-owned PostgreSQL cleanup in one acceptance transaction, atomically invalidates the old active context and writes a minimal receipt. Camera private media uses the existing durable-job mechanism after commit; persistent failure remains an explicit incomplete state. Moderation detaches references to deleted UGC with a bounded audit clock. C6.5A is Owner Accepted. Production E05 remains gated by B3/B8/D04, backup/provider proof, publication and Manual Verification; C6.5C and Account Deletion have not begun. Older overlays below are historical.

**C6.5A Backend overlay (2026-12-19; Scoped Local Verified, Owner review pending):** [V08/L07 evidence](PHASE_C6_5A_VOCABULARY_COLLECTION_DELETION.md) records owner-coordinated synchronous deletion through Vocabulary/Library public operations. Study redacts deleted Vocabulary snapshots and invalidates pending work; Progress removes current item eligibility while retaining accepted credit. Four historical source FKs are detached and PostgreSQL guards reject new references to deleted sources. Physical source rows are removed without a Vocabulary tombstone. E05/Account lifecycle and backup/provider proof remain outside this slice; earlier C6.4 design-only wording below is historical.

**C6.4 lifecycle design overlay (2026-12-19; Batch A Owner Approved, Batch B Decision Gate):** [C6.4 design](PHASE_C6_4_RETENTION_DATA_LIFECYCLE_DESIGN.md) assigns deletion acceptance to the aggregate owner, cross-module cleanup to each module's public operation and PostgreSQL durable jobs to reconciliation. Batch A requires V08 removal of deleted Vocabulary content/audio from live and historical snapshots while preserving minimal accepted credits in a surviving Environment; L07 leaves Vocabulary and its valid snapshots intact. Immediate access cutoff precedes cleanup; backup/provider states remain separate. Required Study snapshot and FK edges need a later reviewed schema design; a content-free tombstone is not assumed approved. This is documentation only; C6.3 fixture verification remains Owner Accepted, runtime delivery Conditional and B3/B8 gates unchanged.

**Current C6.3 Backend overlay (2026-12-19; pending Owner review):** Notifications owns encrypted, versioned `device_push_binding` and per-device `notification_delivery` rows. Its internal fixture Push worker consumes C6.2 durable delivery intents, rechecks the live Learning source and binding before every attempt, and marks unknown outcomes without automatic retry. The runtime binding interface is disabled without an approved encryption key; no N07/N07a/N08 route or delivery timer is registered. Identity's loopback Mailpit `VerificationMail` port remains direct for initial OTP pending B8 durable-payload design. Community stays in-app only, and no FCM/APNs/Email provider is called. [C6.3 evidence](PHASE_C6_3_NOTIFICATION_DELIVERY_DEVICE_MANAGEMENT.md) records verification and B8 gates. C6.2 is Owner Accepted — Scoped Local Verified; older overlays below are historical.

**Current C6.2 Backend overlay (2026-12-19; pending Owner review):** `notifications/` now owns a PostgreSQL Learning digest scheduler and worker using the C0 `durable_job` table. Progress supplies current logical-day and independent Goal/Due/Streak facts; Identity supplies active Account/session; Environment supplies exact live selection. Conditional job claim, lease recovery and a single transaction for Inbox plus local Push intent preserve one Account/day effect. Optional Push quiet hours are checked before intent creation; no intent is consumed or sent. C6.1 N03–N06 remain fail closed/HTTP Blocked, and B3/B8 retention, delivery and Community gates remain open. [C6.2 evidence](PHASE_C6_2_NOTIFICATION_SCHEDULING_DURABLE_JOBS.md) records the limits. C6.1 is Owner Accepted — Scoped Local Verified; older overlays below are historical.

**Current C6.1 Backend overlay (2026-12-19; pending Owner review):** `notifications/` owns Account-scoped optional Preferences and Inbox persistence. N01/N02 HTTP use Identity's opaque session and Account lock with versioned writes; mandatory security cannot be disabled. The internal notification interface accepts identified account-security in-app intent inside an accepted business transaction and deduplicates by recipient/source event. Inbox/read state uses a monotonic sequence and signed Account-bound cursor/watermark. Learning/Community/Moderation rows are fail closed until source recheck and retention are approved; no N03–N08 HTTP, external delivery, broker or runtime event producer was added. [C6.1 evidence](PHASE_C6_1_NOTIFICATION_FOUNDATION.md) records boundaries and next dependencies. C5.1–C5.4 are Owner Accepted — Scoped Local Verified; older overlays below are historical.

**Current C5.4 Backend overlay (2026-12-19; pending Owner review):** `community/` now owns an internal Feed/Detail/Comment read interface and versioned Like/Bookmark relation storage. It consumes accepted visibility from Community's Moderation-applied projection, public attribution from Profile, Account/session from Identity and live origin/context from Environment. Signed cursors bind caller/context/filters; Popularity counts currently valid seven-day Likes and accepted Comments, excluding hidden, blocked and invalid-origin activity. No UGC HTTP controller or notification delivery was added because Community Rules and B8 gates remain open. C5.1–C5.3 are Owner Accepted — Scoped Local Verified. [C5.4 evidence](PHASE_C5_4_COMMUNITY_FEED_INTERACTIONS.md) has tests, limitations and the C6 handoff. The following C5.3/C5.2/C5.1 overlays are historical snapshots.

**Current C5.3 Backend overlay (2026-12-19; pending Owner review):** `moderation/` owns report/review cases and append-only decisions; its staff authority adapter denies all in runtime. Internal fixture decisions call Community or Profile owner operations within one PostgreSQL transaction so accepted Post/Comment/Name projections change only for the current exact revision. Report intake binds reporter, target, owner/origin and accepted version without suspending Account. No U15–U18, public UGC, Avatar or staff route is registered. Community Rules remain unpublished; C5.1/C5.2 are Owner Accepted — Scoped Local Verified, with M01 Conditional. [C5.3 evidence](PHASE_C5_3_MODERATION_REPORT_FOUNDATION.md) records tests and B8 gates. C5.4 has not begun.

**Current C5.2 Backend overlay (2026-12-19; pending Owner review):** Community owns account-wide reciprocal blocks and pending Post/Comment/Content Revision storage. U13a/U13b/U14 have real-session HTTP routes and relation-version checks; no UGC route is exposed. The Community access policy consumes Identity's Account/session checks, Environment's exact active context/origin interface and Profile's private age/rules facts. Runtime has no published Community Rules version, so every UGC access check denies; fixture rules exist only in tests. Moderation owns future decisions, while Community will own accepted visibility after B8 screening, authority and retention gates. [C5.2 evidence](PHASE_C5_2_COMMUNITY_FOUNDATION.md) records the scope. C5.1 is Owner Accepted — Scoped Local Verified with M01 Conditional; C5.3 has not begun.

**Current C5.1 Backend overlay (2026-12-19; pending Owner review):** Profile owns accepted private name, pending immutable name revisions, private age state and the narrowly shaped accepted-attribution interface. Identity calls Profile's enrollment writer inside registration; Profile consumes Identity's opaque-session authorization, Environment summaries and Progress/Library count projections without owning those tables. Profile version/ETag protects M03/M06; a declaration never grants Community access while current Rules and moderation/block gates are absent. No M02 public route or avatar/policy/staff decision adapter is exposed. Device sound and OS permission stay device-local; no Backend Settings module was added. [C5.1 evidence](PHASE_C5_1_PROFILE_SETTINGS_FOUNDATION.md) records the local verification and remaining B8 conditions. C4.4 is Owner Accepted within its scoped local slice; V08/L07 remain Blocked and move to C6 Data Lifecycle for readiness review.

**Current local C4.1 overlay (2026-12-17):** Backend Camera owns C01–C05 and its request/media/candidate tables, durable worker and Object Detection port; Vocabulary owns a separate generation port and existing content validation. Both adapters are explicit development/test fixtures with empty default mappings and no Cloud AI calls. The Camera worker checks original session and exact active Environment before and after detection. [C4.1 evidence](PHASE_C4_CAMERA_AI_FOUNDATION.md) records local limits. Flutter Feature-First, Riverpod and UI Preview seams are unchanged. Earlier C3/B3 overlays below are historical.

**Current local C3 overlay (2026-12-17; pending owner review):** Backend Study keeps session/question/assessment and Quiz option ownership; Progress keeps logical-day, credit and statistics ownership. S03 invokes Progress inside the same PostgreSQL transaction. An E01 composition in Progress reads owned Environment summaries without a module cycle; Library consumes Progress's public logical-day service for state/due filtering. The third C3 migration stores frozen Quiz options. No Flutter source or AI integration changed; C3 remains In Progress and C4 has not started. [C3 evidence](PHASE_C3_STUDY_PROGRESS.md) is current; older Phase C status in the paragraph below is historical.

**Phase C Authentication update (2026-12-16):** Owner approved O-C-AUTH-01–03 and Backend-owned Authentication, superseding the earlier Managed direction in the dated status below. The Flutter Feature-First + Clean Architecture + Riverpod baseline is unchanged. Backend Identity now has a limited local Email/Password, Initial OTP and opaque-session slice; see [PHASE_C_AUTHENTICATION_FOUNDATION.md](PHASE_C_AUTHENTICATION_FOUNDATION.md). Firebase Core Foundation remains Owner Accepted (Android verified, iOS pending); Firebase Auth compatibility findings remain historical, not a current provider approval. C2/C3 and B3 remain open at their stated gates.

**Workspace location:** `FE/docs/ARCHITECTURE.md`. Paths such as `lib/`, `test/` and `docs/` below are relative to `FE/`. Phase A closed with Owner Accepted Conditional Pass; B1.1–B1.10 and Overall B1 closed with Owner Accepted Requirements Quality Gate Pass. B2 Functional Scope & Use Cases closed with Owner Accepted Quality Gate Pass; see `docs/PHASE_B2_FUNCTIONAL_SPEC.md`. B3 is **Partially Completed — Owner-approved Deferral**: Prisma ORM, Backend-owned opaque sessions and Managed Authentication direction were approved, while Firebase Authentication remains a preferred unconfirmed candidate with P1/I1/D1/F01–F07 and the final B3 gate unresolved. CG-B3-01 remains Owner Accepted — Limited Pass; Cloud F02 6 Pass/2 Fail and CG-B3-P1-02 Fail remain evidence in `docs/PHASE_B3_TECHNOLOGY_EVALUATION.md`. B4 Backend Architecture & Module Design is **Completed — Owner Accepted (Conditional Pass)**: O-B4-01–04/06 and three review corrections are Approved; O-B4-05 is conditionally approved for Authentication responsibility boundaries only. The accepted design and gate are in `docs/PHASE_B4_BACKEND_ARCHITECTURE.md` and `docs/PHASE_B4_QUALITY_GATE.md`. B5 Database Design & ERD is **Completed — Owner Accepted (Conditional Pass)**: the 49-table design catalog, DB-09 policy, DB-01–10 review and same-owner constraints are owner-approved at design level. `operation_receipt` is retained for justified B6 commands, with B8 retention pending; B3/B8 and real PostgreSQL proof remain outstanding. `docs/PHASE_B5_DATABASE_DESIGN.md` holds the design and `docs/PHASE_B5_QUALITY_GATE.md` records **Owner Accepted Conditional Pass**. The B5 business schema remains incremental; C0 added platform `durable_job`; C1 added provider-independent Account, Learning Environment, initial Goal/Calendar, active choice and E02 receipt tables; C2 adds saved Vocabulary Item, Collection and Membership tables for an Owner Accepted scoped internal Library slice; C2 remains In Progress. C3 is In Progress with one locally verified `learning_day` migration, internal Goal/timezone calendar service and pure Study/Progress policies (see `docs/PHASE_C3_STUDY_PROGRESS.md`). Persistent Study sessions, assessments, credits and public business routes remain blocked by the real Authentication session gate; no production draft/save path exists. B6 API Contracts is **Completed — Owner Accepted (Conditional Pass)** with 107 operations (62 Required, 45 Conditional) in `docs/PHASE_B6_API_CONTRACTS.md`; its design-level gate is in `docs/PHASE_B6_QUALITY_GATE.md`. B7 AI Architecture & Provider Selection is **Completed — Owner Accepted (Conditional Pass / Free-tier Development Scope)** in `docs/PHASE_B7_AI_ARCHITECTURE.md` and `docs/PHASE_B7_QUALITY_GATE.md`; no production provider/model is confirmed. B8 Security, Privacy & Infrastructure is **Completed — Owner Accepted (Design Quality Gate: Conditional Pass)** in `docs/PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md`. Phase B Final Quality Gate is **Conditional Pass for provider-independent C0** in `docs/PHASE_B_FINAL_QUALITY_GATE.md`; C0 local Backend Foundation is implemented and verified in `BE/be-db/`. D01–D11 remain in `docs/PHASE_B1_OVERALL_QUALITY_GATE.md`. No implementation or provider verification is implied by B4 closure.

**Required architecture:** Feature-First + Clean Architecture (Data – Domain – Presentation) + Riverpod for state management and dependency injection. The architecture is confirmed by the project owner. The tree below remains a target layout, not a claim that every folder exists; current verified paths and routes are in `docs/PROJECT_MAP.md`. Create folders only when needed.

```text
lib/
  main.dart
  app/
    app.dart
    router/
    theme/                    # applied in-memory ThemeMode exists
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
    community/                # EN/ZH presentation previews exist
    profile/                  # EN/ZH presentation previews exist
    notifications/            # EN/ZH presentation preview and bell exist
test/
  core/design_system/
  features/                   # mirror relevant lib feature paths
integration_test/
```

Each feature uses the same layer convention where applicable. Presentation-only features need not contain empty data/domain layers. Do not create speculative repositories or use cases just to satisfy the folder tree.

**Current Phase A implementation:** Stage 1–11.1 provides Presentation UI and debug previews, not production learning operations. `lib/core/design_system/components/app_bottom_navigation.dart` is shared by Home, Community, Vocabulary Library and Profile and accepts selected tab plus callbacks without feature/router dependencies. `lib/app/theme/app_theme_mode.dart` owns the applied in-memory `ThemeMode`; the Profile theme page owns only its draft. Notifications read IDs live in a feature Presentation preview Riverpod notifier keyed by language; Community preview reactions use a separate feature notifier keyed by language/post. Other screen-only search, form, selection and rating state remains local. These are preview state seams, not Data/Domain contracts or persistence. QG3.1–QG3.3 remediated tests, contrast and bottom navigation; QG4 is still required to close Phase A.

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
- Cloud AI requires Internet. Represent offline, processing, timeout/provider-error and retry states truthfully; prevent duplicate requests. Validate captured images, avoid logging original photos or credentials, and remove unnecessary metadata where appropriate. B1.3 confirms the LINGOLENS active-image use and cleanup deadlines; exact mechanisms and provider/backup retention remain Deferred to B7/B8. Clearly disclose the Cloud processing purpose and do not use images beyond the disclosed/accepted purpose.
- On-device AI, hybrid AI and offline detection are deferred from MVP.
- Confirmed entry policy: resolve authentication before learning-environment setup. Unauthenticated users enter Welcome/Authentication; authenticated users without an environment enter setup; authenticated users with an environment enter Home. Keep this decision at the app/router composition level; do not add Guest Mode abstractions for MVP.
- Confirmed B1.1: Email/Password, Google Sign-In and Sign in with Apple are all required before MVP acceptance, implemented in that priority order. Sign-in methods authenticate a LINGOLENS internal account identity. Equal email addresses never cause automatic account linking; explicit signed-in linking, account recovery, method changes, session lifetimes, suspension and deletion rules are recorded in `docs/PHASE_B1_DISCOVERY.md`. R1–R4 and the B1.1 Requirements Quality Gate Pass are Owner Accepted; B1.2 is also Owner Accepted. B3 selects a Backend-owned opaque LINGOLENS session and Managed Authentication direction; the provider and detailed token/session contract remain Open, and API contracts belong to B6.
- Confirmed data ownership: vocabulary, XP, streak, daily goals and flashcard progress are scoped to both account and learning environment. B1.2-03 makes the active environment Backend-authoritative and shared across an account's devices; switching preserves each environment's data and protects unsaved work. Language-scoped asynchronous operations retain their starting account/environment/context identity. B1.2-04 confirms explicit add, irreversible owned-environment deletion and no separate reset; B1.2-05 confirms owner-only summaries and writes accepted only for a still-valid active context, without revalidating stale work after switching back. B1.2–B1.10 Requirements Quality Gate Pass are Owner Accepted; B1.5 confirms private same-environment Collection references, B1.6 confirms study sessions and B1.7 confirms progress formulas and R1/R2. B1.8-01–20 confirm age-gated, language-scoped Community rules with origin-environment deletion and account-level blocking. B1.9-01–18 confirm Light-only MVP Profile/Settings scope. B1.10-01–16/Event Matrix confirm notification behavior. B1.3-01–20 confirm Camera business rules, with its Requirements Quality Gate Owner Accepted. Auth provider, token/session storage and API contract remain open.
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

- `lib/main.dart` initializes Flutter binding and `firebase_core` with generated `DefaultFirebaseOptions.currentPlatform` before `runApp(const ProviderScope(child: LingoLensApp()))`. Firebase Foundation Integration is Completed – Owner Accepted and Android Verified on SM A546E; iOS startup remains Pending Verification. The Spark project `app-learning-language` serves Development and the separately guarded Authentication feasibility gate. Firebase Core verification does not verify Firebase Authentication. `lib/app/app.dart` composes `MaterialApp.router`, Vietnamese locale, Light/Dark themes and the application-level in-memory `appThemeModeProvider`.
- `lib/app/router/app_router.dart` exposes the app router as an overridable `Provider<GoRouter>`. The provider disposes its router; normal initial route `/` resolves to Welcome, while debug plus explicit preview opt-in starts at `/__preview/choose-language`. Add authentication redirects only when real auth state and its public contract exist.
- Stage 2.2 adds `/register`. App routing coordinates Welcome push and Register back navigation through callbacks; the auth Presentation page owns only its form-local state and validation. No auth provider, Data/Domain modules, API, storage or guard exists before an approved Authentication contract.
- `go_router` is the Stage 1 router because it uses Flutter's Router API and supports declarative routes and future auth redirects. Current locked package version: 18.2.0.
- Riverpod owns app router and applied in-memory ThemeMode, plus feature-local shared preview state where actual cross-screen UI responsibility exists (Community reactions and Notifications read status). These providers do not establish production business state. Current locked `flutter_riverpod` version: 3.5.0.

## 3 Design system ownership

- `design-system/lingolens/MASTER.md` v0.4.0 is approved as the MVP visual baseline. Raster-derived values remain approximate, and approval did not change tokens; exact Figma Inspect data and JA/KO-specific styling remain open.
- `core/design_system/tokens/`: raw design constants; `theme/`: ThemeData, ColorScheme, TextTheme and ThemeExtension (copyWith/lerp); `components/`: shared UI primitives. Feature-specific compositions stay in `features/<feature>/presentation/widgets/`.
- Global brand tokens remain stable across languages. Resolve the active learning palette from application/feature state at the composition boundary and pass semantic theme values to widgets. Theme classes must not import language feature providers.
- Use localized strings in resources, not hardcoded widget text. Prefer existing assets and packages; document dependencies and licenses. Stage 10.2 uses Material 3 Dark generated from the approved brand color by explicit product approval; no hand-authored Dark palette or persistence is introduced. Screen-specific fixed colors need semantic contrast review when Dark is enabled.
- Confirmed MVP UI localization: Vietnamese only, independent of the active learning environment. Use Flutter's official `flutter_localizations`, `gen-l10n` and ARB workflow; keep source ARB resources centralized under `lib/l10n/` (or an approved equivalent) and use the generated localization API at the app/presentation layer. Do not add a UI-locale selector or pre-create other locale files for MVP.
- Static user-facing text, including buttons, labels, navigation and errors, belongs in ARB resources; use generated parameter/plural APIs where needed. Keep vocabulary, learning content and dynamic API/domain values out of ARB. Domain code should expose behavior/results rather than localized presentation text; map those results to Vietnamese messages at the presentation boundary.
- UI locale is app-level state/configuration and does not follow the active learning language. Keep layout and text rendering able to display Vietnamese, Simplified Chinese, Japanese and Korean content with variable lengths.
- Avoid unnecessary abstractions; extract reusable patterns only when justified. Raw color values belong in token definitions except documented technical exceptions.
- Stage 1 styled standard controls through Flutter `ThemeData`; QG3.3 added the justified feature-independent `AppBottomNavigation` under `components/` for four call sites. `AppTheme` maps approved tokens to Light and derives Dark as recorded at Stage 10.2. Avoid wrappers where theme configuration is sufficient.
- With the installed Flutter 3.50 SDK, Material widgets are imported from the standalone `package:material_ui/material_ui.dart` package (locked version 1.13.0). Flutter `flutter_localizations`, `gen-l10n`, and the Vietnamese ARB catalog remain the source for app strings; `material_ui` supplies Material and Widgets localization delegates.
- No Figma font files or exact font identity were supplied. Stage 1 uses the platform/system font fallback; exact cross-script glyph coverage and final typography remain device verification items.

## 3.1 Image-driven feature implementation

Task-attached images define screen presentation, not architecture or business logic. Before UI editing read the master and relevant override, inspect images and locate the actual feature using PROJECT_MAP. Map each visual region to an existing shared primitive or feature-local widget. Only introduce tokens/components for justified reuse; no raw screenshot as a screen, no fixed layout copied from raster pixel coordinates, no fixture user data in production. A presentation-only task need not create data/domain folders. New behavior must use verified domain contracts and feature DI; no invented endpoints, repositories or mock success to make the screen look complete. A screenshot may imply a button exists but not what backend request it makes. Use app flows for cross-feature navigation when appropriate. Test the actual interactions and visual states against the reference; expand dependency review only as required. Follow MASTER §1.1 for conflicts and AGENTS.md for skill routing.

## 4 Screen ownership

| Figma screens | Feature | Current page |
|---|---|---|
| 01 Welcome | onboarding | welcome_page.dart |
| 02 Register | auth | register_page.dart |
| 03 Login | auth | login_page.dart |
| 05 Choose language | learning_environment | choose_language_page.dart |
| 06 EN / 08 ZH Home | home | home_page.dart (shared layout) |
| 07 Switch language | learning_environment | switch_environment_page.dart |
| 10 AI detection preview | camera | ai_camera_page.dart |
| 11 Vocabulary result | vocabulary | vocabulary_result_page.dart |
| 16 Flashcard | flashcard | flashcard_page.dart |
| 14 Vocabulary Library | vocabulary | vocabulary_library_page.dart |
| 19–22d Community | community | community_page.dart and related presentation pages |
| 26–27 Profile / Theme Settings | profile | profile_page.dart, theme_settings_page.dart |
| 06b Notifications | notifications | notifications_page.dart |

For exact current token values, read `lib/core/design_system/tokens/` and the approved `design-system/lingolens/MASTER.md`; this architecture document does not duplicate those values.


## UI-first previews and the integration seam

UI-first changes delivery order; it does not change the confirmed product requirements or the Feature-First + Clean Architecture + Riverpod direction.

- Keep fixture models and sample states in the owning feature's Presentation preview area or test fixtures. They describe display scenarios only; they are not Domain entities, persistence models or Backend contracts.
- Use local Presentation state for screen-only interactions. Add Riverpod state when it is shared across screens or needs a real lifecycle; do not create empty Data/Domain layers, mock repositories or fake data sources to make a prototype appear integrated.
- Preview fixtures may render loading, error, empty, populated and designed success states. Label or isolate fixture-only entry points so preview output cannot be mistaken for production data or a completed operation.
- Development preview seam: `lib/app/router/app_router.dart` registers the current `/__preview/` routes only when both `kDebugMode` and explicit `LINGOLENS_ENABLE_UI_PREVIEW=true` are active. The full verified route list is in `docs/PROJECT_MAP.md`; it includes Choose Language and EN/ZH Home, Camera, Switch Environment, Vocabulary Result, Flashcard, Library, Community flows, Profile/Theme Settings and Notifications. Opt-in debug startup opens Choose Language; otherwise startup is `/` Welcome. App callbacks preserve active learning language and independent EN/ZH preview goals through supported navigation and Back. No fixture is persisted, no authenticated state or Guest Mode is created, and no production auth guard is bypassed. Source registration guards are verified; profile/release route runtime and fixture exclusion from release artifacts have not been verified by this documentation task. Add future preview destinations only with their screen tasks.
- At integration, keep the screen interface stable where practical and replace its fixture input with approved feature state. App/feature Riverpod composition injects the approved Domain use case or public interface; Data adapters implement the external contract. Widgets must not depend on raw HTTP, database or provider clients.
- Production success, account/session state and AI results must come from confirmed behavior. Preview state transitions remain separate from those production outcomes.

## Change discipline
Inspect existing conventions and installed Riverpod version before editing. Use public feature contracts, follow dependencies and tests, and expand discovery when changing shared contracts. Record approved architectural decisions in this file or linked ADRs. Do not perform a migration merely to match this proposed tree.
