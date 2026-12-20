import 'package:app_learning_language/features/auth/data/secure_session_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('stores only an opaque Backend token and clears it on logout', () async {
    final store = SecureSessionStore();
    final token = 'a' * 64;

    await store.writeToken(token);
    expect(await store.readToken(), token);
    await store.clearToken();
    expect(await store.readToken(), isNull);
  });

  test(
    'rejects a provider token or malformed secret before persistence',
    () async {
      final store = SecureSessionStore();

      await expectLater(
        store.writeToken('provider-token'),
        throwsA(isA<SessionStorageException>()),
      );
      expect(await store.readToken(), isNull);
    },
  );
}
