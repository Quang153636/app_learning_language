import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/app/router/app_router.dart';
import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/auth/presentation/pages/local_session_page.dart';
import 'package:app_learning_language/features/auth/presentation/pages/login_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'local session route denies unverified access and revokes on logout',
    (tester) async {
      final store = _Store();
      final repo = _Repository();
      final container = ProviderContainer(
        overrides: [
          localIdentityRuntimeProvider.overrideWithValue(true),
          sessionStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            routerConfig: router,
          ),
        ),
      );

      router.go('/__local/session');
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(LocalSessionPage), findsNothing);

      store.token = 'a' * 64;
      await container.read(authSessionControllerProvider.notifier).restore();
      router.go('/__local/session');
      await tester.pumpAndSettle();
      expect(find.byType(LocalSessionPage), findsOneWidget);

      await tester.tap(find.text('Đăng xuất').last);
      await tester.pumpAndSettle();
      expect(repo.logoutCalls, 1);
      expect(store.token, isNull);
      expect(find.byType(LocalSessionPage), findsNothing);
    },
  );

  testWidgets(
    'unknown remote logout is disclosed without restoring private UI',
    (tester) async {
      final store = _Store()..token = 'a' * 64;
      final repo = _Repository()
        ..logoutError = const BackendApiException(
          kind: BackendFailureKind.timeout,
          outcomeUnknown: true,
        );
      final container = ProviderContainer(
        overrides: [
          localIdentityRuntimeProvider.overrideWithValue(true),
          sessionStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);
      final controller = container.read(authSessionControllerProvider.notifier);
      await controller.restore();
      await controller.logout(allDevices: false);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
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

      expect(store.token, isNull);
      expect(
        find.text(
          'Đã xóa phiên trên thiết bị. Backend chưa xác nhận thu hồi phiên.',
        ),
        findsOneWidget,
      );
      expect(find.byType(LocalSessionPage), findsNothing);
    },
  );

  testWidgets('startup does not unlock learning on I11 network failure', (
    tester,
  ) async {
    final store = _Store()..token = 'a' * 64;
    final repo = _Repository()
      ..currentError = const BackendApiException(
        kind: BackendFailureKind.network,
      );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localIdentityRuntimeProvider.overrideWithValue(true),
          sessionStoreProvider.overrideWithValue(store),
          authRepositoryProvider.overrideWithValue(repo),
        ],
        child: const LingoLensApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(LocalReconnectPage), findsOneWidget);
    expect(find.byType(LocalSessionPage), findsNothing);
    expect(store.token, 'a' * 64);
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
  int logoutCalls = 0;
  Object? logoutError;
  Object? currentError;
  @override
  Future<SessionContext> currentSession() async {
    if (currentError != null) throw currentError!;
    return SessionContext(
      accountId: '11111111-1111-4111-8111-111111111111',
      sessionId: '22222222-2222-4222-8222-222222222222',
      absoluteExpiresAt: DateTime.utc(2030),
      idleExpiresAt: DateTime.utc(2030),
      activeEnvironmentId: null,
      contextVersion: '0',
    );
  }

  @override
  Future<void> logout({required bool allDevices, required String token}) async {
    logoutCalls++;
    if (logoutError != null) throw logoutError!;
  }

  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) => throw UnimplementedError();
}
