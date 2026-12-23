import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/features/notifications/domain/notification_preferences_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/notification_preferences_section.dart';
import 'package:app_learning_language/features/notifications/presentation/pages/notifications_page.dart';
import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const rootKey = ValueKey('d12-visual-root');

Widget frame(Widget child) => ProviderScope(
  child: RepaintBoundary(
    key: rootKey,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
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

void size(WidgetTester tester) {
  tester.view.physicalSize = const Size(720, 1600);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  testWidgets('D12 approved Settings controls visual baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(
      frame(
        ThemeSettingsPage(
          onBack: () {},
          notificationSection: NotificationPreferencesControls(
            value: const NotificationPreferences(
              learningEnabled: true,
              communityEnabled: false,
              version: 1,
            ),
            busy: false,
            onLearningChanged: (_) {},
            onCommunityChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(rootKey),
      matchesGoldenFile('settings_controls.png'),
    );
  });

  testWidgets('D12 Notifications Preview visual baseline', (tester) async {
    size(tester);
    await tester.pumpWidget(
      frame(NotificationsPage(languageCode: 'EN', onBack: () {})),
    );
    await tester.pumpAndSettle();
    await expectLater(
      find.byKey(rootKey),
      matchesGoldenFile('notifications_preview.png'),
    );
  });
}
