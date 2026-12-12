import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Groups opens create page and Back preserves Groups tab', (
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
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Lập nhóm học mới'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại cộng đồng'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm học của tôi'), findsOneWidget);
    expect(find.text('IELTS Vocab Club'), findsOneWidget);
  });

  testWidgets('Create Group form accepts edited name and goal', (tester) async {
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
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Ngôn ngữ nhóm: Tiếng Anh'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('group-name')),
      'Nhóm học mới',
    );
    await tester.enterText(
      find.byKey(const ValueKey('group-goal')),
      'Học đều mỗi ngày',
    );
    expect(find.text('Nhóm học mới'), findsOneWidget);
    expect(find.text('Học đều mỗi ngày'), findsOneWidget);
  });

  testWidgets('Create Group chooses one topic at a time', (tester) async {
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
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Từ vựng hằng ngày'), findsOneWidget);
    await tester.tap(find.text('IELTS'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'IELTS'))
          .selected,
      isTrue,
    );
    expect(
      tester
          .widget<ChoiceChip>(
            find.widgetWithText(ChoiceChip, 'Từ vựng hằng ngày'),
          )
          .selected,
      isFalse,
    );
  });

  testWidgets('Create Group shows language-specific preview invitation', (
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
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Mã QR mời vào nhóm'), findsOneWidget);
    expect(find.text('LINGO-EN-4829'), findsOneWidget);
    expect(find.text('LINGO-ZH-4829'), findsNothing);
  });

  testWidgets('Create and share CTA reports pending without creating a group', (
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
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tạo nhóm & Chia sẻ mã QR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ triển khai'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại cộng đồng'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm Ôn Từ Vựng Giao Tiếp EN'), findsNothing);
  });

  testWidgets('ZH group preview stays isolated and Back keeps ZH Groups', (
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
    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Nhóm học'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lập nhóm mới'));
    await tester.pumpAndSettle();
    expect(find.text('Ngôn ngữ nhóm: Tiếng Trung'), findsOneWidget);
    expect(find.text('HSK'), findsOneWidget);
    expect(find.text('IELTS'), findsNothing);
    expect(find.text('LINGO-ZH-4829'), findsOneWidget);
    expect(find.text('LINGO-EN-4829'), findsNothing);
    await tester.tap(find.byTooltip('Quay lại cộng đồng'));
    await tester.pumpAndSettle();
    expect(find.text('HSK 1 Vocab Club'), findsOneWidget);
    expect(find.text('IELTS Vocab Club'), findsNothing);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Create Group responsive $width at $scale with keyboard', (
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
        await tester.tap(find.text('Lập nhóm mới'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('group-goal')),
          'Mục tiêu học tập rất dài ' * 12,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.text('Tạo nhóm & Chia sẻ mã QR').hitTestable(),
          findsOneWidget,
        );
        await tester.ensureVisible(find.text('Mã QR mời vào nhóm'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
