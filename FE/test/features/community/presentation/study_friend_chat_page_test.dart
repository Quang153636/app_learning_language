import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  if (!const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')) return;

  testWidgets('EN friend message opens chat and Back keeps Groups', (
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
    await tester.ensureVisible(find.text('Nhắn tin').first);
    await tester.tap(find.text('Nhắn tin').first);
    await tester.pumpAndSettle();
    expect(find.text('Thẻ từ vựng chia sẻ'), findsOneWidget);
    await tester.tap(find.byTooltip('Quay lại nhóm học'));
    await tester.pumpAndSettle();
    expect(find.text('Nhóm học của tôi'), findsOneWidget);
  });

  testWidgets('Back keeps Groups search and active language', (tester) async {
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
      'Lan Anh',
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Nhắn tin'));
    await tester.tap(find.text('Nhắn tin'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Quay lại nhóm học'));
    await tester.pumpAndSettle();
    expect(find.text('Lan Anh'), findsWidgets);
    expect(find.text('Hà My'), findsNothing);
    expect(find.text('EN Tiếng Anh'), findsOneWidget);
  });

  testWidgets('friend and language routes isolate conversation fixtures', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/community/chat/en/lan-anh');
    await tester.pumpAndSettle();
    expect(find.textContaining('IELTS Vocab Club'), findsOneWidget);
    expect(find.text('Cup · Cái cốc'), findsOneWidget);
    router.go('/__preview/community/chat/en/ha-my');
    await tester.pumpAndSettle();
    expect(find.text('Hà My'), findsOneWidget);
    expect(find.textContaining('IELTS Vocab Club'), findsNothing);
    router.go('/__preview/community/chat/zh/mai-linh');
    await tester.pumpAndSettle();
    expect(find.text('Mai Linh'), findsOneWidget);
    expect(find.text('杯子 · Cái cốc'), findsOneWidget);
    expect(find.text('Cup · Cái cốc'), findsNothing);
  });

  testWidgets('invalid friend or language has explicit preview state', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final router = GoRouter.of(tester.element(find.byType(Scaffold)));
    router.go('/__preview/community/chat/en/unknown');
    await tester.pumpAndSettle();
    expect(find.text('Bạn học không tồn tại trong preview'), findsOneWidget);
    expect(find.text('Lan Anh'), findsNothing);
    router.go('/__preview/community/chat/ja/lan-anh');
    await tester.pumpAndSettle();
    expect(find.text('Bạn học không tồn tại trong preview'), findsOneWidget);
  });

  testWidgets('composer keeps draft and send/attach only report pending', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold)))
        .go('/__preview/community/chat/en/lan-anh');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('chat-draft')), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('chat-draft')),
      'Từ mới hôm nay',
    );
    await tester.tap(find.byTooltip('Gửi tin nhắn'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ triển khai'), findsOneWidget);
    expect(find.text('Từ mới hôm nay'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Đính kèm từ vựng').hitTestable(), findsOneWidget);
    await tester.tap(find.byTooltip('Đính kèm từ vựng'));
    await tester.pumpAndSettle();
    expect(find.textContaining('đang chờ triển khai'), findsOneWidget);
  });

  for (final width in [320.0, 390.0, 480.0]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('Chat responsive $width at $scale with keyboard', (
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
        GoRouter.of(tester.element(find.byType(Scaffold)))
            .go('/__preview/community/chat/en/lan-anh');
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('chat-draft')),
          'Lời nhắn dài bằng Tiếng Việt và 中文 ' * 9,
        );
        tester.view.viewInsets = const FakeViewPadding(bottom: 280);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byTooltip('Gửi tin nhắn').hitTestable(), findsOneWidget);
        await tester.ensureVisible(find.text('Thẻ từ vựng chia sẻ'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
