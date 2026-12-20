import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('Groups opens QR join page and Close keeps Groups', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('Hoặc nhập mã mời nhóm'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng trang tham gia nhóm'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm học của tôi'), findsOneWidget);
  });

  testWidgets('manual code search finds matching EN preview group', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('group-invite-code')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      ' lingo-en-4829 ',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocabulary Club'), findsOneWidget);
    expect(find.text('LINGO-EN-4829'), findsNothing);
  });

  testWidgets('empty and unknown invite codes show distinct feedback', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('group-invite-code')), '');
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập mã mời nhóm'), findsOneWidget);
    expect(find.text('IELTS Vocabulary Club'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'INVALID',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy nhóm với mã này'), findsOneWidget);
    expect(find.text('Vui lòng nhập mã mời nhóm'), findsNothing);
  });

  testWidgets('editing invitation code clears stale group result', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocabulary Club'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'OTHER',
    );
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocabulary Club'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'Tham gia nhóm ngay'),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('join CTA reports pending without adding preview group', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('Tham gia nhóm ngay'), findsOneWidget);
    await tester.tap(find.text('Tham gia nhóm ngay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ triển khai'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng trang tham gia nhóm'));
    await tester.pumpAndSettle();
    expect(find.text('IELTS Vocabulary Club'), findsNothing);
  });

  testWidgets('QR surface is illustrative and gallery action stays pending', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'Hướng camera vào mã QR của nhóm học để xem thông tin và tham gia',
      ),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Chọn ảnh mã QR'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ triển khai'), findsOneWidget);
  });

  testWidgets('ZH invite search does not accept EN code and Close keeps ZH', (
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
    await tester.tap(find.text('Quét mã QR'));
    await tester.pumpAndSettle();
    expect(find.text('HSK 1 词汇学习群'), findsOneWidget);
    expect(find.text('IELTS Vocabulary Club'), findsNothing);
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'LINGO-EN-4829',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expect(find.text('Không tìm thấy nhóm với mã này'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('group-invite-code')),
      'LINGO-ZH-4829',
    );
    await tester.tap(find.text('Tìm'));
    await tester.pumpAndSettle();
    expect(find.text('HSK 1 词汇学习群'), findsOneWidget);
    await tester.tap(find.byTooltip('Đóng trang tham gia nhóm'));
    await tester.pumpAndSettle();
    expect(find.text('HSK 1 Vocab Club'), findsOneWidget);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Join Group responsive $width at $scale with keyboard', (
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
        await tester.ensureVisible(find.text('Quét mã QR'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Quét mã QR'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('group-invite-code')),
          'LONG-MANUAL-CODE-' * 5,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Tìm').hitTestable(), findsOneWidget);
        expect(find.text('Tham gia nhóm ngay').hitTestable(), findsOneWidget);
      });
    }
  }
}
