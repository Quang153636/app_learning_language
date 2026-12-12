import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;
  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Create Post responsive $width at $scale with keyboard', (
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
        await tester.ensureVisible(find.text('Đăng bài'));
        await tester.tap(find.text('Đăng bài'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('post-content')),
          'Một nội dung dài bằng tiếng Việt và 中文. ' * 12,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Đăng bài viết').hitTestable(), findsOneWidget);
      });
    }
  }
  testWidgets('both submit actions report pending and keep draft', (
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
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('post-title')),
      'Bản nháp',
    );
    tester.testTextInput.hide();
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    expect(find.textContaining('chờ triển khai'), findsOneWidget);
    expect(find.text('Bản nháp'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng bài viết'));
    await tester.pumpAndSettle();
    expect(find.text('Bản nháp'), findsOneWidget);
    expect(find.textContaining('chờ triển khai'), findsOneWidget);
  });
  testWidgets('preview attachment can be removed and added up to four', (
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
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh đính kèm (1/4)'), findsOneWidget);
    await tester.ensureVisible(find.text('Xóa ảnh'));
    await tester.tap(find.text('Xóa ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh đính kèm (0/4)'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(find.text('Thêm ảnh'));
      await tester.tap(find.text('Thêm ảnh'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Ảnh đính kèm (4/4)'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(4));
  });
  testWidgets('camera control reports pending without adding an attachment', (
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
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Chụp ảnh'));
    await tester.tap(find.text('Chụp ảnh'));
    await tester.pumpAndSettle();
    expect(find.text('Ảnh đính kèm (1/4)'), findsOneWidget);
    expect(find.textContaining('chờ triển khai'), findsOneWidget);
  });
  testWidgets('topic changes and entered text remains editable', (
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
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Luyện phát âm'));
    await tester.enterText(
      find.byKey(const ValueKey('post-title')),
      'Bài viết thử',
    );
    await tester.enterText(
      find.byKey(const ValueKey('post-content')),
      'Nội dung thử',
    );
    await tester.pumpAndSettle();
    expect(find.text('Bài viết thử'), findsOneWidget);
    expect(find.text('Nội dung thử'), findsOneWidget);
    expect(
      tester
          .widget<ChoiceChip>(
            find.ancestor(
              of: find.text('Luyện phát âm'),
              matching: find.byType(ChoiceChip),
            ),
          )
          .selected,
      isTrue,
    );
  });
  testWidgets('create post opens from ZH feed and close preserves feed state', (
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
    await tester.tap(find.text('Có hình ảnh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    expect(find.text('Tạo bài viết'), findsOneWidget);
    expect(find.textContaining('Cộng đồng Tiếng Trung'), findsWidgets);
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text('Mai Linh'), findsOneWidget);
    expect(find.text('Minh An'), findsNothing);
  });
  testWidgets('closing Create Post keeps feed reactions', (tester) async {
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
    await tester.ensureVisible(find.text('Đăng bài'));
    await tester.tap(find.text('Đăng bài'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();
    expect(find.text('47'), findsOneWidget);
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
  });
}
