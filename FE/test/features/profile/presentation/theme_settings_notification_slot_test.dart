import 'package:app_learning_language/features/profile/presentation/pages/theme_settings_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'local Settings can host D12 controls without changing Preview default',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('vi'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ThemeSettingsPage(
              onBack: () {},
              notificationSection: const Text('D12 preference controls'),
            ),
          ),
        ),
      );
      expect(find.text('D12 preference controls'), findsOneWidget);
    },
  );
}
