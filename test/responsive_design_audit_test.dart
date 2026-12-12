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

  testWidgets(
    'all implemented screens expose their primary action across phone widths',
    (tester) async {
      const viewports = [
        Size(320, 640),
        Size(360, 640),
        Size(360, 800),
        Size(390, 844),
        Size(412, 915),
        Size(430, 932),
        Size(480, 960),
        Size(640, 360), // Landscape, supported by Android and iOS settings.
      ];
      const screens = [
        ('Welcome', '/', 'Bắt đầu học'),
        ('Register', '/register', 'Đăng ký tài khoản'),
        ('Login', '/login', 'Đăng nhập'),
        (
          'Choose Language and Daily Goal',
          '/__preview/choose-language',
          'Bắt đầu hành trình',
        ),
        ('Home EN', '/__preview/home/en', 'Quét đồ vật ngay'),
        ('Home ZH', '/__preview/home/zh', 'Quét đồ vật ngay'),
        (
          'Switch EN to ZH',
          '/__preview/switch-language/en',
          'Chuyển sang Tiếng Trung',
        ),
        (
          'Switch ZH to EN',
          '/__preview/switch-language/zh',
          'Chuyển sang Tiếng Anh',
        ),
        ('Camera EN', '/__preview/camera/en', 'Tạo từ vựng'),
        ('Camera ZH', '/__preview/camera/zh', 'Tạo từ vựng'),
        (
          'Vocabulary EN',
          '/__preview/vocabulary/en/notebook',
          'Học ngay với Flashcard',
        ),
        (
          'Vocabulary ZH',
          '/__preview/vocabulary/zh/notebook',
          'Học ngay với Flashcard',
        ),
      ];

      for (final viewport in viewports) {
        await tester.binding.setSurfaceSize(viewport);
        await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
        await tester.pumpAndSettle();

        final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
        for (final (screen, route, action) in screens) {
          router.go(route);
          await tester.pumpAndSettle();

          final actionFinder = find.text(action).last;
          expect(actionFinder, findsOneWidget, reason: '$screen at $viewport');
          await tester.ensureVisible(actionFinder);
          expect(
            tester.getRect(actionFinder).overlaps(Offset.zero & viewport),
            isTrue,
            reason: '$screen primary action should be reachable at $viewport',
          );
          expect(
            tester.takeException(),
            isNull,
            reason: '$screen at $viewport',
          );
        }
      }

      addTearDown(() => tester.binding.setSurfaceSize(null));
    },
  );

  testWidgets('all implemented screens remain usable with large text', (
    tester,
  ) async {
    const cases = [
      (Size(320, 640), 1.25),
      (Size(320, 640), 1.5),
      (Size(320, 640), 2.0),
      (Size(360, 640), 1.5),
      (Size(390, 844), 1.5),
      (Size(390, 844), 2.0),
      (Size(640, 360), 1.5),
      (Size(640, 360), 2.0),
    ];
    const screens = [
      ('Welcome', '/', 'Bắt đầu học'),
      ('Register', '/register', 'Đăng ký tài khoản'),
      ('Login', '/login', 'Đăng nhập'),
      (
        'Choose Language and Daily Goal',
        '/__preview/choose-language',
        'Bắt đầu hành trình',
      ),
      ('Home EN', '/__preview/home/en', 'Quét đồ vật ngay'),
      ('Home ZH', '/__preview/home/zh', 'Quét đồ vật ngay'),
      (
        'Switch EN to ZH',
        '/__preview/switch-language/en',
        'Chuyển sang Tiếng Trung',
      ),
      (
        'Switch ZH to EN',
        '/__preview/switch-language/zh',
        'Chuyển sang Tiếng Anh',
      ),
      ('Camera EN', '/__preview/camera/en', 'Tạo từ vựng'),
      ('Camera ZH', '/__preview/camera/zh', 'Tạo từ vựng'),
      (
        'Vocabulary EN',
        '/__preview/vocabulary/en/notebook',
        'Học ngay với Flashcard',
      ),
      (
        'Vocabulary ZH',
        '/__preview/vocabulary/zh/notebook',
        'Học ngay với Flashcard',
      ),
    ];

    for (final (viewport, scale) in cases) {
      await tester.binding.setSurfaceSize(viewport);
      await tester.pumpWidget(
        ProviderScope(
          child: MediaQuery(
            data: MediaQueryData(
              size: viewport,
              textScaler: TextScaler.linear(scale),
            ),
            child: const LingoLensApp(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      for (final (screen, route, action) in screens) {
        router.go(route);
        await tester.pumpAndSettle();

        final actionFinder = find.text(action).last;
        expect(
          actionFinder,
          findsOneWidget,
          reason: '$screen at $viewport, $scale×',
        );
        await tester.ensureVisible(actionFinder);
        expect(
          tester.getRect(actionFinder).overlaps(Offset.zero & viewport),
          isTrue,
          reason:
              '$screen primary action should be reachable at $viewport, $scale×',
        );
        expect(
          tester.takeException(),
          isNull,
          reason: '$screen at $viewport, $scale×',
        );
      }
    }

    addTearDown(() => tester.binding.setSurfaceSize(null));
  });

  testWidgets('focused auth fields stay reachable above the keyboard inset', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(() {
      tester.binding.setSurfaceSize(null);
      tester.view.resetViewInsets();
    });

    for (final (route, key, value) in [
      ('/login', 'login-password', 'safe-login-password'),
      ('/register', 'register-confirmation', 'safe-register-password'),
    ]) {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();
      final router = GoRouter.of(tester.element(find.byType(Scaffold).first));
      router.go(route);
      await tester.pumpAndSettle();

      final field = find.byKey(ValueKey(key));
      await tester.tap(field);
      await tester.enterText(field, value);
      await tester.ensureVisible(field);
      await tester.pumpAndSettle();

      final editable = tester.widget<TextField>(
        find.descendant(of: field, matching: find.byType(TextField)),
      );
      expect(editable.focusNode?.hasFocus, isTrue, reason: route);
      expect(editable.controller?.text, value, reason: route);
      expect(
        tester.getRect(field).bottom,
        lessThanOrEqualTo(340),
        reason: '$route focused field should be above the keyboard',
      );
      expect(tester.takeException(), isNull, reason: route);
    }
  });
}
