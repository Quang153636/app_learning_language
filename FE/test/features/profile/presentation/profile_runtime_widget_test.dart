import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/features/profile/domain/profile_repository.dart';
import 'package:app_learning_language/features/profile/presentation/pages/profile_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'runtime M01 binds owned data and never renders preview identity',
    (tester) async {
      var ageDialogRequested = false;
      var accountSettingsRequested = false;
      tester.view.physicalSize = const Size(720, 1600);
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light,
            locale: const Locale('vi'),
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: ProfilePage(
              languageCode: 'KO',
              runtimeProfile: const PrivateProfile(
                accountId: 'account',
                displayName: 'D10 synthetic',
                contactEmail: 'd10@example.test',
                version: 1,
                ageEligibility: 'UNKNOWN',
                ageDeclaredAt: null,
                communityEligible: false,
                pendingName: null,
                totalXp: 7,
                totalSavedWords: 2,
                environments: [
                  ProfileEnvironment(
                    id: 'env-ko',
                    language: 'KO',
                    active: true,
                    xp: 7,
                    savedWords: 2,
                  ),
                ],
              ),
              onSwitchEnvironment: (_) {},
              onHome: () {},
              onLearning: () {},
              onCommunity: () {},
              onCamera: () {},
              onThemeSettings: () {},
              onAccountSettings: () => accountSettingsRequested = true,
              onNotifications: () {},
              onAgeDeclaration: () => ageDialogRequested = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('D10 synthetic'), findsOneWidget);
      expect(find.text('d10@example.test'), findsOneWidget);
      expect(find.textContaining('KO '), findsWidgets);
      expect(find.textContaining('@minh.nguyen'), findsNothing);
      expect(find.textContaining('2,820'), findsNothing);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      expect(ageDialogRequested, isTrue);
      final settings = find.text('Cài đặt & Bảo mật tài khoản');
      await tester.ensureVisible(settings);
      await tester.tap(settings);
      expect(accountSettingsRequested, isTrue);
      expect(
        find.text(
          'Tính năng này đang chờ triển khai. Đây là giao diện xem trước.',
        ),
        findsNothing,
      );
    },
  );
}
