import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/theme/app_theme_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  for (final language in ['en', 'zh']) {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      testWidgets('$language Flashcard meaning contrast on $mode card', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
        await tester.pumpAndSettle();
        final context = tester.element(find.byType(Scaffold));
        ProviderScope.containerOf(context)
            .read(appThemeModeProvider.notifier)
            .apply(mode);
        GoRouter.of(context).go('/__preview/flashcard/$language/cup');
        await tester.pumpAndSettle();
        expectCardTextContrast(
          tester,
          find.text(language == 'zh' ? '名词' : 'Noun'),
        );
        await tester.tap(find.text('Chạm thẻ để lật xem nghĩa'));
        await tester.pumpAndSettle();

        expectCardTextContrast(tester, find.text('Cái cốc'));
      });
    }
  }
}

void expectCardTextContrast(WidgetTester tester, Finder label) {
  final foreground = tester.widget<Text>(label).style!.color!;
  final card = tester.widget<Card>(
    find.ancestor(of: label, matching: find.byType(Card)).first,
  );
  final background =
      card.color ?? Theme.of(tester.element(label)).cardTheme.color!;
  final a = foreground.computeLuminance();
  final b = background.computeLuminance();
  final ratio = (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
  expect(
    ratio,
    greaterThanOrEqualTo(4.5),
    reason: 'Rendered text contrast: $ratio',
  );
}
