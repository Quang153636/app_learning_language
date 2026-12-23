import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/auth/domain/registration_repository.dart';
import 'package:app_learning_language/features/auth/presentation/pages/register_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('local I01 waits for separate human Terms and Privacy actions', (
    tester,
  ) async {
    final repository = _FakeRegistrationRepository();
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: RegisterPage(
          onBack: () {},
          onLogin: () {},
          localRepository: repository,
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-name')),
      'D10 Synthetic',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'd10@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'SyntheticPassphrase2026!',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirmation')),
      'SyntheticPassphrase2026!',
    );
    await tester.ensureVisible(find.text('Đăng ký tài khoản'));
    await tester.tap(find.text('Đăng ký tài khoản'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);

    await tester.tap(find.byKey(const ValueKey('register-policy-link')));
    await tester.pumpAndSettle();
    expect(find.textContaining('local-test-terms-2026-12-21-v2'), findsWidgets);
    expect(
      find.textContaining('năm ký tự đầu của mã băm SHA-1'),
      findsOneWidget,
    );
    await tester.tap(find.text('Tôi đồng ý Điều khoản'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('local-test-privacy-2026-12-21-v2'),
      findsWidgets,
    );
    await tester.tap(find.text('Hủy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Đăng ký tài khoản'));
    await tester.pumpAndSettle();
    expect(repository.calls, isEmpty);
  });

  testWidgets(
    'human consent and OTP complete registration without auto sign-in',
    (tester) async {
      final repository = _FakeRegistrationRepository();
      var loginOpened = false;
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('vi'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: RegisterPage(
            onBack: () {},
            onLogin: () => loginOpened = true,
            localRepository: repository,
          ),
        ),
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-name')),
        'D10 Synthetic',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-email')),
        'd10@example.test',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-password')),
        'SyntheticPassphrase2026!',
      );
      await tester.enterText(
        find.byKey(const ValueKey('register-confirmation')),
        'SyntheticPassphrase2026!',
      );
      await tester.ensureVisible(
        find.byKey(const ValueKey('register-policy-link')),
      );
      await tester.tap(find.byKey(const ValueKey('register-policy-link')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tôi đồng ý Điều khoản'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tôi đã đọc Thông báo'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Đăng ký tài khoản'));
      await tester.tap(find.text('Đăng ký tài khoản'));
      await tester.pumpAndSettle();
      expect(repository.calls, ['I01', 'I03']);
      expect(find.text('Xác minh email local'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey('d10-otp-input')),
        '000000',
      );
      await tester.tap(find.text('Xác minh và hoàn tất'));
      await tester.pumpAndSettle();
      expect(repository.calls, ['I01', 'I03', 'I04']);
      expect(find.textContaining('Mã OTP sai'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('d10-otp-input')),
        '123456',
      );
      await tester.tap(find.text('Xác minh và hoàn tất'));
      await tester.pumpAndSettle();
      expect(repository.calls, ['I01', 'I03', 'I04', 'I04', 'I05']);
      expect(loginOpened, isTrue);
    },
  );

  testWidgets('failed I01 clears human policy actions before a new attempt', (
    tester,
  ) async {
    final repository = _FakeRegistrationRepository()
      ..startError = const BackendApiException(
        kind: BackendFailureKind.invalidRequest,
        code: 'PASSWORD_POLICY',
      );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: RegisterPage(
          onBack: () {},
          onLogin: () {},
          localRepository: repository,
        ),
      ),
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-name')),
      'D10 Synthetic',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-email')),
      'd10@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-password')),
      'SyntheticPassphrase2026!',
    );
    await tester.enterText(
      find.byKey(const ValueKey('register-confirmation')),
      'SyntheticPassphrase2026!',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey('register-policy-link')),
    );
    await tester.tap(find.byKey(const ValueKey('register-policy-link')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tôi đồng ý Điều khoản'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tôi đã đọc Thông báo'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Đăng ký tài khoản'));
    await tester.tap(find.text('Đăng ký tài khoản'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['I01']);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);
    expect(find.textContaining('Cần đọc và xác nhận'), findsOneWidget);
  });
}

class _FakeRegistrationRepository implements RegistrationRepository {
  final calls = <String>[];
  BackendApiException? startError;
  @override
  Future<RegistrationAttempt> start({
    required String email,
    required String displayName,
    required String password,
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    calls.add('I01');
    if (startError != null) throw startError!;
    return RegistrationAttempt(
      attemptId: '11111111-1111-4111-8111-111111111111',
      flowSecret: 'a' * 64,
    );
  }

  @override
  Future<void> requestOtp(RegistrationAttempt attempt) async {
    calls.add('I03');
  }

  @override
  Future<void> verifyOtp(RegistrationAttempt attempt, String code) async {
    calls.add('I04');
    if (code != '123456') {
      throw const BackendApiException(
        kind: BackendFailureKind.invalidRequest,
        code: 'OTP_INVALID_OR_EXPIRED',
      );
    }
  }

  @override
  Future<String> complete(
    RegistrationAttempt attempt, {
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    calls.add('I05');
    return '22222222-2222-4222-8222-222222222222';
  }
}
