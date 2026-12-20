import 'package:app_learning_language/app/router/local_auth_route_guard.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 20);
  final valid = SessionContext(
    accountId: '11111111-1111-4111-8111-111111111111',
    sessionId: '22222222-2222-4222-8222-222222222222',
    absoluteExpiresAt: now.add(const Duration(days: 1)),
    idleExpiresAt: now.add(const Duration(hours: 1)),
    activeEnvironmentId: null,
    contextVersion: '0',
  );

  test('local session route requires a Backend-verified live session', () {
    expect(
      localAuthRedirect(
        '/__local/session',
        const AuthState(AuthPhase.signedOut),
        now,
      ),
      '/login',
    );
    expect(
      localAuthRedirect(
        '/__local/session',
        const AuthState(AuthPhase.unverified),
        now,
      ),
      '/__local/reconnect',
    );
    expect(
      localAuthRedirect(
        '/__local/session',
        AuthState(AuthPhase.authenticated, session: valid),
        now,
      ),
      isNull,
    );
    expect(
      localAuthRedirect(
        '/__local/session',
        AuthState(
          AuthPhase.authenticated,
          session: SessionContext(
            accountId: valid.accountId,
            sessionId: valid.sessionId,
            absoluteExpiresAt: valid.absoluteExpiresAt,
            idleExpiresAt: now.subtract(const Duration(seconds: 1)),
            activeEnvironmentId: null,
            contextVersion: '0',
          ),
        ),
        now,
      ),
      '/login',
    );
  });
}
