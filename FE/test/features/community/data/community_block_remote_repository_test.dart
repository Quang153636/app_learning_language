import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/community/data/community_block_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  const target = '11111111-1111-4111-8111-111111111111';
  const next = '22222222-2222-4222-8222-222222222222';
  CommunityBlockRemoteRepository remote(http.Client client, {String? token}) =>
      CommunityBlockRemoteRepository(
        BackendApiClient(
          config: config,
          httpClient: client,
          readSessionToken: () async => token ?? 'a' * 64,
        ),
      );

  test(
    'U14 lists active own blocks and reconciles exact inactive relation',
    () async {
      var calls = 0;
      final repository = remote(
        MockClient((request) async {
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/me/blocked-accounts');
          calls++;
          if (calls == 1) {
            expect(request.url.queryParameters, isEmpty);
            return http.Response(
              jsonEncode({
                'items': [
                  {'accountId': target, 'active': true, 'version': 2},
                ],
                'nextCursor': next,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(request.url.queryParameters, {'accountId': target});
          return http.Response(
            jsonEncode({
              'items': [
                {'accountId': target, 'active': false, 'version': 3},
              ],
              'nextCursor': null,
            }),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      final page = await repository.list();
      expect(page.items.single.active, true);
      expect(page.nextCursor, next);
      final exact = await repository.exact(target);
      expect(exact.active, false);
      expect(exact.version, 3);
    },
  );

  test(
    'U13a/U13b send relation version and require matching response',
    () async {
      var calls = 0;
      final repository = remote(
        MockClient((request) async {
          expect(request.url.path, '/api/v1/me/blocked-accounts/$target');
          expect(
            request.headers['if-match'],
            calls == 0 ? '"block-0"' : '"block-1"',
          );
          expect(request.body, isEmpty);
          calls++;
          if (calls == 1) {
            expect(request.method, 'PUT');
            return http.Response(
              jsonEncode({'accountId': target, 'active': true, 'version': 1}),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"block-1"',
              },
            );
          }
          expect(request.method, 'DELETE');
          return http.Response('', 204, headers: {'etag': '"block-2"'});
        }),
      );
      final blocked = await repository.block(target, 0);
      expect(blocked.version, 1);
      await repository.unblock(target, blocked.version);
      expect(calls, 2);
    },
  );

  test(
    'rejects malformed U14, invalid target and missing mutation ETag',
    () async {
      var calls = 0;
      final repository = remote(
        MockClient((request) async {
          calls++;
          if (request.method == 'GET') {
            return http.Response(
              jsonEncode({
                'items': [
                  {'accountId': target, 'active': false, 'version': 1},
                ],
                'nextCursor': null,
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode({'accountId': target, 'active': true, 'version': 1}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      await expectLater(
        repository.list(),
        throwsA(isA<CommunityBlockContractException>()),
      );
      await expectLater(
        repository.block('bad-id', 0),
        throwsA(isA<CommunityBlockContractException>()),
      );
      expect(calls, 1);
      await expectLater(
        repository.block(target, 0),
        throwsA(isA<CommunityBlockContractException>()),
      );
    },
  );

  test('propagates 412 without retrying a stale block request', () async {
    var calls = 0;
    final repository = remote(
      MockClient((_) async {
        calls++;
        return http.Response(
          jsonEncode({
            'type': 'about:blank',
            'title': 'Precondition Failed',
            'status': 412,
            'code': 'VERSION_CONFLICT',
            'correlationId': 'test',
            'retry': 'none',
          }),
          412,
          headers: {'content-type': 'application/problem+json'},
        );
      }),
    );
    await expectLater(
      repository.block(target, 1),
      throwsA(
        isA<BackendApiException>().having(
          (e) => e.kind,
          'kind',
          BackendFailureKind.preconditionFailed,
        ),
      ),
    );
    expect(calls, 1);
  });
}
