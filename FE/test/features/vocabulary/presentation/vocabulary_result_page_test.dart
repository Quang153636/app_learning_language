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

  testWidgets('EN result renders the Figma vocabulary and example details', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/vocabulary/en/cup');
    await tester.pumpAndSettle();

    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('/kʌp/'), findsOneWidget);
    expect(find.text('Noun'), findsOneWidget);
    expect(find.text('Độ tin cậy 96%'), findsOneWidget);
    expect(find.text('"This is a cup."'), findsOneWidget);
    expect(find.text('Đây là một cái cốc.'), findsOneWidget);
  });

  testWidgets('save action reports pending integration without success', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/vocabulary/en/cup');
    await tester.pumpAndSettle();

    expect(find.text('Lưu từ vựng'), findsOneWidget);
    await tester.tap(find.text('Lưu từ vựng'));
    await tester.pump();
    expect(
      find.text('Tính năng này chưa được tích hợp trong bản xem trước.'),
      findsOneWidget,
    );
    expect(find.text('Đã lưu từ vựng'), findsNothing);
  });

  testWidgets('ZH result shows simplified Chinese and Pinyin fixture fields', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/vocabulary/zh/notebook');
    await tester.pumpAndSettle();

    expect(find.text('笔记本'), findsOneWidget);
    expect(find.text('bǐjìběn'), findsOneWidget);
    expect(find.text('名词'), findsOneWidget);
    expect(find.text('“这是我的笔记本。”'), findsOneWidget);
    expect(find.text('Đây là quyển vở của tôi.'), findsOneWidget);
    expect(find.text('Notebook'), findsNothing);
    expect(find.text('Tiếng Trung · ZH'), findsOneWidget);
  });

  testWidgets('edit reports fresh pending feedback', (tester) async {
    await pumpResult(tester);
    await expectFreshPendingFeedback(
      tester,
      find.byTooltip('Chỉnh sửa từ vựng'),
    );
  });

  testWidgets('word pronunciation reports fresh pending feedback', (
    tester,
  ) async {
    await pumpResult(tester);
    await expectFreshPendingFeedback(tester, find.byTooltip('Nghe phát âm'));
    expect(find.text('Đang phát âm'), findsNothing);
  });

  testWidgets('example audio reports fresh pending feedback', (tester) async {
    await pumpResult(tester);
    await expectFreshPendingFeedback(tester, find.text('Nghe'));
    expect(find.text('Đang phát âm'), findsNothing);
  });

  testWidgets('add to collection reports fresh pending feedback', (
    tester,
  ) async {
    await pumpResult(tester);
    await expectFreshPendingFeedback(tester, find.text('Thêm vào bộ'));
  });

  testWidgets('scan another reports fresh pending feedback', (tester) async {
    await pumpResult(tester);
    await expectFreshPendingFeedback(tester, find.text('Quét đồ vật khác'));
    expect(find.text('Đã lưu từ vựng'), findsNothing);
  });

  testWidgets('Flashcard opens the selected Cup card', (tester) async {
    await pumpResult(tester);
    final flashcard = find.text('Học ngay với Flashcard');
    await tester.ensureVisible(flashcard);
    await tester.pumpAndSettle();
    await tester.tap(flashcard);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Đóng Flashcard'), findsOneWidget);
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(
      find.text('Tính năng này chưa được tích hợp trong bản xem trước.'),
      findsNothing,
    );
  });

  testWidgets('result actions remain visible at 320x640 and 200% text', (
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
        .go('/__preview/vocabulary/en/notebook');
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Học ngay với Flashcard'), findsOneWidget);
    expect(find.text('Quét đồ vật khác'), findsOneWidget);
    await tester.ensureVisible(find.text('Quyển vở của tôi ở trên bàn.'));
    expect(tester.takeException(), isNull);
  });
}

Future<void> pumpResult(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(360, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
  await tester.pumpAndSettle();
  GoRouter.of(tester.element(find.byType(Scaffold)))
      .go('/__preview/vocabulary/en/cup');
  await tester.pumpAndSettle();
}

Future<void> expectFreshPendingFeedback(
  WidgetTester tester,
  Finder action,
) async {
  const pending = 'Tính năng này chưa được tích hợp trong bản xem trước.';
  expect(find.text(pending), findsNothing);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action);
  await tester.pumpAndSettle();
  expect(find.text(pending), findsOneWidget);
}
