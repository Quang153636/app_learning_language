import 'dart:ui' show Tristate;

import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/features/learning_environment/presentation/pages/choose_language_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

const _previewEnabled = bool.fromEnvironment(
  'LINGOLENS_ENABLE_UI_PREVIEW',
  defaultValue: false,
);

void main() {
  testWidgets('local Choose accepts JA without preview restriction', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChooseLanguagePage(
          onBack: () {},
          allowAllLanguages: true,
          onContinue: (language, goal) => selected = language,
        ),
      ),
    );
    await tester.ensureVisible(find.byKey(const ValueKey('language-JA')));
    await tester.tap(find.byKey(const ValueKey('language-JA')));
    await tester.ensureVisible(find.byType(ElevatedButton).last);
    await tester.tap(find.byType(ElevatedButton).last);
    expect(selected, 'JA');
  });

  testWidgets('local add-language preselects the requested language', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: ChooseLanguagePage(
          onBack: () {},
          onContinue: (_, _) {},
          allowAllLanguages: true,
          initialLanguageCode: 'JA',
        ),
      ),
    );
    final japanese = tester.getSemantics(
      find.byKey(const ValueKey('language-option-JA')),
    );
    expect(japanese.flagsCollection.isSelected, Tristate.isTrue);
  });

  if (_previewEnabled) {
    testWidgets('debug preview opens the choose language screen', (
      tester,
    ) async {
      await _openPreview(tester);

      expect(find.text('Bạn muốn học ngôn ngữ nào?'), findsOneWidget);
      expect(find.text('Mục tiêu mỗi ngày'), findsOneWidget);
      expect(find.text('Tiếng Anh'), findsOneWidget);
      expect(find.text('Tiếng Trung'), findsOneWidget);
      expect(find.text('Tiếng Nhật'), findsOneWidget);
      expect(find.text('Tiếng Hàn'), findsOneWidget);
    });

    testWidgets('language selection updates the selected semantics', (
      tester,
    ) async {
      await _openPreview(tester);

      final english = tester.getSemantics(
        find.byKey(const ValueKey('language-option-EN')),
      );
      expect(english.flagsCollection.isSelected, Tristate.isTrue);

      await tester.tap(find.byKey(const ValueKey('language-ZH')));
      await tester.pumpAndSettle();

      final chinese = tester.getSemantics(
        find.byKey(const ValueKey('language-option-ZH')),
      );
      expect(chinese.flagsCollection.isSelected, Tristate.isTrue);
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('language-option-EN')))
            .flagsCollection
            .isSelected,
        Tristate.isFalse,
      );
    });

    testWidgets('daily goal selection updates preview feedback', (
      tester,
    ) async {
      await _openPreview(tester);

      await tester.ensureVisible(find.byKey(const ValueKey('goal-20')));
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('goal-option-10')))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await tester.tap(find.byKey(const ValueKey('goal-20')));
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(find.byKey(const ValueKey('goal-option-20')))
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();

      expect(find.text('7 / 20 từ'), findsOneWidget);
    });

    testWidgets('back from a direct preview returns to welcome', (
      tester,
    ) async {
      await _openPreview(tester);

      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();

      expect(
        find.text('Học ngoại ngữ từ\nthế giới xung quanh'),
        findsOneWidget,
      );
    });

    testWidgets('screen scrolls at 320 by 640 with 200 percent text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await _openPreview(
        tester,
        size: const Size(320, 640),
        textScaler: const TextScaler.linear(2),
      );

      expect(find.text('Bắt đầu hành trình'), findsOneWidget);
      await tester.ensureVisible(find.text('Tiếng Hàn'));
      expect(find.text('Mục tiêu mỗi ngày'), findsOneWidget);
    });

    testWidgets('large phone viewport does not leave a gap above the CTA', (
      tester,
    ) async {
      await _openPreview(tester, size: const Size(480, 960));

      final dailyGoal = tester.getRect(find.text('20 từ/ngày'));
      final continueAction = tester.getRect(find.text('Bắt đầu hành trình'));
      expect(continueAction.top - dailyGoal.bottom, lessThanOrEqualTo(120));
    });
  } else {
    testWidgets('preview route is unavailable without explicit opt-in', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/choose-language');
      await tester.pumpAndSettle();

      expect(find.text('Học ngoại ngữ từ\nthế giới xung quanh'), findsNothing);
      expect(find.text('Bạn muốn học ngôn ngữ nào?'), findsNothing);
    });
  }
}

Future<void> _openPreview(
  WidgetTester tester, {
  Size size = const Size(360, 800),
  TextScaler textScaler = TextScaler.noScaling,
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      child: MediaQuery(
        data: MediaQueryData(textScaler: textScaler),
        child: const LingoLensApp(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
