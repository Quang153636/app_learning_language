import 'dart:ui' show Tristate;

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
    testWidgets('normal startup does not expose Vocabulary preview', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold)));
      router.go('/__preview/vocabulary/en/cup');
      await tester.pumpAndSettle();

      expect(find.text('Cái cốc'), findsNothing);
      expect(find.text('Đã nhận diện 3 đồ vật'), findsNothing);
    });
    return;
  }

  testWidgets(
    'creating vocabulary from a selected Laptop opens its EN result',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quét đồ vật ngay'));
      await tester.pumpAndSettle();
      final laptop = find.byKey(const ValueKey('camera-object-laptop'));
      await tester.ensureVisible(laptop);
      await tester.tap(laptop);
      await tester.ensureVisible(find.text('Tạo từ vựng'));
      await tester.tap(find.text('Tạo từ vựng'));
      await tester.pumpAndSettle();

      expect(find.text('Máy tính xách tay'), findsOneWidget);
    },
  );

  testWidgets('invalid vocabulary preview input is reported explicitly', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/vocabulary/ko/cup');
    await tester.pumpAndSettle();

    expect(find.text('Dữ liệu xem trước không hợp lệ.'), findsOneWidget);
  });

  testWidgets('Cup selection resolves its own EN vocabulary data', (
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
    await tester.tap(find.text('Tạo từ vựng'));
    await tester.pumpAndSettle();

    expect(find.text('Cái cốc'), findsOneWidget);
  });

  testWidgets('Notebook selection resolves its own EN vocabulary data', (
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
    final notebook = find.byKey(const ValueKey('camera-object-notebook'));
    await tester.ensureVisible(notebook);
    await tester.tap(notebook);
    await tester.ensureVisible(find.text('Tạo từ vựng'));
    await tester.tap(find.text('Tạo từ vựng'));
    await tester.pumpAndSettle();

    expect(find.text('Quyển vở'), findsOneWidget);
  });

  testWidgets('ZH selection opens Chinese vocabulary in the active language', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-ZH')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();
    final notebook = find.byKey(const ValueKey('camera-object-notebook'));
    await tester.ensureVisible(notebook);
    await tester.tap(notebook);
    await tester.ensureVisible(find.text('Tạo từ vựng'));
    await tester.tap(find.text('Tạo từ vựng'));
    await tester.pumpAndSettle();

    expect(find.text('笔记本'), findsOneWidget);
    expect(find.text('Tiếng Trung · ZH'), findsOneWidget);
    expect(find.text('Quyển vở'), findsOneWidget);
  });

  testWidgets('back from Laptop result preserves the selection on Camera', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();
    final laptop = find.byKey(const ValueKey('camera-object-laptop'));
    await tester.ensureVisible(laptop);
    await tester.tap(laptop);
    await tester.ensureVisible(find.text('Tạo từ vựng'));
    await tester.tap(find.text('Tạo từ vựng'));
    await tester.pumpAndSettle();
    expect(find.text('Máy tính xách tay'), findsOneWidget);

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();

    expect(
      tester.getSemantics(laptop).flagsCollection.isSelected,
      Tristate.isTrue,
    );
    expect(find.text('ZH Tiếng Trung'), findsNothing);
    semantics.dispose();
  });
}
