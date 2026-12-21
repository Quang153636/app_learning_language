import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/vocabulary/data/library_deletion_remote_repository.dart';
import 'package:app_learning_language/features/vocabulary/domain/library_deletion_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const itemId = '11111111-1111-4111-8111-111111111111';
  const collectionId = '22222222-2222-4222-8222-222222222222';
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );

  test(
    'V08 confirms deletion with exact item version and original context',
    () async {
      var calls = 0;
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          calls++;
          expect(request.method, 'POST');
          expect(
            request.url.path,
            '/api/v1/vocabulary-items/$itemId/deletion-confirmations',
          );
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          expect(request.headers['x-environment-context-version'], '3');
          expect(request.headers['if-match'], '"vocabulary-2"');
          expect(request.body, '{"confirmDeletion":true}');
          return http.Response('', 204);
        }),
        readSessionToken: () async => 'a' * 64,
      );
      final repository = LibraryDeletionRemoteRepository(client);
      await repository.deleteVocabulary(
        itemId: itemId,
        contextVersion: '3',
        etag: '"vocabulary-2"',
      );
      expect(calls, 1);
    },
  );

  test(
    'L07 confirms Collection only and never names a Vocabulary item',
    () async {
      var calls = 0;
      final repository = LibraryDeletionRemoteRepository(
        BackendApiClient(
          config: config,
          httpClient: MockClient((request) async {
            calls++;
            expect(request.method, 'POST');
            expect(
              request.url.path,
              '/api/v1/collections/$collectionId/deletion-confirmations',
            );
            expect(request.headers['if-match'], '"collection-4"');
            expect(request.headers['x-environment-context-version'], '3');
            expect(request.body, '{"confirmDeletion":true}');
            return http.Response('', 204);
          }),
          readSessionToken: () async => 'a' * 64,
        ),
      );
      await repository.deleteCollection(
        collectionId: collectionId,
        contextVersion: '3',
        etag: '"collection-4"',
      );
      expect(calls, 1);
    },
  );

  test('invalid version is rejected before transport', () async {
    var calls = 0;
    final repository = LibraryDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('', 204);
        }),
        readSessionToken: () async => 'a' * 64,
      ),
    );
    await expectLater(
      repository.deleteVocabulary(
        itemId: itemId,
        contextVersion: '3',
        etag: '"collection-1"',
      ),
      throwsA(isA<LibraryDeletionContractException>()),
    );
    expect(calls, 0);
  });

  test('unexpected response is not reported as accepted deletion', () async {
    final repository = LibraryDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
        readSessionToken: () async => 'a' * 64,
      ),
    );
    await expectLater(
      repository.deleteCollection(
        collectionId: collectionId,
        contextVersion: '3',
        etag: '"collection-4"',
      ),
      throwsA(isA<LibraryDeletionContractException>()),
    );
  });
}
