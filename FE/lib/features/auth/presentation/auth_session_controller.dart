import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../data/auth_remote_data_source.dart';
import '../data/secure_session_store.dart';
import '../domain/auth_repository.dart';
import '../domain/session_store.dart';

enum AuthPhase {
  signedOut,
  checking,
  signingIn,
  authenticated,
  unverified,
  loggingOut,
  logoutUnconfirmed,
  storageFailure,
}

enum AuthFailure {
  invalidCredentials,
  expired,
  network,
  invalidResponse,
  storage,
}

final class AuthState {
  const AuthState(this.phase, {this.session, this.failure});

  final AuthPhase phase;
  final SessionContext? session;
  final AuthFailure? failure;

  bool canAccessLearningAt(DateTime now) =>
      phase == AuthPhase.authenticated &&
      session != null &&
      session!.absoluteExpiresAt.isAfter(now) &&
      session!.idleExpiresAt.isAfter(now);
}

final sessionStoreProvider = Provider<SessionStore>((ref) {
  return SecureSessionStore();
});

final localIdentityRuntimeProvider = Provider<bool>((ref) {
  return kDebugMode &&
      const bool.fromEnvironment('LINGOLENS_ENABLE_LOCAL_API') &&
      !const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW');
});

final authClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return AuthRemoteDataSource(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final authSessionControllerProvider =
    NotifierProvider<AuthSessionController, AuthState>(
      AuthSessionController.new,
    );

/// Owns local authorization state. Only an accepted I11 enables learning.
final class AuthSessionController extends Notifier<AuthState> {
  int _generation = 0;

  @override
  AuthState build() => const AuthState(AuthPhase.signedOut);

  bool get canAccessLearning =>
      state.canAccessLearningAt(ref.read(authClockProvider)());

  Future<void> restore() async {
    if (state.phase == AuthPhase.loggingOut) return;
    final generation = ++_generation;
    state = const AuthState(AuthPhase.checking);
    final store = ref.read(sessionStoreProvider);
    String? token;
    try {
      token = await store.readToken();
    } on SessionStorageException {
      if (generation == _generation) {
        state = const AuthState(
          AuthPhase.storageFailure,
          failure: AuthFailure.storage,
        );
      }
      return;
    }
    if (generation != _generation) return;
    if (token == null) {
      state = const AuthState(AuthPhase.signedOut);
      return;
    }
    try {
      final session = await ref.read(authRepositoryProvider).currentSession();
      if (generation != _generation) return;
      if (!_live(session)) {
        await _clearIfCurrent(generation, AuthFailure.expired);
        return;
      }
      state = AuthState(AuthPhase.authenticated, session: session);
    } on BackendApiException catch (error) {
      if (generation != _generation) return;
      if (error.kind == BackendFailureKind.unauthenticated ||
          error.kind == BackendFailureKind.forbidden) {
        await _clearIfCurrent(generation, AuthFailure.expired);
      } else {
        state = const AuthState(
          AuthPhase.unverified,
          failure: AuthFailure.network,
        );
      }
    } catch (_) {
      if (generation == _generation) {
        state = const AuthState(
          AuthPhase.unverified,
          failure: AuthFailure.invalidResponse,
        );
      }
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    if (state.phase == AuthPhase.loggingOut ||
        state.phase == AuthPhase.signingIn ||
        state.phase == AuthPhase.checking ||
        state.phase == AuthPhase.authenticated) {
      return;
    }
    final generation = ++_generation;
    state = const AuthState(AuthPhase.signingIn);
    final store = ref.read(sessionStoreProvider);
    var stored = false;
    try {
      final issued = await ref
          .read(authRepositoryProvider)
          .signIn(email: email, password: password, rememberMe: rememberMe);
      if (generation != _generation) return;
      if (!issued.absoluteExpiresAt.isAfter(ref.read(authClockProvider)())) {
        throw const AuthContractException();
      }
      await store.writeToken(issued.token);
      stored = true;
      if (generation != _generation) {
        await store.clearToken();
        return;
      }
      final session = await ref.read(authRepositoryProvider).currentSession();
      if (generation != _generation) return;
      if (session.accountId != issued.accountId ||
          session.sessionId != issued.sessionId ||
          !_live(session)) {
        await _clearIfCurrent(generation, AuthFailure.invalidResponse);
        return;
      }
      state = AuthState(AuthPhase.authenticated, session: session);
    } on SessionStorageException {
      if (generation == _generation) {
        try {
          await store.clearToken();
        } catch (_) {
          // Keep the state blocked when local removal cannot be confirmed.
        }
        state = const AuthState(
          AuthPhase.storageFailure,
          failure: AuthFailure.storage,
        );
      }
    } on BackendApiException catch (error) {
      if (generation != _generation) return;
      if (stored &&
          (error.kind == BackendFailureKind.unauthenticated ||
              error.kind == BackendFailureKind.forbidden)) {
        await _clearIfCurrent(generation, AuthFailure.expired);
      } else if (stored) {
        state = const AuthState(
          AuthPhase.unverified,
          failure: AuthFailure.network,
        );
      } else {
        state = AuthState(
          AuthPhase.signedOut,
          failure: error.code == 'INVALID_CREDENTIALS'
              ? AuthFailure.invalidCredentials
              : AuthFailure.network,
        );
      }
    } catch (_) {
      if (generation == _generation) {
        state = AuthState(
          stored ? AuthPhase.unverified : AuthPhase.signedOut,
          failure: AuthFailure.invalidResponse,
        );
      }
    }
  }

  Future<void> logout({required bool allDevices}) async {
    if (state.phase == AuthPhase.loggingOut) return;
    final generation = ++_generation;
    state = const AuthState(AuthPhase.loggingOut);
    String? token;
    try {
      final store = ref.read(sessionStoreProvider);
      token = await store.readToken();
      await store.clearToken();
    } catch (_) {
      if (generation == _generation) {
        state = const AuthState(
          AuthPhase.storageFailure,
          failure: AuthFailure.storage,
        );
      }
      return;
    }
    if (generation != _generation) return;
    if (token == null) {
      state = const AuthState(AuthPhase.signedOut);
      return;
    }
    var confirmed = false;
    try {
      await ref
          .read(authRepositoryProvider)
          .logout(allDevices: allDevices, token: token);
      confirmed = true;
    } on BackendApiException catch (error) {
      if (!allDevices && error.kind == BackendFailureKind.unauthenticated) {
        confirmed = true;
      }
    } catch (_) {
      // Remote revocation is unknown; the local session is still removed.
    }
    if (generation == _generation) {
      state = AuthState(
        confirmed ? AuthPhase.signedOut : AuthPhase.logoutUnconfirmed,
      );
    }
  }

  /// A selected protected route rejected the current verified session.
  /// Ignore a late 401 belonging to an earlier Account or session.
  Future<void> invalidateProtectedSession({
    required String accountId,
    required String sessionId,
  }) async {
    final current = state.session;
    if (state.phase != AuthPhase.authenticated ||
        current == null ||
        current.accountId != accountId ||
        current.sessionId != sessionId) {
      return;
    }
    final generation = ++_generation;
    state = const AuthState(AuthPhase.checking);
    await _clearIfCurrent(generation, AuthFailure.expired);
  }

  bool _live(SessionContext session) {
    final now = ref.read(authClockProvider)();
    return session.absoluteExpiresAt.isAfter(now) &&
        session.idleExpiresAt.isAfter(now);
  }

  Future<void> _clearIfCurrent(int generation, AuthFailure failure) async {
    if (generation != _generation) return;
    try {
      await ref.read(sessionStoreProvider).clearToken();
      if (generation == _generation) {
        state = AuthState(AuthPhase.signedOut, failure: failure);
      }
    } catch (_) {
      if (generation == _generation) {
        state = const AuthState(
          AuthPhase.storageFailure,
          failure: AuthFailure.storage,
        );
      }
    }
  }
}
