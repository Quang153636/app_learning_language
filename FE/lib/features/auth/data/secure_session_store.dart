import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/session_store.dart';

export '../domain/session_store.dart' show SessionStorageException;

/// Native secure storage adapter. Native backup and restore remain device gates.
final class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(
              storageNamespace: 'lingolens_backend_session',
              resetOnError: false,
            ),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  static const _key = 'backend_opaque_session_v1';
  static final _tokenPattern = RegExp(r'^[a-fA-F0-9]{64}$');
  final FlutterSecureStorage _storage;

  @override
  Future<String?> readToken() async {
    try {
      final token = await _storage.read(key: _key);
      if (token != null && !_tokenPattern.hasMatch(token)) {
        throw const SessionStorageException();
      }
      return token;
    } catch (_) {
      throw const SessionStorageException();
    }
  }

  @override
  Future<void> writeToken(String token) async {
    if (!_tokenPattern.hasMatch(token)) {
      throw const SessionStorageException();
    }
    try {
      await _storage.write(key: _key, value: token);
    } catch (_) {
      throw const SessionStorageException();
    }
  }

  @override
  Future<void> clearToken() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {
      throw const SessionStorageException();
    }
  }
}
