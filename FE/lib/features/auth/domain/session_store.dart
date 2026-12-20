/// Holds only a Backend-issued opaque session secret.
abstract interface class SessionStore {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> clearToken();
}

final class SessionStorageException implements Exception {
  const SessionStorageException();

  @override
  String toString() => 'SessionStorageException';
}
