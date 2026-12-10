import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/router/app_router.dart';
import 'package:app_learning_language/app/router/foundation_page.dart';
import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('app starts with the Vietnamese foundation destination', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    expect(find.text('Nền tảng LingoLens'), findsOneWidget);
    expect(
      find.text(
        'Ứng dụng đang dùng giao diện tiếng Việt và sẵn sàng cho các nền tảng học tập tiếp theo.',
      ),
      findsOneWidget,
    );
    expect(
      Localizations.localeOf(tester.element(find.byType(Scaffold)))
          .languageCode,
      'vi',
    );
  });

  testWidgets(
    'app router can be overridden and navigates to an injected route',
    (tester) async {
      final testRouter = GoRouter(
        initialLocation: '/test-route',
        routes: [
          GoRoute(
            path: '/test-route',
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('Test route reached'))),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appRouterProvider.overrideWith((ref) {
              ref.onDispose(testRouter.dispose);
              return testRouter;
            }),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test route reached'), findsOneWidget);
    },
  );

  test('theme uses the approved global brand and canvas tokens', () {
    expect(AppTheme.light.colorScheme.primary, AppColors.primary);
    expect(AppTheme.light.scaffoldBackgroundColor, AppColors.canvas);
    expect(AppTheme.light.colorScheme.surface, AppColors.surface);
    expect(AppSpacing.section, 24);
  });

  testWidgets(
    'foundation page remains reachable on a compact viewport with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const FoundationPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final title = find.text('Nền tảng LingoLens');
      final description = find.text(
        'Ứng dụng đang dùng giao diện tiếng Việt và sẵn sàng cho các nền tảng học tập tiếp theo.',
      );
      final scrollView = find.byType(SingleChildScrollView);

      expect(title, findsOneWidget);
      expect(description, findsOneWidget);
      expect(find.byIcon(Icons.center_focus_strong_outlined), findsOneWidget);
      expect(scrollView, findsOneWidget);

      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      var viewport = tester.getRect(scrollView);
      var titleBounds = tester.getRect(title);
      expect(titleBounds.top, greaterThanOrEqualTo(viewport.top));
      expect(titleBounds.bottom, lessThanOrEqualTo(viewport.bottom));

      await tester.ensureVisible(description);
      await tester.pumpAndSettle();
      viewport = tester.getRect(scrollView);
      final descriptionBounds = tester.getRect(description);
      expect(descriptionBounds.top, greaterThanOrEqualTo(viewport.top));
      expect(descriptionBounds.bottom, lessThanOrEqualTo(viewport.bottom));

      expect(tester.takeException(), isNull);
    },
  );
}
