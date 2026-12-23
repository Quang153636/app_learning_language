import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/community/data/community_mutation_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const post = '22222222-2222-4222-8222-222222222222';
  const revision = '33333333-3333-4333-8333-333333333333';
  const key = '44444444-4444-4444-8444-444444444444';
  CommunityMutationRemoteRepository repo(http.Client client) =>
      CommunityMutationRemoteRepository(
        BackendApiClient(
          config: BackendTransportConfig.fromValues(
            enabled: true,
            debugMode: true,
            d11TestInstance: true,
            baseUrl: 'http://127.0.0.1:3011/api/v1',
          ),
          httpClient: client,
          readSessionToken: () async => 'a' * 64,
        ),
      );

  test(
    'Post submission carries original context and stable idempotency key',
    () async {
      var calls = 0;
      final remote = repo(
        MockClient((request) async {
          calls++;
          expect(request.url.port, 3011);
          expect(request.url.path, '/api/v1/environments/$env/community/posts');
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          expect(request.headers['x-environment-context-version'], '3');
          expect(request.headers['idempotency-key'], key);
          expect(jsonDecode(request.body), {
            'title': 'Lesson',
            'body': 'Synthetic',
          });
          return http.Response(
            jsonEncode({'id': post, 'visibility': 'PENDING', 'version': 1}),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      expect(
        await remote.createPost(env, '3', key, 'Lesson', 'Synthetic'),
        post,
      );
      expect(calls, 1);
    },
  );

  test(
    'Edit and deletion require exact target version; no silent retry',
    () async {
      var calls = 0;
      final remote = repo(
        MockClient((request) async {
          calls++;
          expect(request.headers['if-match'], '"post-2"');
          if (calls == 1) {
            expect(request.method, 'PATCH');
            return http.Response(
              jsonEncode({
                'id': revision,
                'status': 'PENDING',
                'revisionNo': 2,
                'version': 3,
              }),
              202,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(request.method, 'POST');
          expect(jsonDecode(request.body), {'confirmed': true});
          return http.Response('', 204);
        }),
      );
      expect(await remote.editPost(post, '1', 2, 'New', 'Text'), revision);
      await remote.deletePost(post, '1', 2);
      expect(calls, 2);
    },
  );

  test('Report reference and private receipt contain no target text', () async {
    var calls = 0;
    final remote = repo(
      MockClient((request) async {
        calls++;
        expect(request.headers['x-environment-context-version'], '1');
        if (calls == 1) {
          expect(request.url.path, '/api/v1/community/report-references');
          return http.Response(
            jsonEncode({
              'reference': 'a' * 64,
              'expiresAt': '2026-12-24T00:00:00.000Z',
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }
        expect(request.url.path, '/api/v1/community/reports');
        expect(jsonDecode(request.body)['reference'], 'a' * 64);
        return http.Response(
          jsonEncode({'id': revision, 'status': 'OPEN'}),
          202,
          headers: {'content-type': 'application/json'},
        );
      }),
    );
    final reference = await remote.issueReference(
      '1',
      'POST',
      post,
      1,
      revision,
    );
    expect(reference.token.length, 64);
    expect(
      await remote.reportReferenced(
        '1',
        'POST',
        reference.token,
        env,
        key,
        'SPAM',
      ),
      revision,
    );
    expect(calls, 2);
  });
}
