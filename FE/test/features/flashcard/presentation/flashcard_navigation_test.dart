import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const previewEnabled = bool.fromEnvironment(
    'LINGOLENS_ENABLE_UI_PREVIEW',
    defaultValue: false,
  );

  if (!previewEnabled) {
    testWidgets('normal startup does not expose Flashcard preview', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      router.go('/__preview/flashcard/en/cup');
      await tester.pumpAndSettle();

      expect(find.text('Cup'), findsNothing);
      expect(find.text('Mặt trước'), findsNothing);
    });
    return;
  }

  testWidgets('Home review opens its language fixture and closes to Home', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/home/zh');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ôn ngay'));
    await tester.pumpAndSettle();

    expect(find.text('杯子'), findsOneWidget);
    expect(find.text('Tiếng Trung · ZH'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng Flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('Chào Minh!'), findsOneWidget);
  });

  testWidgets('English Vocabulary Result opens its selected EN card', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/vocabulary/en/notebook');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học ngay với Flashcard'));
    await tester.pumpAndSettle();

    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);
  });

  testWidgets('English Home review opens an EN fixture card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold))).go('/__preview/home/en');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ôn ngay'));
    await tester.pumpAndSettle();

    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsOneWidget);
  });

  testWidgets(
    'Vocabulary opens the selected EN/ZH flashcard and close returns',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      router.go('/__preview/vocabulary/zh/laptop');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Học ngay với Flashcard'));
      await tester.pumpAndSettle();

      expect(find.text('Mặt trước'), findsOneWidget);
      expect(find.text('笔记本电脑'), findsOneWidget);
      expect(find.text('Tiếng Trung · ZH'), findsOneWidget);

      await tester.tap(find.byTooltip('Đóng Flashcard'));
      await tester.pumpAndSettle();

      expect(find.text('Độ tin cậy 94%'), findsOneWidget);
    },
  );
}
