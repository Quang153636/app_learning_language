import 'dart:async';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/domain/session_store.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const accountId = '11111111-1111-4111-8111-111111111111';
  const sessionId = '22222222-2222-4222-8222-222222222222';
  final token = 'a' * 64;
  final now = DateTime.utc(2026, 12, 20);
  final context = SessionContext(
    accountId: accountId,
    sessionId: sessionId,
    absoluteExpiresAt: now.add(const Duration(days: 7)),
    idleExpiresAt: now.add(const Duration(hours: 24)),
    activeEnvironmentId: null,
    contextVersion: '0',
  );

  ProviderContainer harness(_FakeStore store, _FakeRepository repo) {
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        authRepositoryProvider.overrideWithValue(repo),
        authClockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  test('restoration grants access only after a valid I11 response', () async {
    final store = _FakeStore(token);
    final repo = _FakeRepository();
    final pending = Completer<SessionContext>();
    repo.current = () => pending.future;
    final container = harness(store, repo);
    final controller = container.read(authSessionControllerProvider.notifier);

    final restoration = controller.restore();
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isFalse,
    );
    pending.complete(context);
    await restoration;
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isTrue,
    );
    expect(repo.currentCalls, 1);
  });

  test('network failure keeps stored token but denies learning', () async {
    final store = _FakeStore(token);
    final repo = _FakeRepository();
    repo.current = () async =>
        throw const BackendApiException(kind: BackendFailureKind.network);
    final container = harness(store, repo);

    await container.read(authSessionControllerProvider.notifier).restore();
    expect(
      container.read(authSessionControllerProvider).phase,
      AuthPhase.unverified,
    );
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isFalse,
    );
    expect(store.token, token);
  });

  test('sign-in persists either Remember Me choice and verifies I11', () async {
    final store = _FakeStore(null);
    final repo = _FakeRepository();
    repo.issued = IssuedSession(
      token: token,
      accountId: accountId,
      sessionId: sessionId,
      absoluteExpiresAt: context.absoluteExpiresAt,
    );
    repo.current = () async => context;
    final container = harness(store, repo);

    await container
        .read(authSessionControllerProvider.notifier)
        .signIn(
          email: 'learner@example.test',
          password: 'sample password',
          rememberMe: false,
        );
    expect(repo.lastRememberMe, isFalse);
    expect(store.token, token);
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isTrue,
    );
  });

  test('unknown logout outcome clears local token and never retries', () async {
    final store = _FakeStore(token);
    final repo = _FakeRepository();
    repo.current = () async => context;
    repo.logoutError = const BackendApiException(
      kind: BackendFailureKind.timeout,
      outcomeUnknown: true,
    );
    final container = harness(store, repo);
    final controller = container.read(authSessionControllerProvider.notifier);
    await controller.restore();
    await controller.logout(allDevices: false);

    expect(store.token, isNull);
    expect(repo.logoutCalls, 1);
    expect(
      container.read(authSessionControllerProvider).phase,
      AuthPhase.logoutUnconfirmed,
    );
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isFalse,
    );
  });

  test(
    'I12 401 confirms current token is invalid and clears local session',
    () async {
      final store = _FakeStore(token);
      final repo = _FakeRepository();
      repo.current = () async => context;
      repo.logoutError = const BackendApiException(
        kind: BackendFailureKind.unauthenticated,
        status: 401,
      );
      final container = harness(store, repo);
      final controller = container.read(authSessionControllerProvider.notifier);
      await controller.restore();

      await controller.logout(allDevices: false);
      expect(store.token, isNull);
      expect(
        container.read(authSessionControllerProvider).phase,
        AuthPhase.signedOut,
      );
    },
  );

  test('late I11 result cannot restore a locally logged-out session', () async {
    final store = _FakeStore(token);
    final repo = _FakeRepository();
    final pending = Completer<SessionContext>();
    repo.current = () => pending.future;
    final container = harness(store, repo);
    final controller = container.read(authSessionControllerProvider.notifier);

    final restoration = controller.restore();
    await controller.logout(allDevices: false);
    pending.complete(context);
    await restoration;
    expect(store.token, isNull);
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isFalse,
    );
  });

  test('restoration cannot reauthorize while logout is in flight', () async {
    final store = _FakeStore(token);
    final repo = _FakeRepository();
    repo.current = () async => context;
    final pendingLogout = Completer<void>();
    repo.logoutAction = () => pendingLogout.future;
    final container = harness(store, repo);
    final controller = container.read(authSessionControllerProvider.notifier);
    await controller.restore();

    final logout = controller.logout(allDevices: false);
    await controller.restore();
    expect(
      container.read(authSessionControllerProvider).canAccessLearningAt(now),
      isFalse,
    );
    pendingLogout.complete();
    await logout;
    expect(store.token, isNull);
    expect(
      container.read(authSessionControllerProvider).phase,
      AuthPhase.signedOut,
    );
  });

  test(
    'logout clears persisted token before waiting for Backend response',
    () async {
      final store = _FakeStore(token);
      final repo = _FakeRepository();
      repo.current = () async => context;
      final entered = Completer<void>();
      final pending = Completer<void>();
      repo.logoutAction = () {
        entered.complete();
        return pending.future;
      };
      final container = harness(store, repo);
      final controller = container.read(authSessionControllerProvider.notifier);
      await controller.restore();

      final logout = controller.logout(allDevices: false);
      await entered.future;
      expect(store.token, isNull);
      expect(
        container.read(authSessionControllerProvider).canAccessLearningAt(now),
        isFalse,
      );
      pending.complete();
      await logout;
    },
  );

  test(
    'partial secure-store write failure leaves no restorable token',
    () async {
      final store = _FakeStore(null)..failAfterWrite = true;
      final repo = _FakeRepository();
      repo.issued = IssuedSession(
        token: token,
        accountId: accountId,
        sessionId: sessionId,
        absoluteExpiresAt: context.absoluteExpiresAt,
      );
      repo.current = () async => context;
      final container = harness(store, repo);

      await container
          .read(authSessionControllerProvider.notifier)
          .signIn(
            email: 'learner@example.test',
            password: 'sample password',
            rememberMe: true,
          );
      expect(store.token, isNull);
      expect(
        container.read(authSessionControllerProvider).canAccessLearningAt(now),
        isFalse,
      );
    },
  );

  test(
    'protected 401 removes only the matching session without revoke call',
    () async {
      final store = _FakeStore(token);
      final repo = _FakeRepository()..current = (() async => context);
      final container = harness(store, repo);
      final controller = container.read(authSessionControllerProvider.notifier);
      await controller.restore();
      await controller.invalidateProtectedSession(
        accountId: accountId,
        sessionId: sessionId,
      );
      expect(store.token, isNull);
      expect(
        container.read(authSessionControllerProvider).phase,
        AuthPhase.signedOut,
      );
      expect(repo.logoutCalls, 0);
    },
  );
}

final class _FakeStore implements SessionStore {
  _FakeStore(this.token);
  String? token;
  bool failAfterWrite = false;

  @override
  Future<String?> readToken() async => token;
  @override
  Future<void> writeToken(String value) async {
    token = value;
    if (failAfterWrite) throw const SessionStorageException();
  }

  @override
  Future<void> clearToken() async => token = null;
}

final class _FakeRepository implements AuthRepository {
  Future<SessionContext> Function()? current;
  IssuedSession? issued;
  Object? logoutError;
  Future<void> Function()? logoutAction;
  bool? lastRememberMe;
  int currentCalls = 0;
  int logoutCalls = 0;

  @override
  Future<SessionContext> currentSession() {
    currentCalls++;
    return current!();
  }

  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    lastRememberMe = rememberMe;
    return issued!;
  }

  @override
  Future<void> logout({required bool allDevices, required String token}) async {
    logoutCalls++;
    if (logoutError != null) throw logoutError!;
    await logoutAction?.call();
  }
}
