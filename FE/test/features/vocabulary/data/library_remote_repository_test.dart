import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/vocabulary/data/library_remote_repository.dart';
import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const item = '22222222-2222-4222-8222-222222222222';

  test(
    'L01 maps only the requested Environment and forwards scoped pagination',
    () async {
      final repository = LibraryRemoteRepository(
        _client((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/environments/$env/vocabulary');
          expect(request.headers['x-environment-context-version'], '3');
          expect(request.headers['authorization'], startsWith('Bearer '));
          expect(request.url.queryParameters, {
            'q': 'cup',
            'sort': 'newest',
            'limit': '20',
            'cursor': 'next-1',
            'status': 'NEEDS_REVIEW',
          });
          return _json(200, {
            'items': [
              {
                'id': item,
                'environmentId': env,
                'term': 'Cup',
                'readingText': '/kʌp/',
                'readingKind': 'IPA',
                'meaningVi': 'Cái cốc',
                'exampleTarget': 'A cup.',
                'exampleVi': 'Một cái cốc.',
                'savedAt': '2026-12-20T00:00:00.000Z',
                'contentVersion': 2,
                'materialVersion': 1,
                'status': 'NEEDS_REVIEW',
                'reviewDue': true,
              },
            ],
            'nextCursor': null,
            'hasMore': false,
          });
        }),
      );

      final result = await repository.browse(
        env,
        '3',
        const LibraryQuery(
          search: 'cup',
          sort: LibrarySort.newest,
          cursor: 'next-1',
          status: LibraryStatus.needsReview,
        ),
      );
      expect(result.items.single.id, item);
      expect(result.items.single.term, 'Cup');
      expect(result.items.single.status, LibraryStatus.needsReview);
      expect(result.hasMore, false);
    },
  );

  test('V06 maps detail and ordinal string with matching ETag', () async {
    final repository = LibraryRemoteRepository(
      _client((request) async {
        expect(request.url.path, '/api/v1/vocabulary-items/$item');
        expect(request.headers['x-environment-context-version'], '3');
        return _json(
          200,
          {
            'itemId': item,
            'environmentId': env,
            'language': 'EN',
            'sourceLabel': null,
            'term': 'Cup',
            'meaningVi': 'Cái cốc',
            'exampleTarget': 'A cup.',
            'exampleVi': 'Một cái cốc.',
            'readingText': null,
            'readingKind': null,
            'partOfSpeech': null,
            'contentVersion': 2,
            'materialVersion': 1,
            'savedAt': '2026-12-20T00:00:00.000Z',
            'status': 'LEARNING',
            'reviewDue': false,
            'nextDueOrdinal': '7',
          },
          headers: {'etag': '"vocabulary-2"'},
        );
      }),
    );
    final detail = await repository.detail(item, '3');
    expect(detail.item.term, 'Cup');
    expect(detail.nextDueOrdinal, '7');
    expect(detail.etag, '"vocabulary-2"');
  });

  test('V07 sends versioned edit and maps Backend material change', () async {
    final repository = LibraryRemoteRepository(
      _client((request) async {
        expect(request.method, 'PATCH');
        expect(request.url.path, '/api/v1/vocabulary-items/$item');
        expect(request.headers['x-environment-context-version'], '3');
        expect(request.headers['if-match'], '"vocabulary-2"');
        expect(jsonDecode(request.body), {
          'term': 'Mug',
          'duplicateReview': {
            'decision': 'CREATE_NEW',
            'reviewedCandidates': <Object>[],
          },
        });
        return _json(
          200,
          {
            'itemId': item,
            'environmentId': env,
            'language': 'EN',
            'sourceLabel': null,
            'term': 'Mug',
            'meaningVi': 'Cái cốc',
            'exampleTarget': 'A mug.',
            'exampleVi': 'Một cái cốc.',
            'readingText': null,
            'readingKind': null,
            'partOfSpeech': null,
            'contentVersion': 3,
            'materialVersion': 2,
            'savedAt': '2026-12-20T00:00:00.000Z',
            'status': 'NEEDS_REVIEW',
            'reviewDue': true,
            'nextDueOrdinal': null,
          },
          headers: {'etag': '"vocabulary-3"'},
        );
      }),
    );
    final updated = await repository.edit(item, '3', '"vocabulary-2"', {
      'term': 'Mug',
      'duplicateReview': {
        'decision': 'CREATE_NEW',
        'reviewedCandidates': <Object>[],
      },
    });
    expect(updated.item.term, 'Mug');
    expect(updated.item.materialVersion, 2);
    expect(updated.item.status, LibraryStatus.needsReview);
    expect(updated.etag, '"vocabulary-3"');
  });

  test('L02 rejects collection page with unexpected pagination', () async {
    final repository = LibraryRemoteRepository(
      _client(
        (_) async => _json(200, {
          'items': [],
          'nextCursor': 'unexpected',
          'hasMore': true,
        }),
      ),
    );
    expect(
      () => repository.collections(env, '3'),
      throwsA(isA<LibraryContractException>()),
    );
  });

  test('L01 rejects duplicate item IDs in one response', () async {
    final record = {
      'id': item,
      'environmentId': env,
      'term': 'Cup',
      'readingText': null,
      'readingKind': null,
      'meaningVi': 'Cái cốc',
      'exampleTarget': 'A cup.',
      'exampleVi': 'Một cái cốc.',
      'savedAt': '2026-12-20T00:00:00.000Z',
      'contentVersion': 1,
      'materialVersion': 1,
      'status': 'NOT_STUDIED',
      'reviewDue': false,
    };
    final repository = LibraryRemoteRepository(
      _client(
        (_) async => _json(200, {
          'items': [record, record],
          'nextCursor': null,
          'hasMore': false,
        }),
      ),
    );
    expect(
      () => repository.browse(env, '3', const LibraryQuery()),
      throwsA(isA<LibraryContractException>()),
    );
  });

  test('L01 review-due mode omits sort forbidden by Backend', () async {
    final repository = LibraryRemoteRepository(
      _client((request) async {
        expect(request.url.queryParameters['reviewDue'], 'true');
        expect(request.url.queryParameters.containsKey('sort'), false);
        return _json(200, {'items': [], 'nextCursor': null, 'hasMore': false});
      }),
    );
    await repository.browse(env, '3', const LibraryQuery(reviewDue: true));
  });

  test(
    'L05 rejects a membership response missing its updated collection',
    () async {
      final repository = LibraryRemoteRepository(
        _client((request) async {
          expect(request.method, 'POST');
          expect(
            request.url.path,
            '/api/v1/environments/$env/collection-memberships',
          );
          expect(jsonDecode(request.body), {
            'pairs': [
              {'collectionId': item, 'itemId': env, 'expectedVersion': 2},
            ],
          });
          return _json(200, {
            'acceptedPairs': [
              {'collectionId': item, 'itemId': env},
            ],
            'collections': [],
          });
        }),
      );
      expect(
        () => repository.addMembership(env, '3', item, env, 2),
        throwsA(isA<LibraryContractException>()),
      );
    },
  );

  test(
    'V07 refuses unsupported part-of-speech field before transport',
    () async {
      final repository = LibraryRemoteRepository(
        _client((_) async {
          fail('unsupported edit reached Backend');
        }),
      );
      expect(
        () => repository.edit(item, '3', '"vocabulary-2"', {
          'partOfSpeech': 'noun',
        }),
        throwsA(isA<LibraryContractException>()),
      );
    },
  );

  test('L04 sends If-Match and L06 rejects a nonempty 204', () async {
    var calls = 0;
    final repository = LibraryRemoteRepository(
      _client((request) async {
        calls++;
        expect(request.headers['if-match'], '"collection-2"');
        expect(request.headers['x-environment-context-version'], '3');
        if (calls == 1) {
          expect(request.method, 'PATCH');
          expect(jsonDecode(request.body), {'name': 'Kitchen'});
          return _json(200, {
            'id': item,
            'name': 'Kitchen',
            'version': 3,
            'itemCount': 0,
          });
        }
        expect(request.method, 'DELETE');
        return http.Response('bad', 204);
      }),
    );
    final renamed = await repository.renameCollection(
      item,
      '3',
      'Kitchen',
      '"collection-2"',
    );
    expect(renamed.version, 3);
    expect(
      () => repository.removeMembership(item, env, '3', '"collection-2"'),
      throwsA(isA<BackendApiException>()),
    );
  });
}

BackendApiClient _client(
  Future<http.Response> Function(http.Request) handler,
) => BackendApiClient(
  config: BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  ),
  httpClient: MockClient(handler),
  readSessionToken: () async => 'a' * 64,
);

http.Response _json(int status, Object body, {Map<String, String>? headers}) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json', ...?headers},
    );
