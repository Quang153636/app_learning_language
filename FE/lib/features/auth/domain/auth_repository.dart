final class AuthContractException implements Exception {
  const AuthContractException();

  @override
  String toString() => 'AuthContractException';
}

final class IssuedSession {
  const IssuedSession({
    required this.token,
    required this.accountId,
    required this.sessionId,
    required this.absoluteExpiresAt,
  });

  final String token;
  final String accountId;
  final String sessionId;
  final DateTime absoluteExpiresAt;
}

final class SessionContext {
  const SessionContext({
    required this.accountId,
    required this.sessionId,
    required this.absoluteExpiresAt,
    required this.idleExpiresAt,
    required this.activeEnvironmentId,
    required this.contextVersion,
  });

  final String accountId;
  final String sessionId;
  final DateTime absoluteExpiresAt;
  final DateTime idleExpiresAt;
  final String? activeEnvironmentId;
  final String contextVersion;
}

abstract interface class AuthRepository {
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  });

  Future<SessionContext> currentSession();

  Future<void> logout({required bool allDevices, required String token});
}
