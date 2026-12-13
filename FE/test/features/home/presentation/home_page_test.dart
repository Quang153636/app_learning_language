import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:flutter/rendering.dart';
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
    testWidgets('normal startup remains on Welcome without Home preview', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      expect(
        find.text('Học ngoại ngữ từ\nthế giới xung quanh'),
        findsOneWidget,
      );
      expect(find.text('Học từ vựng qua hình ảnh'), findsNothing);
    });
    return;
  }

  testWidgets(
    'environment switch shares size and sits near bell on four headers',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      final sizes = <Size>[];
      final gaps = <double>[];
      for (final route in [
        '/__preview/home/en',
        '/__preview/library/en',
        '/__preview/community/en',
        '/__preview/profile/en',
      ]) {
        router.go(route);
        await tester.pumpAndSettle();
        sizes.add(tester.getSize(find.byType(AppEnvironmentSwitchChip)));
        final chip = tester.getRect(find.byType(AppEnvironmentSwitchChip));
        final bell = tester.getRect(find.byType(NotificationBell));
        gaps.add(bell.left - chip.right);
      }

      expect(sizes.map((size) => size.width), everyElement(108));
      expect(sizes.map((size) => size.height), everyElement(48));
      expect(gaps, everyElement(0));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('continuing with English opens the EN home preview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
    expect(find.text('2,180'), findsOneWidget);
    expect(find.text('7 / 10 từ'), findsOneWidget);
    expect(find.text('Ôn tập Flashcard'), findsOneWidget);
  });

  testWidgets('choosing Chinese opens the ZH home variant with isolated data', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-ZH')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    expect(find.text('Học Hán tự qua hình ảnh'), findsOneWidget);
    expect(find.text('640'), findsOneWidget);
    expect(find.text('4 / 10 từ'), findsOneWidget);
    expect(find.text('38 từ'), findsOneWidget);
    expect(find.text('杯子'), findsOneWidget);
    expect(find.text('杯子 · bēizi'), findsOneWidget);
    expect(find.text('2,180'), findsNothing);
    expect(find.text('IELTS Vocab Club'), findsNothing);
  });

  testWidgets('selected daily goal is carried into the Home preview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const ValueKey('goal-20')));
    await tester.tap(find.byKey(const ValueKey('goal-20')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    expect(find.text('7 / 20 từ'), findsOneWidget);
  });

  testWidgets('Japanese selection reports that its Home preview is pending', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-JA')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    expect(
      find.text('Bản xem trước Trang chủ cho JA chưa được triển khai.'),
      findsOneWidget,
    );
    expect(find.text('Bạn muốn học ngôn ngữ nào?'), findsOneWidget);
  });

  testWidgets('Korean selection reports that its Home preview is pending', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-KO')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    expect(
      find.text('Bản xem trước Trang chủ cho KO chưa được triển khai.'),
      findsOneWidget,
    );
    expect(find.text('Bạn muốn học ngôn ngữ nào?'), findsOneWidget);
  });

  testWidgets('camera action opens the matching Camera preview', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();

    expect(find.text('EN Tiếng Anh'), findsOneWidget);
    expect(find.text('Đã nhận diện 3 đồ vật'), findsOneWidget);
    expect(find.text('Học từ vựng qua hình ảnh'), findsNothing);
  });

  testWidgets('review action opens Flashcard and returns to Home', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Ôn tập Flashcard'));
    await tester.tap(find.text('Ôn ngay'));
    await tester.pumpAndSettle();

    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsOneWidget);

    await tester.tap(find.byTooltip('Đóng Flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
  });

  testWidgets('daily goal progress exposes a localized semantic summary', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();

    final progress = find.byKey(const ValueKey('daily-goal-progress'));
    await tester.ensureVisible(find.text('Mục tiêu hôm nay'));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(progress).label,
      contains('Hôm nay đã học 7 trên mục tiêu 10 từ'),
    );
    semantics.dispose();
  });

  testWidgets('ZH review term and Pinyin remain readable at 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const LingoLensApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/__preview/home/zh');
    await tester.pumpAndSettle();

    final review = find.text('杯子 · bēizi');
    expect(review, findsOneWidget);
    expect(
      tester.renderObject<RenderParagraph>(review).didExceedMaxLines,
      isFalse,
    );
  });

  testWidgets('community card content remains readable at 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const LingoLensApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/__preview/home/en');
    await tester.pumpAndSettle();

    for (final label in ['IELTS Vocab Club', 'Nhóm Tiếng Anh của bạn']) {
      final text = find.text(label);
      expect(text, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        isFalse,
        reason: label,
      );
    }
  });

  testWidgets('bottom navigation labels remain readable at 200%', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        child: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: const LingoLensApp(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold).first))
        .go('/__preview/home/en');
    await tester.pumpAndSettle();

    for (final label in ['Trang chủ', 'Học tập', 'Cộng đồng', 'Cá nhân']) {
      final text = find.text(label).last;
      expect(text, findsOneWidget);
      expect(
        tester.renderObject<RenderParagraph>(text).didExceedMaxLines,
        isFalse,
        reason: label,
      );
    }
  });

  for (final languageCode in ['EN', 'ZH']) {
    testWidgets('$languageCode Home scrolls at 320×640 with 200% text', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const LingoLensApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (languageCode == 'ZH') {
        await tester.ensureVisible(find.byKey(const ValueKey('language-ZH')));
        await tester.tap(find.byKey(const ValueKey('language-ZH')));
      }
      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();

      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.text('Trang chủ'), findsOneWidget);
    });
  }
}
