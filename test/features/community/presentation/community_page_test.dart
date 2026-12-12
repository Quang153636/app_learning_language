import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;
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
