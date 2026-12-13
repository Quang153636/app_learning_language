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

  testWidgets('create vocabulary opens the selected Cup result', (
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
    expect(find.text('NGHĨA TIẾNG VIỆT'), findsOneWidget);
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

  testWidgets(
    'detection boxes keep their image-relative positions at phone widths',
    (tester) async {
      for (final viewport in const [Size(320, 640), Size(480, 960)]) {
        await tester.binding.setSurfaceSize(viewport);
        await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
        await tester.pumpAndSettle();

        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        router.go('/__preview/camera/en');
        await tester.pumpAndSettle();

        final image = find.byWidgetPredicate(
          (widget) =>
              widget is Image &&
              widget.semanticLabel == 'Ảnh minh họa kết quả nhận diện vật thể',
        );
        final imageRect = tester.getRect(image);
        const expectedBoxes = {
          'cup': (.05, .56, .34, .29),
          'laptop': (.32, .04, .65, .47),
          'notebook': (.50, .58, .45, .35),
        };

        for (final entry in expectedBoxes.entries) {
          final box = tester.getRect(
            find.byKey(ValueKey('camera-object-box-${entry.key}')),
          );
          final (left, top, width, height) = entry.value;
          expect(
            box.left,
            closeTo(imageRect.left + imageRect.width * left, .5),
          );
          expect(box.top, closeTo(imageRect.top + imageRect.height * top, .5));
          expect(box.width, closeTo(imageRect.width * width, .5));
          expect(box.height, closeTo(imageRect.height * height, .5));
        }
        expect(tester.takeException(), isNull, reason: 'camera at $viewport');
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));
    },
  );
}
