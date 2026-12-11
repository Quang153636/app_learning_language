import 'dart:ui' show Tristate;

import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const previewEnabled = bool.fromEnvironment(
    'LINGOLENS_ENABLE_UI_PREVIEW',
    defaultValue: false,
  );

  if (!previewEnabled) return;

  testWidgets('EN camera shows the Figma detection result preview', (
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

    expect(find.text('EN Tiếng Anh'), findsOneWidget);
    expect(find.text('Đã nhận diện 3 đồ vật'), findsOneWidget);
    expect(find.text('Đã chọn: 1'), findsOneWidget);
    expect(find.text('Cup (Cái cốc)'), findsOneWidget);
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('Tạo từ vựng'), findsOneWidget);
    expect(find.text('Chụp lại'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Camera AI, môi trường Tiếng Anh')),
      findsOneWidget,
    );
    semantics.dispose();
  });

  testWidgets('ZH camera keeps its language display context', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('language-ZH')));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();

    expect(find.text('ZH Tiếng Trung'), findsOneWidget);
    expect(find.text('咖啡杯'), findsOneWidget);
    expect(find.text('电脑'), findsOneWidget);
    expect(find.text('笔记本'), findsOneWidget);
    expect(find.text('Cup'), findsNothing);
  });

  testWidgets('selecting a detection updates the selected object state', (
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

    await tester.ensureVisible(find.text('Laptop').first);
    await tester.tap(find.text('Laptop').first);
    await tester.pumpAndSettle();

    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-laptop')))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-cup')))
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-box-laptop')))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-laptop')))
          .flagsCollection
          .isHidden,
      isFalse,
    );
    expect(find.text('Đã chọn: 1'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('retake preview restores its initial selected object', (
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
    await tester.ensureVisible(find.text('Laptop').first);
    await tester.tap(find.text('Laptop').first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chụp lại'));
    await tester.pumpAndSettle();

    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-cup')))
          .flagsCollection
          .isSelected,
      Tristate.isTrue,
    );
    expect(
      tester
          .getSemantics(find.byKey(const ValueKey('camera-object-laptop')))
          .flagsCollection
          .isSelected,
      Tristate.isFalse,
    );
    semantics.dispose();
  });

  testWidgets('create vocabulary shows that the result screen is pending', (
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

    expect(
      find.text('Màn hình kết quả từ vựng chưa được triển khai.'),
      findsOneWidget,
    );
  });

  testWidgets('flash control toggles its preview-only state', (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quét đồ vật ngay'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Đèn flash đang tắt'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Đèn flash đang bật'), findsOneWidget);
  });

  testWidgets(
    'camera keeps footer actions visible at compact width and 200% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: const LingoLensApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'choose language');

      await tester.tap(find.text('Bắt đầu hành trình'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'home');
      await tester.ensureVisible(find.text('Quét đồ vật ngay'));
      await tester.tap(find.text('Quét đồ vật ngay'));
      await tester.pumpAndSettle();

      final cameraError = tester.takeException();
      expect(cameraError, isNull, reason: 'camera');
      expect(find.text('Chụp lại'), findsOneWidget);
      expect(find.text('Tạo từ vựng'), findsOneWidget);
      expect(tester.getSize(find.text('Chụp lại')).height, greaterThan(0));
      expect(tester.getSize(find.text('Tạo từ vựng')).height, greaterThan(0));
    },
  );
}
