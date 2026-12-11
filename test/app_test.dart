import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/router/app_router.dart';
import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/features/onboarding/presentation/pages/welcome_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('app starts on the welcome screen', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    expect(find.text('Học ngoại ngữ từ\nthế giới xung quanh'), findsOneWidget);
  });

  testWidgets('starting from welcome opens the register screen', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('Tạo tài khoản'), findsOneWidget);
    expect(find.text('Đăng ký LingoLens AI'), findsOneWidget);
  });

  testWidgets('register presents the designed fields with hidden passwords', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    expect(find.text('Họ và tên'), findsOneWidget);
    expect(find.text('Địa chỉ email'), findsOneWidget);
    expect(find.text('Mật khẩu'), findsOneWidget);
    expect(find.text('Xác nhận mật khẩu'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    for (final key in [
      const ValueKey('register-password'),
      const ValueKey('register-confirmation'),
    ]) {
      final field = find.byKey(key);
      final editable = find.descendant(
        of: field,
        matching: find.byType(EditableText),
      );
      expect(tester.widget<EditableText>(editable).obscureText, isTrue);
    }
  });

  testWidgets('register back action returns to welcome', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();

    expect(find.text('Tạo tài khoản'), findsNothing);
    expect(find.text('Đăng ký LingoLens AI'), findsNothing);
    expect(find.text('Bắt đầu học'), findsOneWidget);
  });

  testWidgets('register back action returns to welcome when opened directly', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.byType(Scaffold))).go('/register');
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Quay lại'));
    await tester.pumpAndSettle();

    expect(find.text('Bắt đầu học'), findsOneWidget);
  });

  testWidgets('empty register submission reports required fields and consent', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final submitButton = find.text('Đăng ký tài khoản');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập họ và tên.'), findsOneWidget);
    expect(find.text('Vui lòng nhập địa chỉ email.'), findsOneWidget);
    expect(find.text('Vui lòng nhập mật khẩu.'), findsOneWidget);
    expect(find.text('Vui lòng xác nhận mật khẩu.'), findsOneWidget);
    expect(find.text('Vui lòng xác nhận đồng ý để tiếp tục.'), findsOneWidget);
  });

  testWidgets('invalid email and confirmation mismatch are field errors', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('register-name')), 'Linh');
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'linh@',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'secret',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirmation')),
      'different',
    );
    final submitButton = find.text('Đăng ký tài khoản');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(find.text('Vui lòng nhập địa chỉ email hợp lệ.'), findsOneWidget);
    expect(find.text('Mật khẩu xác nhận chưa khớp.'), findsOneWidget);
  });

  testWidgets('password visibility can change without losing entered text', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final passwordField = find.byKey(const ValueKey('register-password'));
    await tester.enterText(passwordField, 'my-password');
    final editablePassword = find.descendant(
      of: passwordField,
      matching: find.byType(EditableText),
    );
    expect(tester.widget<EditableText>(editablePassword).obscureText, isTrue);
    await tester.tap(find.byTooltip('Hiện mật khẩu').first);
    await tester.pumpAndSettle();

    expect(tester.widget<EditableText>(editablePassword).obscureText, isFalse);
    expect(find.text('my-password'), findsOneWidget);
  });

  testWidgets('next keyboard action moves focus to the email field', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final nameField = find.byKey(const ValueKey('register-name'));
    final emailField = find.byKey(const ValueKey('register-email'));
    await tester.ensureVisible(nameField);
    await tester.tap(nameField);
    await tester.showKeyboard(nameField);
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final emailEditable = find.descendant(
      of: emailField,
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(emailEditable).focusNode.hasFocus,
      isTrue,
    );
  });

  testWidgets('valid submission only reports pending authentication', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('register-name')), 'Linh');
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'linh@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'a',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirmation')),
      'a',
    );
    await tester.tap(find.byType(Checkbox));
    final submitButton = find.text('Đăng ký tài khoản');
    await tester.ensureVisible(submitButton);
    await tester.tap(submitButton);
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Đăng ký chưa được tích hợp. Thông tin chưa được gửi hoặc lưu.',
      ),
      findsOneWidget,
    );
    expect(find.text('Đăng ký LingoLens AI'), findsOneWidget);
  });

  testWidgets('Google registration reports its missing integration', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final googleButton = find.text('Đăng ký bằng Google');
    await tester.ensureVisible(googleButton);
    await tester.tap(googleButton);
    await tester.pumpAndSettle();
    expect(
      find.text('Đăng ký bằng Google chưa được tích hợp.'),
      findsOneWidget,
    );
  });

  testWidgets('policy text explains that destinations are not linked', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final policyText = find.byWidgetPredicate(
      (widget) =>
          widget is Semantics &&
          widget.properties.label ==
              'Xem trạng thái Điều khoản sử dụng và Chính sách bảo mật',
    );
    await tester.ensureVisible(policyText);
    await tester.tap(policyText);
    await tester.pumpAndSettle();
    expect(
      find.text('Điều khoản sử dụng và Chính sách bảo mật chưa được liên kết.'),
      findsOneWidget,
    );
  });

  testWidgets('register login action reports its missing destination', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();
    final startButton = find.text('Bắt đầu học');
    await tester.ensureVisible(startButton);
    await tester.tap(startButton);
    await tester.pumpAndSettle();

    final loginButton = find.ancestor(
      of: find.text('Đăng nhập ngay'),
      matching: find.byType(TextButton),
    );
    await tester.ensureVisible(loginButton);
    await tester.tap(loginButton);
    await tester.pumpAndSettle();
    expect(
      find.text('Màn hình đăng nhập sẽ có trong giai đoạn tiếp theo.'),
      findsOneWidget,
    );
  });

  testWidgets('register remains scrollable at compact width and large text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: RegisterPage(onBack: () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final submitButton = find.text('Đăng ký tài khoản');
    final scrollView = find.byType(SingleChildScrollView);
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();

    final viewport = tester.getRect(scrollView);
    final buttonBounds = tester.getRect(submitButton);
    expect(buttonBounds.top, greaterThanOrEqualTo(viewport.top));
    expect(buttonBounds.bottom, lessThanOrEqualTo(viewport.bottom));

    await tester.tap(submitButton);
    await tester.pumpAndSettle();
    expect(find.text('Vui lòng nhập họ và tên.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('welcome shows its brand, language choices and entry actions', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    expect(find.text('LingoLens AI'), findsOneWidget);
    expect(find.text('4 ngôn ngữ'), findsOneWidget);
    expect(find.text('Tiếng Anh · EN'), findsOneWidget);
    expect(find.text('Tiếng Trung · ZH'), findsOneWidget);
    expect(find.text('Tiếng Nhật · JA'), findsOneWidget);
    expect(find.text('Tiếng Hàn · KO'), findsOneWidget);
    expect(find.text('Bắt đầu học'), findsOneWidget);
    expect(find.text('Đã có tài khoản? Đăng nhập'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Minh họa quét đồ vật bằng điện thoại'),
      findsOneWidget,
    );
  });

  testWidgets(
    'login action explains that authentication is not in this stage',
    (tester) async {
      await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
      await tester.pumpAndSettle();

      final loginButton = find.text('Đã có tài khoản? Đăng nhập');
      await tester.ensureVisible(loginButton);
      await tester.tap(loginButton);
      await tester.pumpAndSettle();

      expect(
        find.text('Màn hình đăng nhập sẽ có trong giai đoạn tiếp theo.'),
        findsOneWidget,
      );
      expect(
        find.text('Học ngoại ngữ từ\nthế giới xung quanh'),
        findsOneWidget,
      );
    },
  );

  testWidgets('app uses the Vietnamese UI locale', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LingoLensApp()));
    await tester.pumpAndSettle();

    expect(find.text('Học ngoại ngữ từ\nthế giới xung quanh'), findsOneWidget);
    expect(
      Localizations.localeOf(tester.element(find.byType(Scaffold)))
          .languageCode,
      'vi',
    );
  });

  testWidgets(
    'app router can be overridden and navigates to an injected route',
    (tester) async {
      final testRouter = GoRouter(
        initialLocation: '/test-route',
        routes: [
          GoRoute(
            path: '/test-route',
            builder: (context, state) =>
                const Scaffold(body: Center(child: Text('Test route reached'))),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appRouterProvider.overrideWith((ref) {
              ref.onDispose(testRouter.dispose);
              return testRouter;
            }),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Test route reached'), findsOneWidget);
    },
  );

  test('theme uses the approved global brand and canvas tokens', () {
    expect(AppTheme.light.colorScheme.primary, AppColors.primary);
    expect(AppTheme.light.scaffoldBackgroundColor, AppColors.canvas);
    expect(AppTheme.light.colorScheme.surface, AppColors.surface);
    expect(AppSpacing.section, 24);
  });

  testWidgets(
    'welcome content remains scrollable on a compact viewport with large text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 480));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          theme: AppTheme.light,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: WelcomePage(onStartLearning: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final title = find.text('Học ngoại ngữ từ\nthế giới xung quanh');
      final description = find.textContaining('Chụp ảnh đồ vật quen thuộc');
      final startButton = find.text('Bắt đầu học');
      final scrollView = find.byType(SingleChildScrollView);

      expect(title, findsOneWidget);
      expect(description, findsOneWidget);
      expect(startButton, findsOneWidget);
      expect(scrollView, findsOneWidget);

      await tester.ensureVisible(title);
      await tester.pumpAndSettle();
      var viewport = tester.getRect(scrollView);
      var titleBounds = tester.getRect(title);
      expect(titleBounds.bottom, greaterThan(viewport.top));
      expect(titleBounds.top, lessThan(viewport.bottom));

      await tester.ensureVisible(startButton);
      await tester.pumpAndSettle();
      viewport = tester.getRect(scrollView);
      final buttonBounds = tester.getRect(startButton);
      expect(buttonBounds.top, greaterThanOrEqualTo(viewport.top));
      expect(buttonBounds.bottom, lessThanOrEqualTo(viewport.bottom));

      expect(tester.takeException(), isNull);
    },
  );
}
