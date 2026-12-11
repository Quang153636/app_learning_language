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

  if (!previewEnabled) {
    testWidgets('normal startup does not expose the Camera preview', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      expect(
        find.text('Học ngoại ngữ từ\nthế giới xung quanh'),
        findsOneWidget,
      );
      GoRouter.of(tester.element(find.byType(Scaffold)))
          .go('/__preview/camera/en');
      await tester.pumpAndSettle();

      expect(find.byTooltip('Đóng camera'), findsNothing);
    });
    return;
  }

  testWidgets('Home EN camera action opens the EN camera preview route', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();

    expect(find.text('EN Tiếng Anh'), findsOneWidget);
  });

  testWidgets('camera close returns to the same EN Home', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Đóng camera'));
    await tester.pumpAndSettle();

    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
    expect(find.text('2,180'), findsOneWidget);
  });

  testWidgets('ZH camera returns to its Home and preserves its goal', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-ZH')));
    await tester.ensureVisible(find.byKey(const ValueKey('goal-20')));
    await tester.tap(find.byKey(const ValueKey('goal-20')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 20 từ'), findsOneWidget);

    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();
    expect(find.text('ZH Tiếng Trung'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng camera'));
    await tester.pumpAndSettle();

    expect(find.text('Học Hán tự qua hình ảnh'), findsOneWidget);
    expect(find.text('4 / 20 từ'), findsOneWidget);
  });
}
