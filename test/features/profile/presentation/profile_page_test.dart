import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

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
      'Giao diện Sáng / Tối',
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
