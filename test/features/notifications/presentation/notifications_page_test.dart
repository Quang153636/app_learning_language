import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) {
    testWidgets('Notifications preview route is absent without opt-in', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/notifications/en');
      await tester.pumpAndSettle();
      expect(find.text('Đánh dấu đã đọc'), findsNothing);
    });
    return;
  }

  testWidgets('Home bell opens notifications and Back preserves EN goal', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/home/en?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Thông báo'));
    await tester.pumpAndSettle();
    expect(find.text('Đánh dấu đã đọc'), findsOneWidget);

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.text('7 / 20 từ'), findsOneWidget);
  });

  testWidgets('EN and ZH notifications show isolated preview content', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/notifications/en');
    await tester.pumpAndSettle();
    expect(
      find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'),
      findsOneWidget,
    );
    expect(
      find.text('Lan Anh đã thả tim và bình luận bài viết của bạn'),
      findsOneWidget,
    );
    router.go('/__preview/notifications/zh');
    await tester.pumpAndSettle();
    expect(
      find.text('Đến giờ ôn 5 từ vựng Tiếng Trung hôm nay'),
      findsOneWidget,
    );
    expect(find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'), findsNothing);
  });

  testWidgets('category filters show only matching notifications', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/notifications/en');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ôn tập'));
    await tester.pumpAndSettle();
    expect(
      find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'),
      findsOneWidget,
    );
    expect(
      find.text('Lan Anh đã thả tim và bình luận bài viết của bạn'),
      findsNothing,
    );

    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    expect(
      find.text('Lan Anh đã thả tim và bình luận bài viết của bạn'),
      findsOneWidget,
    );
    expect(find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'), findsNothing);
  });

  testWidgets(
    'reading a card and mark-all update unread count and empty state',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/notifications/en');
      await tester.pumpAndSettle();
      expect(find.text('Chưa đọc (3)'), findsOneWidget);

      await tester.tap(find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'));
      await tester.pumpAndSettle();
      expect(find.text('Chưa đọc (2)'), findsOneWidget);

      await tester.tap(find.text('Đánh dấu đã đọc'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chưa đọc (0)'));
      await tester.pumpAndSettle();
      expect(find.text('Không có thông báo phù hợp'), findsOneWidget);
    },
  );

  testWidgets('Community, Library and Profile bells return to their source', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    for (final source in ['community', 'library', 'profile']) {
      router.go('/__preview/$source/zh?goalEn=20&goalZh=5');
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Thông báo'));
      await tester.pumpAndSettle();
      expect(
        find.text('Đến giờ ôn 5 từ vựng Tiếng Trung hôm nay'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Quay lại'));
      await tester.pumpAndSettle();
      expect(
        router.routeInformationProvider.value.uri.path,
        '/__preview/$source/zh',
      );
    }
  });

  testWidgets('unread bell badges stay in sync and isolated by language', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/community/en');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Thông báo, có mục chưa đọc'), findsOneWidget);

    await tester.tap(find.byTooltip('Thông báo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đánh dấu đã đọc'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Thông báo, có mục chưa đọc'), findsNothing);

    router.go('/__preview/home/en');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Thông báo, có mục chưa đọc'), findsNothing);
    router.go('/__preview/home/zh');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Thông báo, có mục chưa đọc'), findsOneWidget);
  });

  testWidgets('friend request actions report pending without accepting', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/notifications/en');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chấp nhận'));
    await tester.pump();
    expect(find.textContaining('đang chờ triển khai'), findsWidgets);
    expect(
      find.text('Quốc Bảo muốn kết bạn cùng học Tiếng Anh'),
      findsOneWidget,
    );
    await tester.tap(find.text('Từ chối'));
    await tester.pump();
    expect(find.textContaining('đang chờ triển khai'), findsWidgets);
    expect(find.text('Chưa đọc (3)'), findsOneWidget);
  });

  testWidgets('notifications stay usable at 320x640 with 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/notifications/en');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('IELTS Vocab Club vừa mở thử thách 10 từ/ngày'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.takeException(), isNull);
    expect(
      find.text('IELTS Vocab Club vừa mở thử thách 10 từ/ngày'),
      findsOneWidget,
    );
  });

  testWidgets(
    'notification header does not overflow at 320x640 and 150% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(() {
        tester.binding.setSurfaceSize(null);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/notifications/en');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Đánh dấu đã đọc'), findsOneWidget);
    },
  );

  testWidgets('Dark theme and invalid language keep notifications readable', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/profile/en');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Giao diện Sáng / Tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Giao diện Sáng / Tối'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luôn dùng giao diện Tối'));
    await tester.tap(find.text('Áp dụng cho toàn bộ ứng dụng'));
    await tester.pumpAndSettle();
    router.go('/__preview/notifications/zh');
    await tester.pumpAndSettle();
    expect(
      find.text('Đến giờ ôn 5 từ vựng Tiếng Trung hôm nay'),
      findsOneWidget,
    );
    expect(
      Theme.of(tester.element(find.text('Thông báo'))).brightness,
      Brightness.dark,
    );
    expect(tester.takeException(), isNull);
    router.go('/__preview/notifications/ja');
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa có thông báo xem trước cho ngôn ngữ này.'),
      findsOneWidget,
    );
  });

  testWidgets('unread cards announce their status without relying on color', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/notifications/en');
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Chưa đọc'), findsNWidgets(3));
    await tester.tap(find.text('Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Chưa đọc'), findsNWidgets(2));
  });
}
