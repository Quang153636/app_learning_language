import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Library header omits the theme shortcut', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    expect(find.text('Từ vựng của tôi'), findsOneWidget);
    expect(find.byIcon(Icons.dark_mode_outlined), findsNothing);
    expect(find.byTooltip('Chọn ngôn ngữ học'), findsOneWidget);
    expect(find.byTooltip('Thông báo'), findsOneWidget);
  });

  testWidgets('Library header has no avatar', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    expect(find.byType(CircleAvatar), findsNothing);
  });

  testWidgets('Library switch control uses the Home chevron pill', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    final control = find.byTooltip('Chọn ngôn ngữ học');
    expect(
      find.descendant(
        of: control,
        matching: find.byIcon(Icons.keyboard_arrow_down),
      ),
      findsOneWidget,
    );
    expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
  });

  testWidgets('Library header shows title without vocabulary summary', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    expect(find.text('Từ vựng của tôi'), findsOneWidget);
    expect(find.text('Tiếng Anh · 142 từ'), findsNothing);
  });

  testWidgets('Library shows the active environment below its title', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    for (final (route, title, subtitle) in [
      ('/__preview/library/en', 'Từ vựng của tôi', 'Môi trường Tiếng Anh'),
      ('/__preview/library/zh', 'Từ vựng của tôi', 'Môi trường Tiếng Trung'),
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      final titleRect = tester.getRect(find.text(title));
      final subtitleRect = tester.getRect(find.text(subtitle));
      expect(subtitleRect.top, greaterThanOrEqualTo(titleRect.bottom));
      expect(subtitleRect.left, titleRect.left);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Library header items share one spaced row on a phone', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Từ vựng của tôi'));
    final language = tester.getRect(find.text('EN Tiếng Anh'));
    final bell = tester.getRect(find.byTooltip('Thông báo'));
    expect((title.center.dy - bell.center.dy).abs(), lessThan(16));
    expect((language.center.dy - bell.center.dy).abs(), lessThan(16));
    expect(title.left, greaterThanOrEqualTo(16));
    expect(language.left - title.right, greaterThanOrEqualTo(8));
    expect(bell.left - language.right, greaterThanOrEqualTo(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Library title stays on one line beside header controls at 360', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Từ vựng của tôi'));
    final chip = tester.getRect(find.byTooltip('Chọn ngôn ngữ học'));
    final bell = tester.getRect(find.byTooltip('Thông báo'));
    expect(
      title.height,
      lessThan(25),
      reason: 'title=$title chip=$chip bell=$bell',
    );
    expect(find.byType(CircleAvatar), findsNothing);
    expect(chip.left, greaterThan(title.right));
    expect(bell.left, greaterThanOrEqualTo(chip.right));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Library title stays readable at 320 and 200%', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.text('Từ vựng của tôi')).height,
      lessThanOrEqualTo(180),
    );
    expect(find.byTooltip('Thông báo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home learning tab opens EN vocabulary library', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    expect(find.text('Từ vựng của tôi'), findsOneWidget);
    expect(find.text('Cup'), findsOneWidget);
  });

  testWidgets('library search matches word and Vietnamese meaning', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('library-search')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('library-search')),
      'máy tính',
    );
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Cup'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('library-search')),
      'không có',
    );
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy từ vựng'), findsOneWidget);
  });

  testWidgets('review and learned filters show matching preview words', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(ChoiceChip, 'Cần ôn (12)'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Cần ôn (12)'));
    await tester.pumpAndSettle();
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('Laptop'), findsNothing);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Đã thuộc (98)'));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Cup'), findsNothing);
  });

  testWidgets('Community learning tab opens matching ZH library', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/zh');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    expect(find.text('杯子'), findsOneWidget);
    expect(find.text('Cup'), findsNothing);
  });

  testWidgets('ZH library flashcard opens ZH session', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/zh');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('杯子'), findsWidgets);
    expect(find.text('Cup'), findsNothing);
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('Library Home tab keeps preview daily goal', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/home/en?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trang chủ'));
    await tester.pumpAndSettle();
    expect(find.text('7 / 20 từ'), findsOneWidget);
  });

  testWidgets('Library Home tab returns Home after entering from Community', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Học tập'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trang chủ'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5 từ'), findsOneWidget);
  });

  testWidgets('Library language selector switches isolated preview words', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/library/en');
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chọn ngôn ngữ học'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZH Tiếng Trung').last);
    await tester.pumpAndSettle();
    expect(find.text('杯子'), findsOneWidget);
    expect(find.text('Cup'), findsNothing);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Library responsive $width at $scale with keyboard', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() {
          tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
        await tester.pumpAndSettle();
        GoRouter.of(tester.element(find.byType(Scaffold)))
            .go('/__preview/library/zh');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('library-search')),
          '杯子',
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        addTearDown(() => tester.view.viewInsets = FakeViewPadding.zero);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('杯子'), findsWidgets);
      });
    }
  }
}
