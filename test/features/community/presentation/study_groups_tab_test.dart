import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Groups tab replaces post content and returns to Posts', (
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
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm học của tôi'), findsOneWidget);
    expect(find.text('Mới nhất'), findsNothing);
    await tester.tap(find.text('Bài viết'));
    await tester.pumpAndSettle();
    expect(find.text('Mới nhất'), findsOneWidget);
  });

  testWidgets('EN Groups shows friends and suggested groups', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocab Club'), findsOneWidget);
    expect(find.text('Lan Anh'), findsOneWidget);
    expect(find.text('Quốc Bảo'), findsOneWidget);
    expect(find.text('English Beginners'), findsOneWidget);
    expect(find.text('Speaking Practice'), findsOneWidget);
  });

  testWidgets('search filters local group and friend preview cards', (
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
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('study-groups-search')),
      'Speaking',
    );
    await tester.pumpAndSettle();
    expect(find.text('Speaking Practice'), findsOneWidget);
    expect(find.text('IELTS Vocab Club'), findsNothing);
    expect(find.text('Lan Anh'), findsNothing);
  });

  testWidgets('unmatched search explains empty preview results', (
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
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('study-groups-search')),
      'không có',
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Không tìm thấy bạn học hoặc nhóm phù hợp'),
      findsOneWidget,
    );
    expect(find.text('IELTS Vocab Club'), findsNothing);
  });

  testWidgets('group and friend actions only report pending integration', (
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
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    for (final label in [
      'Lập nhóm mới',
      'Quét mã QR',
      'Nhắn tin',
      'Kết bạn',
      'Tham gia',
    ]) {
      final action = find.text(label).first;
      await tester.ensureVisible(action);
      await tester.tap(action);
      await tester.pumpAndSettle();
      expect(find.textContaining('chờ triển khai'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
    }
    expect(find.text('IELTS Vocab Club'), findsOneWidget);
  });

  testWidgets('Groups language switch isolates cards and search query', (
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
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('study-groups-search')),
      'IELTS',
    );
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocab Club'), findsOneWidget);
    await tester.tap(find.byTooltip('Chọn môi trường cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    expect(find.text('HSK 1 Vocab Club'), findsOneWidget);
    expect(find.text('IELTS Vocab Club'), findsNothing);
    await tester.tap(find.byTooltip('Chọn môi trường cộng đồng'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();
    expect(find.text('English Beginners'), findsOneWidget);
    expect(find.text('HSK 1 Vocab Club'), findsNothing);
  });

  testWidgets('Posts filter and reactions survive Groups tab', (tester) async {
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
    final bookmark = find.byTooltip('Đánh dấu bài viết').first;
    await tester.ensureVisible(bookmark);
    await tester.tap(bookmark);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Có hình ảnh'));
    await tester.tap(find.text('Có hình ảnh'));
    await tester.ensureVisible(find.text('Nhóm học'));
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Bài viết'));
    await tester.tap(find.text('Bài viết'));
    await tester.pumpAndSettle();
    expect(find.text('47'), findsOneWidget);
    expect(find.text('Tuấn Anh'), findsNothing);
    expect(
      tester
          .widget<IconButton>(
            find.ancestor(
              of: find.byTooltip('Đánh dấu bài viết').first,
              matching: find.byType(IconButton),
            ),
          )
          .isSelected,
      isTrue,
    );
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Groups responsive $width at $scale with keyboard', (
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
        await tester.tap(find.text('Bắt đầu hành trình'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cộng đồng'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Nhóm học'));
        await tester.tap(find.text('Nhóm học'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Speaking Practice'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.enterText(
          find.byKey(const ValueKey('study-groups-search')),
          'Long query 中文 ' * 8,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Trang chủ').hitTestable(), findsOneWidget);
      });
    }
  }
}
