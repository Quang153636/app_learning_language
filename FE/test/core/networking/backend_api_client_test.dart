import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'dart:typed_data';

import '../../support/pcm_wav_fixture.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );

  test(
    'authorized local WAV uses the shared session and context headers',
    () async {
      late http.Request captured;
      final wav = pcmWavFixture();
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response.bytes(
            wav,
            200,
            headers: {'content-type': 'audio/wav'},
          );
        }),
        readSessionToken: () async => 'a' * 64,
      );
      final bytes = await client.sendAudio(
        const BackendRequest(
          method: 'GET',
          path: '/pronunciations/audio',
          query: {'itemId': 'item-1', 'contentVersion': '2'},
          requiresSession: true,
          contextVersion: '3',
        ),
      );
      expect(bytes, wav);
      expect(captured.headers['authorization'], 'Bearer ${'a' * 64}');
      expect(captured.headers['x-environment-context-version'], '3');
      expect(captured.headers['accept'], 'audio/wav, application/problem+json');
    },
  );

  test(
    'binary transport rejects non-WAV response without leaking payload',
    () async {
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response.bytes(
            Uint8List.fromList([1, 2, 3]),
            200,
            headers: {'content-type': 'text/plain'},
          ),
        ),
        readSessionToken: () async => 'a' * 64,
      );
      await expectLater(
        client.sendAudio(
          const BackendRequest(
            method: 'GET',
            path: '/pronunciations/audio',
            requiresSession: true,
          ),
        ),
        throwsA(
          isA<BackendApiException>().having(
            (error) => error.kind,
            'kind',
            BackendFailureKind.invalidResponse,
          ),
        ),
      );
    },
  );

  test(
    'binary transport rejects a fake RIFF header with no PCM chunks',
    () async {
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response.bytes(
            Uint8List.fromList([
              ...'RIFF'.codeUnits,
              ...List<int>.filled(4, 0),
              ...'WAVE'.codeUnits,
              ...List<int>.filled(32, 0),
            ]),
            200,
            headers: {'content-type': 'audio/wav'},
          ),
        ),
        readSessionToken: () async => 'a' * 64,
      );
      await expectLater(
        client.sendAudio(
          const BackendRequest(
            method: 'GET',
            path: '/pronunciations/audio',
            requiresSession: true,
          ),
        ),
        throwsA(
          isA<BackendApiException>().having(
            (error) => error.kind,
            'kind',
            BackendFailureKind.invalidResponse,
          ),
        ),
      );
    },
  );

  test('sends a scoped multipart image with contract headers', () async {
    late http.Request captured;
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response(
          '{"requestId":"r-1"}',
          202,
          headers: {'content-type': 'application/json'},
        );
      }),
      readSessionToken: () async => 'a' * 64,
    );
    final response = await client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/e-1/camera-requests',
        requiresSession: true,
        contextVersion: '3',
        idempotencyKey: 'capture-1',
        multipartBody: BackendMultipartBody(
          fields: const {'localFixturePurposeAccepted': 'true'},
          bytes: Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xD9]),
          filename: 'capture.jpg',
          mediaType: 'image/jpeg',
        ),
      ),
    );
    expect(
      captured.headers['content-type'],
      startsWith('multipart/form-data; boundary='),
    );
    expect(captured.headers['authorization'], 'Bearer ${'a' * 64}');
    expect(captured.headers['x-environment-context-version'], '3');
    expect(captured.headers['idempotency-key'], 'capture-1');
    final multipartWire = String.fromCharCodes(captured.bodyBytes);
    expect(multipartWire, contains('name="localFixturePurposeAccepted"'));
    expect(multipartWire, contains('name="image"; filename="capture.jpg"'));
    expect(multipartWire.toLowerCase(), contains('content-type: image/jpeg'));
    expect(response.status, 202);
  });

  test('allows the C04 cancellation version body on DELETE', () async {
    late http.Request captured;
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((request) async {
        captured = request;
        return http.Response('', 204);
      }),
      readSessionToken: () async => 'a' * 64,
    );
    final response = await client.send(
      const BackendRequest(
        method: 'DELETE',
        path: '/camera-requests/request-1',
        requiresSession: true,
        contextVersion: '3',
        jsonBody: {'expectedVersion': 2},
      ),
    );
    expect(captured.body, '{"expectedVersion":2}');
    expect(response.status, 204);
  });

  test(
    'sends only typed contract headers and decodes a JSON response',
    () async {
      late http.Request captured;
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          captured = request;
          return http.Response(
            '{"id":"environment-1"}',
            201,
            headers: {
              'content-type': 'application/json; charset=utf-8',
              'etag': '"environment-1"',
              'x-correlation-id': 'request-1',
            },
          );
        }),
        readSessionToken: () async => 'a' * 64,
      );

      final response = await client.send(
        const BackendRequest(
          method: 'POST',
          path: '/me/environments',
          requiresSession: true,
          contextVersion: '7',
          idempotencyKey: 'new-intent-1',
          ifMatch: '"environment-1"',
          jsonBody: {'language': 'EN', 'goal': 5},
        ),
      );

      expect(
        captured.url.toString(),
        'http://127.0.0.1:3000/api/v1/me/environments',
      );
      expect(captured.headers['authorization'], 'Bearer ${'a' * 64}');
      expect(captured.headers['x-environment-context-version'], '7');
      expect(captured.headers['idempotency-key'], 'new-intent-1');
      expect(captured.headers['if-match'], '"environment-1"');
      expect(captured.headers['content-type'], startsWith('application/json'));
      expect(
        captured.headers['accept'],
        'application/json, application/problem+json',
      );
      expect(captured.body, '{"language":"EN","goal":5}');
      expect(response.status, 201);
      expect(response.data, {'id': 'environment-1'});
      expect(response.etag, '"environment-1"');
      expect(response.correlationId, 'request-1');
    },
  );

  test(
    'rejects a successful JSON scalar outside the selected DTO shapes',
    () async {
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response(
            '"unexpected scalar"',
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );

      expect(
        () => client.send(
          const BackendRequest(method: 'GET', path: '/health/live'),
        ),
        throwsA(
          isA<BackendApiException>().having(
            (error) => error.kind,
            'kind',
            BackendFailureKind.invalidResponse,
          ),
        ),
      );
    },
  );

  test('maps a valid problem and rejects malformed problem metadata', () async {
    final valid = BackendApiClient(
      config: config,
      httpClient: MockClient(
        (_) async => http.Response(
          '{"type":"about:blank","title":"Precondition Failed","status":412,'
          '"code":"VERSION_CONFLICT","correlationId":"c-1","retry":"none"}',
          412,
          headers: {'content-type': 'application/problem+json'},
        ),
      ),
    );
    await expectLater(
      valid.send(const BackendRequest(method: 'GET', path: '/me/session')),
      throwsA(
        isA<BackendApiException>()
            .having(
              (error) => error.kind,
              'kind',
              BackendFailureKind.preconditionFailed,
            )
            .having((error) => error.code, 'code', 'VERSION_CONFLICT')
            .having((error) => error.correlationId, 'correlation', 'c-1'),
      ),
    );

    final malformed = BackendApiClient(
      config: config,
      httpClient: MockClient(
        (_) async => http.Response(
          '{"status":409,"code":3}',
          409,
          headers: {'content-type': 'application/problem+json'},
        ),
      ),
    );
    await expectLater(
      malformed.send(const BackendRequest(method: 'GET', path: '/me/session')),
      throwsA(
        isA<BackendApiException>().having(
          (error) => error.kind,
          'kind',
          BackendFailureKind.invalidResponse,
        ),
      ),
    );
  });

  test(
    'fails closed when the session reader fails without exposing its error',
    () async {
      var sent = false;
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((_) async {
          sent = true;
          return http.Response('{}', 200);
        }),
        readSessionToken: () async =>
            throw StateError('secret-bearing-store-error'),
      );

      await expectLater(
        client.send(
          const BackendRequest(
            method: 'GET',
            path: '/me/session',
            requiresSession: true,
          ),
        ),
        throwsA(
          isA<BackendApiException>()
              .having(
                (error) => error.kind,
                'kind',
                BackendFailureKind.sessionUnavailable,
              )
              .having(
                (error) => error.toString().contains('secret-bearing'),
                'redacted',
                false,
              ),
        ),
      );
      expect(sent, isFalse);
    },
  );

  test('rejects a scalar command body before sending it', () async {
    var sent = false;
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((_) async {
        sent = true;
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      client.send(
        const BackendRequest(
          method: 'POST',
          path: '/sessions',
          jsonBody: 'unexpected scalar',
        ),
      ),
      throwsA(
        isA<BackendApiException>().having(
          (error) => error.kind,
          'kind',
          BackendFailureKind.invalidRequest,
        ),
      ),
    );
    expect(sent, isFalse);
  });

  test('times out a command once and marks its outcome unknown', () async {
    final shortDeadline = BackendTransportConfig.fromValues(
      enabled: true,
      debugMode: true,
      baseUrl: 'http://127.0.0.1:3000/api/v1',
      requestTimeout: const Duration(milliseconds: 20),
    );
    var attempts = 0;
    final client = BackendApiClient(
      config: shortDeadline,
      httpClient: MockClient((_) async {
        attempts++;
        await Future<void>.delayed(const Duration(milliseconds: 100));
        return http.Response(
          '{}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
    );

    await expectLater(
      client.send(
        const BackendRequest(
          method: 'POST',
          path: '/me/environments',
          idempotencyKey: 'intent-1',
          jsonBody: {'language': 'EN'},
        ),
      ),
      throwsA(
        isA<BackendApiException>()
            .having((error) => error.kind, 'kind', BackendFailureKind.timeout)
            .having((error) => error.outcomeUnknown, 'unknown outcome', true),
      ),
    );
    expect(attempts, 1);
  });

  test('maps unauthenticated problem without retaining its detail', () async {
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient(
        (_) async => http.Response(
          '{"type":"about:blank","title":"Unauthorized","status":401,'
          '"detail":"private test detail","code":"SESSION_EXPIRED",'
          '"correlationId":"c-2","retry":"none"}',
          401,
          headers: {'content-type': 'application/problem+json'},
        ),
      ),
    );

    await expectLater(
      client.send(const BackendRequest(method: 'GET', path: '/me/session')),
      throwsA(
        isA<BackendApiException>()
            .having(
              (error) => error.kind,
              'kind',
              BackendFailureKind.unauthenticated,
            )
            .having((error) => error.code, 'code', 'SESSION_EXPIRED')
            .having(
              (error) => error.toString().contains('private test detail'),
              'redacted',
              false,
            ),
      ),
    );
  });

  test('accepts an empty 204 response without JSON decoding', () async {
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((_) async => http.Response('', 204)),
    );
    final response = await client.send(
      const BackendRequest(method: 'DELETE', path: '/me/session'),
    );
    expect(response.status, 204);
    expect(response.data, isNull);
  });

  test('rejects an unsafe problem code before it reaches error text', () async {
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient(
        (_) async => http.Response(
          '{"type":"about:blank","title":"Conflict","status":409,'
          '"code":"secret payload","correlationId":"c-3","retry":"none"}',
          409,
          headers: {'content-type': 'application/problem+json'},
        ),
      ),
    );

    await expectLater(
      client.send(const BackendRequest(method: 'GET', path: '/me/session')),
      throwsA(
        isA<BackendApiException>()
            .having(
              (error) => error.kind,
              'kind',
              BackendFailureKind.invalidResponse,
            )
            .having(
              (error) => error.toString().contains('secret payload'),
              'redacted',
              false,
            ),
      ),
    );
  });

  test(
    'keeps a 403 account restriction distinct from a server failure',
    () async {
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response(
            '{"type":"about:blank","title":"Forbidden","status":403,'
            '"code":"ACCOUNT_RESTRICTED","correlationId":"c-4","retry":"none"}',
            403,
            headers: {'content-type': 'application/problem+json'},
          ),
        ),
      );

      await expectLater(
        client.send(const BackendRequest(method: 'GET', path: '/me/session')),
        throwsA(
          isA<BackendApiException>()
              .having(
                (error) => error.kind,
                'kind',
                BackendFailureKind.forbidden,
              )
              .having((error) => error.code, 'code', 'ACCOUNT_RESTRICTED'),
        ),
      );
    },
  );

  test(
    'protected calls fail closed before B3 supplies a session reader',
    () async {
      var sent = false;
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((_) async {
          sent = true;
          return http.Response('{}', 200);
        }),
      );
      await expectLater(
        client.send(
          const BackendRequest(
            method: 'GET',
            path: '/me/environments',
            requiresSession: true,
          ),
        ),
        throwsA(
          isA<BackendApiException>().having(
            (error) => error.kind,
            'kind',
            BackendFailureKind.sessionUnavailable,
          ),
        ),
      );
      expect(sent, isFalse);
    },
  );
}
