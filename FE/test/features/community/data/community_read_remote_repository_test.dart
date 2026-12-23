import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/community/data/community_read_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const post = '22222222-2222-4222-8222-222222222222';
  const author = '33333333-3333-4333-8333-333333333333';
  CommunityReadRemoteRepository remote(http.Client client) =>
      CommunityReadRemoteRepository(
        BackendApiClient(
          config: BackendTransportConfig.fromValues(
            enabled: true,
            debugMode: true,
            baseUrl: 'http://127.0.0.1:3000/api/v1',
          ),
          httpClient: client,
          readSessionToken: () async => 'a' * 64,
        ),
      );

  test(
    'Feed and Detail use authenticated context and accepted author projection',
    () async {
      var calls = 0;
      final repo = remote(
        MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          expect(request.headers['x-environment-context-version'], '3');
          calls++;
          if (calls == 1) {
            expect(
              request.url.path,
              '/api/v1/environments/$env/community/feed',
            );
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': post,
                    'version': 2,
                    'title': 'Text',
                    'body': 'Accepted',
                    'acceptedRevisionId': env,
                    'author': {
                      'accountId': author,
                      'displayName': 'D11 D',
                      'avatar': null,
                    },
                  },
                ],
                'nextCursor': null,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(request.url.path, '/api/v1/community/posts/$post');
          return http.Response(
            jsonEncode({
              'id': post,
              'version': 2,
              'title': 'Text',
              'author': {
                'accountId': author,
                'displayName': 'D11 D',
                'avatar': null,
              },
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final page = await repo.feed(env, '3');
      expect(page.items.single.authorAccountId, author);
      expect((await repo.detail(post, '3')).id, post);
    },
  );

  test(
    'Like and Bookmark carry exact relation generation without a UI fixture',
    () async {
      var calls = 0;
      final repo = remote(
        MockClient((request) async {
          calls++;
          expect(
            request.headers['if-match'],
            calls == 1 ? '"interaction-0"' : '"interaction-1"',
          );
          expect(request.headers['x-environment-context-version'], '1');
          expect(request.url.path, '/api/v1/community/posts/$post/like');
          if (calls == 1) {
            return http.Response(
              jsonEncode({
                'postId': post,
                'kind': 'LIKE',
                'active': true,
                'version': 1,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response('', 204);
        }),
      );
      expect(await repo.setInteraction(post, '1', 'LIKE', 0, true), 1);
      expect(await repo.setInteraction(post, '1', 'LIKE', 1, false), isNull);
      expect(calls, 2);
    },
  );

  test('rejects invalid scope before network', () async {
    final repo = remote(
      MockClient((_) async => throw StateError('unexpected request')),
    );
    await expectLater(
      repo.feed('bad', '1'),
      throwsA(isA<CommunityReadContractException>()),
    );
    await expectLater(
      repo.setInteraction(post, '0', 'LIKE', 0, true),
      throwsA(isA<CommunityReadContractException>()),
    );
  });

  test('isolated D11 debug adapter sends only to port 3011', () async {
    final repo = CommunityReadRemoteRepository(
      BackendApiClient(
        config: BackendTransportConfig.fromValues(
          enabled: true,
          debugMode: true,
          d11TestInstance: true,
          baseUrl: 'http://127.0.0.1:3011/api/v1',
        ),
        httpClient: MockClient((request) async {
          expect(request.url.port, 3011);
          expect(request.url.path, '/api/v1/environments/$env/community/feed');
          return http.Response(
            jsonEncode({'items': [], 'nextCursor': null}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        readSessionToken: () async => 'a' * 64,
      ),
    );
    expect((await repo.feed(env, '1')).items, isEmpty);
  });
}
