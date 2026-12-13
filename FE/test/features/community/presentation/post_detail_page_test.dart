import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('post title opens matching EN detail and back keeps feed', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.tap(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Bình luận'), findsOneWidget);
    expect(find.text('Lan Anh'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('Mới nhất'), findsOneWidget);
  });

  testWidgets('feed comment action opens detail and back keeps image filter', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Có hình ảnh'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('6'));
    await tester.tap(find.text('6'));
    await tester.pumpAndSettle();
    expect(find.text('Bình luận'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(
      find.text('Bộ từ vựng góc làm việc (Cup, Laptop, Notebook)'),
      findsNothing,
    );
  });

  testWidgets('feed and detail share like and bookmark preview state', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('48'));
    await tester.tap(find.text('48'));
    await tester.pumpAndSettle();
    final feedBookmark = find.byTooltip('Đánh dấu bài viết').first;
    await tester.ensureVisible(feedBookmark);
    await tester.tap(feedBookmark);
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.tap(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.pumpAndSettle();
    expect(find.text('47 thích'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Đánh dấu bài viết'),
              matching: find.byType(IconButton),
            ),
          )
          .isSelected,
      isTrue,
    );
    await tester.tap(find.text('47 thích'));
    await tester.tap(find.byTooltip('Đánh dấu bài viết'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('48'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Đánh dấu bài viết').first,
              matching: find.byType(IconButton),
            ),
          )
          .isSelected,
      isFalse,
    );
  });

  testWidgets('EN detail renders post image and preview comments', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.tap(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Mình cũng áp dụng cách này'), findsOneWidget);
    expect(find.text('Tuấn Anh'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('comment like and reply selection stay local to detail', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.tap(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thích (5)'), findsOneWidget);
    await tester.ensureVisible(find.text('Thích (5)'));
    await tester.tap(find.text('Thích (5)'));
    await tester.pumpAndSettle();
    expect(find.text('Thích (6)'), findsOneWidget);
    await tester.tap(find.text('Trả lời').first);
    await tester.pumpAndSettle();
    expect(find.text('Đang trả lời Minh'), findsOneWidget);
  });

  testWidgets('comment draft and report only show pending integration', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.tap(
      find.text('Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng'),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('comment-input')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('comment-input')),
      'Bản nháp bình luận',
    );
    tester.testTextInput.hide();
    await tester.tap(find.byTooltip('Gửi bình luận'));
    await tester.pumpAndSettle();
    expect(find.textContaining('chờ triển khai'), findsOneWidget);
    expect(find.text('Bản nháp bình luận'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.byTooltip('Báo cáo bài viết'));
    await tester.pumpAndSettle();
    expect(find.textContaining('chờ triển khai'), findsOneWidget);
  });

  testWidgets('invalid post ID and language show no unrelated post', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/community/post/zh/en-tip');
    await tester.pumpAndSettle();
    expect(find.text('Bài viết không tồn tại trong preview'), findsOneWidget);
    expect(find.text('Lan Anh'), findsNothing);
    router.go('/__preview/community/post/ja/zh-tip');
    await tester.pumpAndSettle();
    expect(find.text('Bài viết không tồn tại trong preview'), findsOneWidget);
  });

  testWidgets('ZH detail uses only ZH post and comments', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/post/zh/zh-tip');
    await tester.pumpAndSettle();
    expect(find.text('Ghi nhớ 杯子 và 笔记本 bằng hình ảnh'), findsOneWidget);
    expect(find.textContaining('Pinyin'), findsWidgets);
    expect(find.text('Lan Anh'), findsNothing);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('detail responsive $width at $scale with keyboard', (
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
            .go('/__preview/community/post/en/en-tip');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('comment-input')),
          'Nội dung dài bằng tiếng Việt và 中文. ' * 8,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byTooltip('Gửi bình luận').hitTestable(), findsOneWidget);
      });
    }
  }
}
