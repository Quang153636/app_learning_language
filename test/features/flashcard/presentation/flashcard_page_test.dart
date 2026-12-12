import 'dart:ui' show Tristate;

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

  if (!previewEnabled) return;

  testWidgets('tapping the ZH card reveals meaning and example', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/zh/cup');
    await tester.pumpAndSettle();

    expect(find.text('杯子'), findsOneWidget);
    await tester.tap(find.text('Chạm thẻ để lật xem nghĩa'));
    await tester.pumpAndSettle();

    expect(find.text('Mặt sau'), findsOneWidget);
    expect(find.text('Cái cốc'), findsOneWidget);
    expect(find.text('“这是一个杯子。”'), findsOneWidget);
    expect(find.text('Đây là một cái cốc.'), findsOneWidget);
  });

  testWidgets('an unknown object does not fall back to a different card', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/zh/unknown');
    await tester.pumpAndSettle();

    expect(find.text('Dữ liệu xem trước không hợp lệ.'), findsOneWidget);
    expect(find.text('杯子'), findsNothing);
  });

  testWidgets('an unsupported language is not displayed as English', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/ko/cup');
    await tester.pumpAndSettle();

    expect(find.text('Dữ liệu xem trước không hợp lệ.'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsNothing);
  });

  testWidgets('next and previous change card and keep progress in bounds', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/en/laptop');
    await tester.pumpAndSettle();

    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);
    await tester.tap(find.text('Thẻ tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.text('Thẻ tiếp'));
    await tester.pumpAndSettle();
    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('3 / 3'), findsOneWidget);

    await tester.tap(find.text('Thẻ trước'));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('2 / 3'), findsOneWidget);

    await tester.tap(find.text('Thẻ trước'));
    await tester.pumpAndSettle();
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    await tester.tap(find.text('Thẻ trước'));
    await tester.pumpAndSettle();
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
  });

  testWidgets('rating marks this card locally without advancing the session', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/en/cup');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã nhớ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đã nhớ'));
    await tester.pumpAndSettle();

    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('flashcard-rating-remembered')),
          )
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );

    await tester.tap(find.text('Chưa nhớ'));
    await tester.pumpAndSettle();
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('flashcard-rating-forgot')))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(
            find.byKey(const ValueKey('flashcard-rating-remembered')),
          )
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );
    semantics.dispose();
  });

  testWidgets(
    'audio action reports pending integration without fake playback',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/flashcard/en/cup');
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Nghe phát âm'));
      await tester.pump();

      expect(
        find.text('Âm thanh phát âm chưa được tích hợp trong bản xem trước.'),
        findsOneWidget,
      );
      expect(find.text('Đang phát âm'), findsNothing);
    },
  );

  testWidgets('card controls remain usable at 200% text on compact width', (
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

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/en/notebook');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('Chưa nhớ'), findsOneWidget);
    expect(find.text('Đã nhớ'), findsOneWidget);
    expect(find.text('Thẻ trước'), findsOneWidget);
    expect(find.text('Thẻ tiếp'), findsOneWidget);
  });

  testWidgets(
    'flashcard layout fits compact, standard and large phone widths',
    (tester) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(Scaffold)));

      for (final viewport in const [
        Size(320, 640),
        Size(360, 800),
        Size(412, 915),
        Size(480, 960),
      ]) {
        await tester.binding.setSurfaceSize(viewport);
        router.go('/__preview/flashcard/en/cup');
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$viewport');
        expect(find.text('Cup'), findsOneWidget, reason: '$viewport');
        expect(find.text('Đã nhớ'), findsOneWidget, reason: '$viewport');
        expect(find.text('Thẻ tiếp'), findsOneWidget, reason: '$viewport');
      }
    },
  );

  testWidgets('long ZH card back remains scrollable at 200% text', (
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

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/flashcard/zh/laptop');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Chạm thẻ để lật xem nghĩa'));
    await tester.tap(find.text('Chạm thẻ để lật xem nghĩa'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Máy tính xách tay'), findsOneWidget);
    expect(find.text('“我的笔记本电脑在桌子上。”'), findsOneWidget);
    expect(find.text('Máy tính xách tay của tôi ở trên bàn.'), findsOneWidget);
    expect(find.text('Đã nhớ'), findsOneWidget);
  });

  testWidgets('Flashcard controls fit across phone sizes and text scales', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final viewport in const [
      Size(320, 640),
      Size(360, 800),
      Size(480, 960),
    ]) {
      for (final scale in const [1.25, 1.5, 2.0]) {
        await tester.binding.setSurfaceSize(viewport);
        await tester.pumpWidget(
          ProviderScope(
            child: MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(scale)),
              child: const LingoLensApp(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        GoRouter.of(tester.element(find.byType(Scaffold)))
            .go('/__preview/flashcard/zh/laptop');
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull, reason: '$viewport @ $scale');
        expect(find.text('笔记本电脑'), findsOneWidget);
        expect(find.text('Chưa nhớ'), findsOneWidget);
        expect(find.text('Đã nhớ'), findsOneWidget);
      }
    }
  });
}
