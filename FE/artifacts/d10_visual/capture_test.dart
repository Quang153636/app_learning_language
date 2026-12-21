import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/profile/presentation/pages/profile_page.dart';
import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const visualStage = String.fromEnvironment('VISUAL_STAGE');
const rootKey = ValueKey('d10-visual-root');

Widget frame(Widget child) => ProviderScope(
  child: RepaintBoundary(
    key: rootKey,
    child: MaterialApp(
      theme: AppTheme.light,
      locale: const Locale('vi'),
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  ),
);

Future<void> capture(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  await expectLater(
    find.byKey(rootKey),
    matchesGoldenFile('$visualStage/$name.png'),
  );
}

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('Login preview baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(frame(LoginPage(onBack: () {}, onRegister: () {})));
    await capture(tester, 'login');
  });

  testWidgets('Register preview baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(frame(RegisterPage(onBack: () {}, onLogin: () {})));
    await capture(tester, 'register');
  });

  testWidgets('Profile preview baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(frame(ProfilePage(
      languageCode: 'EN',
      english: HomePreviewFixtures.english(),
      chinese: HomePreviewFixtures.chinese(),
      onSwitchEnvironment: (_) {},
      onHome: () {},
      onLearning: () {},
      onCommunity: () {},
      onCamera: () {},
      onThemeSettings: () {},
      onNotifications: () {},
    )));
    await capture(tester, 'profile');
  });

  testWidgets('Theme Settings preview baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(frame(ThemeSettingsPage(onBack: () {})));
    await capture(tester, 'theme_settings');
  });
}
