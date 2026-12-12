# Flutter widget test execution

Run both configurations for a Phase A UI test gate that changes executable behavior. QG3.4 is documentation-only and does not rerun them:

| Matrix | Command | Purpose |
|---|---|---|
| Default startup | `flutter test --reporter expanded` | Production startup at Welcome, auth presentation, and preview route opt-out checks. |
| Debug preview | `flutter test test/features test/responsive_design_audit_test.dart --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter expanded` | Opt-in Choose Language startup, feature preview flows, and responsive checks. |

`test/app_test.dart` tests Welcome and auth routes explicitly from `/`; its startup check asserts Welcome without the define and Choose Language with it. The full combined preview command, `flutter test --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter expanded`, is also supported. It covers `app_test.dart` in the preview configuration and should exit 0. Run it when a single preview-enabled full-suite result is needed; the two matrix commands above remain the required gate because they also verify opt-out behavior.

The preview matrix includes `test/features/` and `test/responsive_design_audit_test.dart`; it does not include `test/core/design_system/app_bottom_navigation_test.dart`. When shared navigation changes, run that focused test with `--dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true` in addition to the two matrices, or use the combined preview suite for full opt-in coverage. QG3.3 last recorded 43 default passes, 253 feature/responsive preview passes and 7 focused bottom-navigation passes; these are historical results, not QG3.4 verification.

The router registers preview routes only with both `kDebugMode` and the compile-time define. The define changes debug startup only and does not create a session. Source guards and default opt-out tests do not prove profile/release runtime behavior or exclusion of preview fixtures from release artifacts; those checks remain open. Do not omit failing tests or treat a passing run with tap warnings as clean verification. For tasks requiring Android runtime, follow the preferred device and explicit ADB targeting in `AGENTS.md`.
