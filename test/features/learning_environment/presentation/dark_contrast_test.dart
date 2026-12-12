import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/theme/app_theme_mode.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  for (final mode in [ThemeMode.light, ThemeMode.dark]) {
    testWidgets('Choose Language recommendation stays readable in $mode', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      ProviderScope.containerOf(tester.element(find.byType(Scaffold)))
          .read(appThemeModeProvider.notifier)
          .apply(mode);
      await tester.pumpAndSettle();

      final label = find.text('Khuyên dùng');
      final foreground = tester.widget<Text>(label).style!.color!;
      final card = tester.widget<Card>(
        find.ancestor(of: label, matching: find.byType(Card)).first,
      );
      final background =
          card.color ?? Theme.of(tester.element(label)).cardTheme.color!;
      final a = foreground.computeLuminance();
      final b = background.computeLuminance();
      final ratio =
          (a > b ? a + 0.05 : b + 0.05) / (a > b ? b + 0.05 : a + 0.05);
      expect(
        ratio,
        greaterThanOrEqualTo(4.5),
        reason: 'Rendered text contrast: $ratio',
      );
    });
  }
}
