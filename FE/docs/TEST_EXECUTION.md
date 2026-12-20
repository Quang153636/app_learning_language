# Flutter widget test execution

Run both configurations for a Phase A UI test gate that changes executable behavior. QG3.4 is documentation-only and does not rerun them:

| Matrix | Command | Purpose |
|---|---|---|
| Default startup | `flutter test --reporter expanded` | Production startup at Welcome, auth presentation, and preview route opt-out checks. |
| Debug preview | `flutter test test/features test/responsive_design_audit_test.dart --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter expanded` | Opt-in Choose Language startup, feature preview flows, and responsive checks. |

`test/app_test.dart` tests Welcome and auth routes explicitly from `/`; its startup check asserts Welcome without the define and Choose Language with it. **D3 update, 2026-12-20:** The historical full combined Preview command no longer represents one valid mode for every test: D1/D2 `test/app/router/local_identity_router_test.dart` requires the local API route while `LINGOLENS_ENABLE_UI_PREVIEW=true` deliberately disables that runtime. A combined run in D3 had seven mode-conflict failures. Keep the two documented matrices separate; D3's final default matrix passed 117/117 and the feature/responsive Preview matrix passed 347/347. Do not treat the combined-mode failures as a Library regression or silently omit them from evidence.

The preview matrix includes `test/features/` and `test/responsive_design_audit_test.dart`; it does not include `test/core/design_system/app_bottom_navigation_test.dart`. When shared navigation changes, run that focused test with `--dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` in addition to the two matrices, or use the combined preview suite for full opt-in coverage. QG3.3 last recorded 43 default passes, 253 feature/responsive preview passes and 7 focused bottom-navigation passes; these are historical results, not QG3.4 verification.

The router registers preview routes only with both `kDebugMode` and the compile-time define. The define changes debug startup only and does not create a session. Source guards and default opt-out tests do not prove profile/release runtime behavior or exclusion of preview fixtures from release artifacts; those checks remain open. Do not omit failing tests or treat a passing run with tap warnings as clean verification. For tasks requiring Android runtime, follow the preferred device and explicit ADB targeting in `AGENTS.md`.
