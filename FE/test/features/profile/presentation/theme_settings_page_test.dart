import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Profile opens theme settings without losing language context', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    expect(find.text('Luôn dùng giao diện Sáng'), findsOneWidget);
    expect(find.byType(ThemeSettingsPage), findsOneWidget);
  });

  testWidgets('Theme choice stays draft until Apply; Back discards it', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luôn dùng giao diện Tối'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-selected-dark')), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemeSettingsPage), findsNothing);
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-selected-light')), findsOneWidget);
  });

  testWidgets('Apply Dark updates the app theme without leaving Profile', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luôn dùng giao diện Tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Áp dụng cho toàn bộ ứng dụng'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(find.byType(ThemeSettingsPage), findsNothing);
    final profileScaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    final scheme = Theme.of(tester.element(find.byType(Scaffold).last));
    expect(profileScaffold.backgroundColor, scheme.scaffoldBackgroundColor);
    expect(
      find.byKey(const ValueKey('profile-environment-zh')),
      findsOneWidget,
    );
    await tester.tap(find.text('Trang chủ'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5 từ'), findsOneWidget);
  });

  testWidgets('Theme settings stays usable at 320x640 and 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Theo cài đặt hệ thống'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text('Áp dụng cho toàn bộ ứng dụng').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('Dark theme reaches ZH Library without changing language', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/profile/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luôn dùng giao diện Tối'));
    await tester.tap(find.text('Áp dụng cho toàn bộ ứng dụng'));
    await tester.pumpAndSettle();
    router.go('/__preview/library/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    final theme = Theme.of(tester.element(find.byType(Scaffold).last));
    expect(scaffold.backgroundColor, theme.scaffoldBackgroundColor);
    expect(find.textContaining('ZH Tiếng Trung'), findsWidgets);
  });

  testWidgets('System follows device brightness and Light can be reapplied', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theo cài đặt hệ thống'));
    await tester.tap(find.text('Áp dụng cho toàn bộ ứng dụng'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(Scaffold).last)).brightness,
      Brightness.dark,
    );
    tester.platformDispatcher.clearPlatformBrightnessTestValue();
    await openThemeSettings(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('theme-selected-system')), findsOneWidget);
    await tester.tap(find.text('Luôn dùng giao diện Sáng'));
    await tester.tap(find.text('Áp dụng cho toàn bộ ứng dụng'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );
    expect(
      find.byKey(const ValueKey('profile-environment-en')),
      findsOneWidget,
    );
  });
}

Future<void> openThemeSettings(WidgetTester tester) async {
  final settings = find.text('Giao diện Sáng / Tối');
  await tester.ensureVisible(settings);
  await tester.pumpAndSettle();
  await tester.tap(settings);
}
