import 'package:app_learning_language/app/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  const previewEnabled = bool.fromEnvironment(
    'LINGOLENS_ENABLE_UI_PREVIEW',
    defaultValue: false,
  );

  if (!previewEnabled) {
    testWidgets('normal startup does not expose the environment switcher', (
      tester,
    ) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      expect(find.text('Môi trường học tập'), findsNothing);
    });
    return;
  }

  testWidgets('EN Home opens the switcher with its active preview data', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();

    expect(find.text('Môi trường học tập'), findsOneWidget);
    expect(find.text('ĐANG HOẠT ĐỘNG'), findsOneWidget);
    expect(find.text('Tiếng Anh'), findsOneWidget);
    expect(find.text('142 từ · 2,180 XP · Chuỗi 7 ngày'), findsOneWidget);
    expect(find.text('NGÔN NGỮ KHÁC'), findsOneWidget);
  });

  testWidgets('confirming ZH from the switcher updates Home to ZH data', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyển sang Tiếng Trung'));
    await tester.pumpAndSettle();

    expect(find.text('Học Hán tự qua hình ảnh'), findsOneWidget);
    expect(find.text('640'), findsOneWidget);
    expect(find.text('38 từ'), findsOneWidget);
    expect(find.text('2,180'), findsNothing);
    expect(find.text('Học từ vựng qua hình ảnh'), findsNothing);
  });

  testWidgets('confirming EN from the ZH switcher updates Home to EN data', (
    tester,
  ) async {
    await _openHome(tester, languageCode: 'ZH');
    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyển sang Tiếng Anh'));
    await tester.pumpAndSettle();

    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
    expect(find.text('2,180'), findsOneWidget);
    expect(find.text('640'), findsNothing);
    expect(find.text('Học Hán tự qua hình ảnh'), findsNothing);
  });

  testWidgets('closing the switcher leaves the active Home unchanged', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Đóng'));
    await tester.pumpAndSettle();

    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
    expect(find.text('2,180'), findsOneWidget);
    expect(find.text('Học Hán tự qua hình ảnh'), findsNothing);
  });

  testWidgets('system back closes the switcher without changing Home', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('Học từ vựng qua hình ảnh'), findsOneWidget);
    expect(find.text('2,180'), findsOneWidget);
    expect(find.text('Học Hán tự qua hình ảnh'), findsNothing);
  });

  testWidgets('switching away and back preserves each preview goal', (
    tester,
  ) async {
    await _openHome(tester, dailyGoalWords: 20);
    expect(find.text('7 / 20 từ'), findsOneWidget);

    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyển sang Tiếng Trung'));
    await tester.pumpAndSettle();
    expect(find.text('4 / 10 từ'), findsOneWidget);

    await tester.tap(find.text('ZH Tiếng Trung'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chuyển sang Tiếng Anh'));
    await tester.pumpAndSettle();

    expect(find.text('7 / 20 từ'), findsOneWidget);
    expect(find.text('4 / 10 từ'), findsNothing);
  });

  testWidgets('unstarted JA and KO show feedback without changing Home', (
    tester,
  ) async {
    await _openHome(tester);
    await tester.tap(find.text('EN Tiếng Anh'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Tiếng Nhật · 日本語'));
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa thể thêm môi trường JA trong bản xem trước.'),
      findsOneWidget,
    );
    expect(find.text('Môi trường học tập'), findsOneWidget);

    await tester.tap(find.text('Tiếng Hàn · 한국어'));
    await tester.pumpAndSettle();
    expect(
      find.text('Chưa thể thêm môi trường KO trong bản xem trước.'),
      findsOneWidget,
    );
    expect(find.text('Môi trường học tập'), findsOneWidget);
  });

  testWidgets('switcher remains usable at 320x640 and 200% text', (
    tester,
  ) async {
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

    await tester.ensureVisible(find.text('Bắt đầu hành trình'));
    await tester.tap(find.text('Bắt đầu hành trình'));
    await tester.pumpAndSettle();
    final environmentChip = find.text('EN Tiếng Anh');
    await tester.ensureVisible(environmentChip);
    await tester.tap(environmentChip);
    await tester.pumpAndSettle();

    expect(find.text('Môi trường học tập'), findsOneWidget);
    expect(find.text('Chuyển sang Tiếng Trung'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

Future<void> _openHome(
  WidgetTester tester, {
  String languageCode = 'EN',
  int dailyGoalWords = 10,
}) async {
  await tester.binding.setSurfaceSize(const Size(360, 800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
  await tester.pumpAndSettle();

  if (languageCode == 'ZH') {
    await tester.tap(find.byKey(const ValueKey('language-ZH')));
  }
  if (dailyGoalWords != 10) {
    await tester.ensureVisible(find.byKey(ValueKey('goal-$dailyGoalWords')));
    await tester.tap(find.byKey(ValueKey('goal-$dailyGoalWords')));
  }
  await tester.tap(find.text('Bắt đầu hành trình'));
  await tester.pumpAndSettle();
}
