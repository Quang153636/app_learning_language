import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;
  testWidgets(
    'Learning, Community and Profile header titles share a font size',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(Scaffold)));

      final sizes = <double?>[];
      for (final (route, title) in [
        ('/__preview/library/en', 'Từ vựng của tôi'),
        ('/__preview/community/en', 'Cộng đồng Tiếng Anh'),
        ('/__preview/profile/en', 'Hồ sơ cá nhân'),
      ]) {
        router.go(route);
        await tester.pumpAndSettle();
        sizes.add(tester.widget<Text>(find.text(title)).style?.fontSize);
      }
      expect(sizes, [16, 16, 16]);
    },
  );

  testWidgets('Profile header omits the global account subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Tài khoản toàn cầu'), findsNothing);
  });

  testWidgets('Profile shows the active environment below its title', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    for (final (route, subtitle) in [
      ('/__preview/profile/en', 'Môi trường Tiếng Anh'),
      ('/__preview/profile/zh', 'Môi trường Tiếng Trung'),
    ]) {
      router.go(route);
      await tester.pumpAndSettle();
      final titleRect = tester.getRect(find.text('Hồ sơ cá nhân'));
      final subtitleRect = tester.getRect(find.text(subtitle));
      expect(subtitleRect.top, greaterThanOrEqualTo(titleRect.bottom));
      expect(subtitleRect.left, titleRect.left);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Profile header has no avatar beside its title', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Hồ sơ cá nhân'));
    final firstAvatar = tester.getRect(find.byType(CircleAvatar).first);
    expect(firstAvatar.top, greaterThan(title.bottom));
    expect(find.text('EN Tiếng Anh'), findsOneWidget);
    expect(find.byType(NotificationBell), findsOneWidget);
  });

  testWidgets('Profile header keeps its three items on one row', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Hồ sơ cá nhân'));
    final subtitle = tester.getRect(find.text('Môi trường Tiếng Anh'));
    final language = tester.getRect(find.text('EN Tiếng Anh'));
    final bell = tester.getRect(find.byType(NotificationBell));
    final titleGroupCenter = (title.top + subtitle.bottom) / 2;
    expect((titleGroupCenter - bell.center.dy).abs(), lessThan(4));
    expect((language.center.dy - bell.center.dy).abs(), lessThan(4));
    expect(language.left - title.right, greaterThanOrEqualTo(8));
    expect(bell.left - language.right, greaterThanOrEqualTo(8));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Profile header controls share one vertical center', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    final title = tester.getRect(find.text('Hồ sơ cá nhân'));
    final subtitle = tester.getRect(find.text('Môi trường Tiếng Anh'));
    final switchButton = tester.getRect(find.byTooltip('Chọn ngôn ngữ học'));
    final bell = tester.getRect(find.byType(NotificationBell));
    final titleGroupCenter = (title.top + subtitle.bottom) / 2;
    expect((titleGroupCenter - bell.center.dy).abs(), lessThanOrEqualTo(2));
    expect(
      (switchButton.center.dy - bell.center.dy).abs(),
      lessThanOrEqualTo(2),
    );
  });

  testWidgets('Profile header omits theme shortcut but keeps settings entry', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.byTooltip('Giao diện Sáng / Tối'), findsNothing);
    expect(find.text('Giao diện Sáng / Tối'), findsOneWidget);
    expect(find.byTooltip('Thông báo'), findsOneWidget);
  });

  testWidgets('Profile switch control uses the Home chevron pill', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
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

  testWidgets('Profile header selector still opens switch environment', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Chọn ngôn ngữ học'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZH Tiếng Trung').last);
    await tester.pumpAndSettle();
    expect(find.text('Môi trường học tập'), findsOneWidget);
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(480, 960),
    const Size(640, 360),
  ]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'Profile bell aligns with title group at $size scale $scale',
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
              .go('/__preview/profile/en');
          await tester.pumpAndSettle();

          final title = tester.getRect(find.text('Hồ sơ cá nhân'));
          final subtitle = tester.getRect(find.text('Môi trường Tiếng Anh'));
          final bell = tester.getRect(find.byType(NotificationBell));
          if (size.width >= 320 && scale == 1.0) {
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

  testWidgets('Profile title stays compact at 320 and 200%', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.text('Hồ sơ cá nhân')).height,
      lessThanOrEqualTo(120),
    );
  });

  testWidgets('Home profile tab opens EN profile preview', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/home/en?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('Nguyễn Minh'), findsOneWidget);
  });

  testWidgets('Community and Library profile tabs open matching ZH profile', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/community/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
    expect(find.text('ZH Tiếng Trung'), findsOneWidget);
    router.go('/__preview/library/zh?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cá nhân'));
    await tester.pumpAndSettle();
    expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
  });

  testWidgets('Profile switches EN to ZH and preserves both preview goals', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en?goalEn=20&goalZh=5');
    await tester.pumpAndSettle();
    expect(find.text('142 từ · 2,180 XP · Chuỗi 7 ngày'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile-environment-zh')));
    await tester.pumpAndSettle();
    expect(find.text('Môi trường học tập'), findsOneWidget);
    await tester.tap(find.text('Chuyển sang Tiếng Trung'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 5 từ'), findsOneWidget);
  });

  testWidgets('Profile account and menu actions only report pending', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/profile/en');
    await tester.pumpAndSettle();
    for (final label in [
      'Chỉnh sửa hồ sơ',
      'Thêm ngôn ngữ',
      'Bài viết cộng đồng của tôi',
      'Nhóm học & Bạn bè của tôi',
      'Cài đặt & Bảo mật tài khoản',
      'Đăng xuất',
    ]) {
      expect(find.text(label), findsOneWidget);
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pump();
      expect(find.textContaining('đang chờ triển khai'), findsWidgets);
      await tester.pump(const Duration(seconds: 5));
    }
    expect(find.text('Nguyễn Minh'), findsOneWidget);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Profile responsive $width at $scale', (tester) async {
        await tester.binding.setSurfaceSize(Size(width, 640));
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(() {
          tester.binding.setSurfaceSize(null);
          tester.platformDispatcher.clearTextScaleFactorTestValue();
        });
        await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
        await tester.pumpAndSettle();
        GoRouter.of(tester.element(find.byType(Scaffold)))
            .go('/__preview/profile/zh');
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.ensureVisible(find.text('Đăng xuất'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Đăng xuất').hitTestable(), findsOneWidget);
      });
    }
  }
}
