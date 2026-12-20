import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('local Login submits I10 and keeps Preview fixtures separate', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final store = _Store();
    final repo = _Repository();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localIdentityRuntimeProvider.overrideWithValue(true),
          sessionStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(repo),
        ],
        child: MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: LoginPage(onBack: () {}, onRegister: () {}),
        ),
      ),
    );

    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'learner@example.test',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'sample password',
    );
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.text('Đăng nhập').last);
    await tester.tap(find.text('Đăng nhập').last);
    await tester.pumpAndSettle();

    expect(repo.rememberMe, isFalse);
    expect(store.token, 'a' * 64);
    expect(find.textContaining('chưa được tích hợp'), findsNothing);
  });
}

final class _Store implements SessionStore {
  String? token;
  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async => token = value;
  @override
  Future<void> clearToken() async => token = null;
}

final class _Repository implements AuthRepository {
  bool? rememberMe;
  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    this.rememberMe = rememberMe;
    return IssuedSession(
      token: 'a' * 64,
      accountId: '11111111-1111-4111-8111-111111111111',
      sessionId: '22222222-2222-4222-8222-222222222222',
      absoluteExpiresAt: DateTime.utc(2030),
    );
  }

  @override
  Future<SessionContext> currentSession() async => SessionContext(
    accountId: '11111111-1111-4111-8111-111111111111',
    sessionId: '22222222-2222-4222-8222-222222222222',
    absoluteExpiresAt: DateTime.utc(2030),
    idleExpiresAt: DateTime.utc(2030),
    activeEnvironmentId: null,
    contextVersion: '0',
  );

  @override
  Future<void> logout({
    required bool allDevices,
    required String token,
  }) async {}
}
