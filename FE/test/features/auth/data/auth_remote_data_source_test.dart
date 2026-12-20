import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/auth/data/auth_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  const accountId = '11111111-1111-4111-8111-111111111111';
  const sessionId = '22222222-2222-4222-8222-222222222222';
  final token = 'a' * 64;

  test('I10 sends explicit Remember Me and validates issued session', () async {
    late http.Request captured;
    final remote = AuthRemoteDataSource(
      BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            jsonEncode({
              'token': token,
              'accountId': accountId,
              'sessionId': sessionId,
              'absoluteExpiresAt': '2030-01-01T00:00:00.000Z',
            }),
            201,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    final issued = await remote.signIn(
      email: 'learner@example.test',
      password: 'sample password',
      rememberMe: false,
    );
    expect(captured.url.path, '/api/v1/sessions');
    expect(captured.headers.containsKey('authorization'), isFalse);
    expect(jsonDecode(captured.body), {
      'email': 'learner@example.test',
      'password': 'sample password',
      'rememberMe': false,
    });
    expect(issued.token, token);
    expect(issued.accountId, accountId);
    expect(issued.sessionId, sessionId);
  });

  test(
    'I11 rejects malformed context before it can authorize learning',
    () async {
      final remote = AuthRemoteDataSource(
        BackendApiClient(
          config: config,
          httpClient: MockClient(
            (_) async => http.Response(
              jsonEncode({
                'accountId': accountId,
                'sessionId': sessionId,
                'status': 'ACTIVE',
                'absoluteExpiresAt': '2030-01-01T00:00:00.000Z',
                'idleExpiresAt': '2030-01-01T00:00:00.000Z',
                'activeEnvironmentId': null,
                'contextVersion': 'not-a-version',
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
          readSessionToken: () async => token,
        ),
      );

      await expectLater(
        remote.currentSession(),
        throwsA(isA<AuthContractException>()),
      );
    },
  );

  test('I12 only accepts an empty 204 for confirmed remote logout', () async {
    final remote = AuthRemoteDataSource(
      BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/v1/me/session');
          expect(request.headers['authorization'], 'Bearer $token');
          return http.Response('', 204);
        }),
        readSessionToken: () async => token,
      ),
    );

    await remote.logout(allDevices: false, token: token);
  });

  test('I13 uses logout-all route with the current opaque session', () async {
    final remote = AuthRemoteDataSource(
      BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          expect(request.method, 'DELETE');
          expect(request.url.path, '/api/v1/me/sessions');
          expect(request.headers['authorization'], 'Bearer $token');
          return http.Response('', 204);
        }),
        readSessionToken: () async => token,
      ),
    );

    await remote.logout(allDevices: true, token: token);
  });
}
