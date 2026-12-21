import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/learning_environment/data/environment_deletion_remote_repository.dart';
import 'package:app_learning_language/features/learning_environment/domain/environment_deletion_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const target = '11111111-1111-4111-8111-111111111111';
  const replacement = '22222222-2222-4222-8222-222222222222';
  const receipt = '33333333-3333-4333-8333-333333333333';
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );

  test('reauth grant and E05 use exact scope, version, context and key', () async {
    var calls = 0;
    final repository = EnvironmentDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient((request) async {
          calls++;
          if (calls == 1) {
            expect(request.url.path, '/api/v1/me/reauthentications');
            expect(
              request.body,
              '{"password":"local-password","operationScope":"ENVIRONMENT_DELETE"}',
            );
            return http.Response(
              '{"grant":"${'b' * 64}","expiresAt":"2026-12-20T10:05:00.000Z"}',
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          expect(
            request.url.path,
            '/api/v1/me/environments/$target/deletion-confirmations',
          );
          expect(request.headers['if-match'], '"environment-2"');
          expect(request.headers['x-environment-context-version'], '3');
          expect(request.headers['idempotency-key'], 'intent-1');
          expect(
            request.body,
            '{"confirmDeletion":true,"replacementEnvironmentId":"$replacement","reauthenticationGrant":"${'b' * 64}"}',
          );
          return http.Response(
            '{"deletionId":"$receipt","environmentId":"$target","activeEnvironmentId":"$replacement","contextVersion":"4","status":"PENDING_ACTIVE_CLEANUP","acceptedAt":"2026-12-20T10:00:00.000Z","cleanupDueAt":"2026-12-21T10:00:00.000Z","completedAt":null}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );
    final grant = await repository.reauthenticate('local-password');
    final result = await repository.deleteEnvironment(
      environmentId: target,
      contextVersion: '3',
      etag: '"environment-2"',
      idempotencyKey: 'intent-1',
      grant: grant.grant,
      replacementEnvironmentId: replacement,
    );
    expect(result.environmentId, target);
    expect(result.activeEnvironmentId, replacement);
    expect(result.status, 'PENDING_ACTIVE_CLEANUP');
    expect(calls, 2);
  });

  test('invalid deletion version does not call Backend', () async {
    var calls = 0;
    final repository = EnvironmentDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient((_) async {
          calls++;
          return http.Response('', 200);
        }),
      ),
    );
    await expectLater(
      repository.deleteEnvironment(
        environmentId: target,
        contextVersion: '3',
        etag: '"goal-1"',
        idempotencyKey: 'intent-1',
        grant: 'b' * 64,
      ),
      throwsA(isA<EnvironmentDeletionContractException>()),
    );
    expect(calls, 0);
  });

  test('malformed or unconfirmed receipt is never treated as complete', () async {
    final repository = EnvironmentDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient(
          (_) async => http.Response(
            '{"deletionId":"$receipt","environmentId":"$target","activeEnvironmentId":null,"contextVersion":"4","status":"COMPLETE_ACTIVE","acceptedAt":"2026-12-20T10:00:00.000Z","cleanupDueAt":"2026-12-21T10:00:00.000Z","completedAt":null}',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );
    await expectLater(
      repository.deleteEnvironment(
        environmentId: target,
        contextVersion: '3',
        etag: '"environment-2"',
        idempotencyKey: 'intent-1',
        grant: 'b' * 64,
      ),
      throwsA(isA<EnvironmentDeletionContractException>()),
    );
  });

  test('receipt cannot claim a different active replacement', () async {
    final repository = EnvironmentDeletionRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient(
          (_) async => http.Response(
            '{"deletionId":"$receipt","environmentId":"$target","activeEnvironmentId":null,"contextVersion":"4","status":"PENDING_ACTIVE_CLEANUP","acceptedAt":"2026-12-20T10:00:00.000Z","cleanupDueAt":"2026-12-21T10:00:00.000Z","completedAt":null}',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      ),
    );
    await expectLater(
      repository.deleteEnvironment(
        environmentId: target,
        contextVersion: '3',
        etag: '"environment-2"',
        idempotencyKey: 'intent-1',
        grant: 'b' * 64,
        replacementEnvironmentId: replacement,
      ),
      throwsA(isA<EnvironmentDeletionContractException>()),
    );
  });
}
