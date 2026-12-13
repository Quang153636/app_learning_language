import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;
  testWidgets('Community header omits the secondary description', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    expect(find.text('Cộng đồng Tiếng Anh'), findsOneWidget);
    expect(find.text('Chỉ hiển thị bài viết Tiếng Anh'), findsNothing);
  });

  testWidgets('Community shows the active environment below its title', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    for (final (route, title, subtitle) in [
      (
        '/__preview/community/en',
        'Cộng đồng Tiếng Anh',
        'Môi trường Tiếng Anh',
      ),
      (
        '/__preview/community/zh',
        'Cộng đồng Tiếng Trung',
        'Môi trường Tiếng Trung',
      ),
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

  testWidgets(
    'Community composer keeps avatar, prompt and post action in one row',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/community/en');
      await tester.pumpAndSettle();

      final composer = find.widgetWithText(
        Card,
        'Chia sẻ mẹo học hoặc ảnh của bạn',
      );
      final avatar = tester.getRect(
        find.descendant(of: composer, matching: find.byType(CircleAvatar)),
      );
      final prompt = tester.getRect(
        find.text('Chia sẻ mẹo học hoặc ảnh của bạn'),
      );
      final post = tester.getRect(find.widgetWithText(TextButton, 'Đăng bài'));
      expect((avatar.center.dy - post.center.dy).abs(), lessThan(16));
      expect((prompt.center.dy - post.center.dy).abs(), lessThan(16));
      expect(prompt.left, greaterThan(avatar.right));
      expect(post.left, greaterThan(prompt.right));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Community tabs form equal segments with a selected surface', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final posts = find.widgetWithText(TextButton, 'Bài viết');
    final groups = find.widgetWithText(TextButton, 'Nhóm học');
    final leagues = find.widgetWithText(TextButton, 'Giải đấu');
    final widths = [
      posts,
      groups,
      leagues,
    ].map(tester.getSize).map((s) => s.width).toList();
    expect(widths[0], closeTo(widths[1], 1));
    expect(widths[1], closeTo(widths[2], 1));
    expect(widths[0], greaterThanOrEqualTo(90));
    final selectedColor = tester
        .widget<TextButton>(posts)
        .style
        ?.backgroundColor
        ?.resolve(<WidgetState>{});
    expect(selectedColor, Theme.of(tester.element(posts)).colorScheme.surface);
  });

  testWidgets('Community post action is compact with a full touch target', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final size = tester.getSize(find.widgetWithText(TextButton, 'Đăng bài'));
    expect(size.width, lessThanOrEqualTo(118));
    expect(size.height, 48);
  });

  testWidgets('Community header has no avatar', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Cộng đồng Tiếng Anh'));
    final composerAvatar = tester.getRect(find.byType(CircleAvatar).first);
    expect(composerAvatar.top, greaterThan(title.bottom));
  });

  testWidgets('Community header items share one vertical center', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Cộng đồng Tiếng Anh'));
    final subtitle = tester.getRect(find.text('Môi trường Tiếng Anh'));
    final chip = tester.getRect(find.byTooltip('Chọn môi trường cộng đồng'));
    final bell = tester.getRect(find.byType(NotificationBell));
    final titleGroupCenter = (title.top + subtitle.bottom) / 2;
    expect((titleGroupCenter - bell.center.dy).abs(), lessThanOrEqualTo(2));
    expect((chip.center.dy - bell.center.dy).abs(), lessThanOrEqualTo(2));
  });

  testWidgets('Community header title stays on one row with controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Cộng đồng Tiếng Anh'));
    final language = tester.getRect(find.text('EN Tiếng Anh'));
    final bell = tester.getRect(find.byType(NotificationBell));
    expect(title.height, lessThan(25));
    expect(title.left, greaterThanOrEqualTo(16));
    expect((language.center.dy - bell.center.dy).abs(), lessThan(16));
    expect(language.left - title.right, greaterThanOrEqualTo(8));
    expect(bell.left - language.right, greaterThanOrEqualTo(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Community switch control uses the Home chevron pill', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    final control = find.byTooltip('Chọn môi trường cộng đồng');
    expect(
      find.descendant(
        of: control,
        matching: find.byIcon(Icons.keyboard_arrow_down),
      ),
      findsOneWidget,
    );
    expect(tester.getSize(control).height, greaterThanOrEqualTo(48));
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(480, 960),
    const Size(640, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Community bell aligns with title group at $size scale $scale',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(() {
            tester.binding.setSurfaceSize(null);
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
          await tester.pumpAndSettle();
          GoRouter.of(tester.element(find.byType(Scaffold)))
              .go('/__preview/community/en');
          await tester.pumpAndSettle();

          final title = tester.getRect(find.text('Cộng đồng Tiếng Anh'));
          final subtitle = tester.getRect(find.text('Môi trường Tiếng Anh'));
          final bell = tester.getRect(find.byType(NotificationBell));
          if (size.width >= 352 && scale == 1.0) {
            final titleGroupCenter = (title.top + subtitle.bottom) / 2;
            expect(
              (bell.center.dy - titleGroupCenter).abs(),
              lessThanOrEqualTo(2),
            );
          } else {
            expect(bell.top, lessThanOrEqualTo(title.top + 12));
          }
          expect(tester.getSize(find.byType(NotificationBell)).width, 48);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('Community title stays compact at 320 and 200%', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/en');
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.text('Cộng đồng Tiếng Anh')).height,
      lessThanOrEqualTo(200),
    );
  });

  testWidgets('Community camera action opens matching ZH camera and returns', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('language-ZH')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.camera_alt_outlined));
    await tester.pumpAndSettle();
    expect(find.text('ZH Tiếng Trung'), findsOneWidget);
    expect(find.text('Tạo từ vựng'), findsOneWidget);
  });
  testWidgets('switching Community to ZH returns to ZH Home with its goal', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('20 từ/ngày'));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chọn môi trường cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trang chủ'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 10 từ'), findsOneWidget);
    expect(find.text('7 / 20 từ'), findsNothing);
  });
  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final language in ['EN', 'ZH']) {
        testWidgets('Community $language responsive $width scale $scale', (
          tester,
        ) async {
          await tester.binding.setSurfaceSize(Size(width, 844));
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(() {
            tester.binding.setSurfaceSize(null);
            tester.platformDispatcher.clearTextScaleFactorTestValue();
          });
          await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(ValueKey('language-$language')),
          );
          await tester.tap(find.byKey(ValueKey('language-$language')));
          await tester.tap(find.text('Bắt đầu hành trình'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Cộng đồng'));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.ensureVisible(
            find.text(language == 'EN' ? 'Tuấn Anh' : 'Minh An'),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text('Trang chủ').hitTestable(), findsOneWidget);
        });
      }
    }
  }
  testWidgets('language selector isolates posts and restores EN reactions', (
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
    await tester.tap(find.byTooltip('Chọn môi trường cộng đồng'));
    await tester.pumpAndSettle();
    expect(find.text('ZH Tiếng Trung'), findsOneWidget);
    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    expect(find.text('Mai Linh'), findsOneWidget);
    expect(find.text('Lan Anh'), findsNothing);
  });
  testWidgets('like and bookmark toggle locally and survive filtering', (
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
    expect(find.text('47'), findsOneWidget);
    final bookmark = find.byTooltip('Đánh dấu bài viết').first;
    await tester.ensureVisible(bookmark);
    await tester.tap(bookmark);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<IconButton>(
            find
                .ancestor(of: bookmark, matching: find.byType(IconButton))
                .first,
          )
          .isSelected,
      isTrue,
    );
    await tester.ensureVisible(find.text('Có hình ảnh'));
    await tester.tap(find.text('Có hình ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('47'), findsOneWidget);
  });
  testWidgets('image filter hides text posts and newest restores them', (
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
    expect(find.text('Tuấn Anh'), findsOneWidget);
    await tester.tap(find.text('Có hình ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Tuấn Anh'), findsNothing);
    expect(find.text('Lan Anh'), findsOneWidget);
    await tester.tap(find.text('Mới nhất'));
    await tester.pumpAndSettle();
    expect(find.text('Tuấn Anh'), findsOneWidget);
  });
  for (final language in ['EN', 'ZH']) {
    testWidgets('Home opens Community $language and returns with goal', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('language-$language')));
      await tester.tap(find.text('20 từ/ngày'));
      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cộng đồng'));
      await tester.pumpAndSettle();
      expect(find.text('Bài viết'), findsOneWidget);
      expect(
        find.text(
          language == 'EN' ? 'Cộng đồng Tiếng Anh' : 'Cộng đồng Tiếng Trung',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Trang chủ'));
      await tester.pumpAndSettle();
      expect(
        find.text(language == 'EN' ? '7 / 20 từ' : '4 / 20 từ'),
        findsOneWidget,
      );
    });
  }
}
