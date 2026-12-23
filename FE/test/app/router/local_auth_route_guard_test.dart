import 'package:app_learning_language/app/router/local_auth_route_guard.dart';
import 'package:app_learning_language/features/auth/domain/auth_repository.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:app_learning_language/features/learning_environment/presentation/learning_scope_controller.dart';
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

  test(
    'security-only debug route checks the session without an Environment',
    () {
      const inbox = '/__local/notifications';
      final signedIn = AuthState(AuthPhase.authenticated, session: valid);
      expect(
        localAuthRedirect(
          inbox,
          const AuthState(AuthPhase.signedOut),
          now,
          securityInbox: true,
        ),
        '/login',
      );
      expect(
        localAuthRedirect(
          inbox,
          const AuthState(AuthPhase.unverified),
          now,
          securityInbox: true,
        ),
        '/__local/reconnect',
      );
      expect(
        localAuthRedirect(inbox, signedIn, now, securityInbox: true),
        isNull,
      );
      expect(
        localAuthRedirect(
          '/__local/session',
          signedIn,
          now,
          securityInbox: true,
        ),
        inbox,
      );
      expect(localAuthRedirect('/__local/session', signedIn, now), isNull);
    },
  );

  test('local Library and detail reject unverified or mismatched session', () {
    for (final path in [
      '/__local/library',
      '/__local/vocabulary/item',
      '/__local/flashcard',
      '/__local/camera',
      '/__local/practice-history',
      '/__local/quiz',
      '/__local/profile',
      '/__local/profile/settings',
    ]) {
      expect(
        localAuthRedirect(path, const AuthState(AuthPhase.signedOut), now),
        '/login',
      );
      expect(
        localAuthRedirect(
          path,
          AuthState(AuthPhase.authenticated, session: valid),
          now,
          learning: const LearningScopeState(LearningPhase.idle),
        ),
        '/__local/session',
      );
      expect(
        localAuthRedirect(
          path,
          AuthState(AuthPhase.authenticated, session: valid),
          now,
          learning: LearningScopeState(
            LearningPhase.ready,
            accountId: valid.accountId,
            sessionId: valid.sessionId,
          ),
        ),
        isNull,
      );
    }
  });

  test('Profile and Settings cannot use a missing Environment context', () {
    for (final path in ['/__local/profile', '/__local/profile/settings']) {
      expect(
        localAuthRedirect(
          path,
          AuthState(AuthPhase.authenticated, session: valid),
          now,
          learning: LearningScopeState(
            LearningPhase.empty,
            accountId: valid.accountId,
            sessionId: valid.sessionId,
          ),
        ),
        '/__local/choose-language',
      );
    }
  });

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

  test('local Home follows I11 and same-session Environment readiness', () {
    final auth = AuthState(AuthPhase.authenticated, session: valid);
    expect(
      localAuthRedirect(
        '/__local/home',
        auth,
        now,
        learning: const LearningScopeState(LearningPhase.idle),
      ),
      '/__local/session',
    );
    expect(
      localAuthRedirect(
        '/__local/home',
        auth,
        now,
        learning: LearningScopeState(
          LearningPhase.empty,
          accountId: valid.accountId,
          sessionId: valid.sessionId,
        ),
      ),
      '/__local/choose-language',
    );
    expect(
      localAuthRedirect(
        '/__local/home',
        auth,
        now,
        learning: LearningScopeState(
          LearningPhase.ready,
          accountId: valid.accountId,
          sessionId: valid.sessionId,
        ),
      ),
      isNull,
    );
    expect(
      localAuthRedirect(
        '/__local/home',
        auth,
        now,
        learning: const LearningScopeState(
          LearningPhase.ready,
          accountId: 'other',
          sessionId: 'other',
        ),
      ),
      '/__local/session',
    );
    expect(
      localAuthRedirect(
        '/__local/home',
        const AuthState(AuthPhase.signedOut),
        now,
        learning: LearningScopeState(
          LearningPhase.ready,
          accountId: valid.accountId,
          sessionId: valid.sessionId,
        ),
      ),
      '/login',
    );
  });
}
