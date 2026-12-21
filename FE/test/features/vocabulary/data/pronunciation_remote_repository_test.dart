import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/vocabulary/data/pronunciation_remote_repository.dart';
import 'package:app_learning_language/features/vocabulary/domain/pronunciation_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../support/pcm_wav_fixture.dart';

void main() {
  const id = '11111111-1111-4111-8111-111111111111';
  const target = PronunciationTarget.item(id, 2);
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );

  test('V09 and V10 use exact target, version and context', () async {
    final calls = <http.Request>[];
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((request) async {
        calls.add(request);
        if (request.method == 'GET') {
          return http.Response(
            '{"status":"UNAVAILABLE","contentVersion":2,"playbackUrl":null,"failureCode":null}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }
        return http.Response(
          '{"status":"PROCESSING","contentVersion":2,"playbackUrl":null,"failureCode":null}',
          202,
          headers: {
            'content-type': 'application/json',
            'location': '/api/v1/pronunciations?itemId=$id&contentVersion=2',
          },
        );
      }),
      readSessionToken: () async => 'a' * 64,
    );
    final repository = PronunciationRemoteRepository(client);
    expect(
      (await repository.read(target, '3')).status,
      AudioStatus.unavailable,
    );
    expect(
      (await repository.request(target, '3')).status,
      AudioStatus.processing,
    );
    expect(
      calls.first.url.toString(),
      'http://127.0.0.1:3000/api/v1/pronunciations?itemId=$id&contentVersion=2',
    );
    expect(calls.last.method, 'POST');
    expect(calls.last.body, '{"itemId":"$id","contentVersion":2}');
    expect(calls.last.headers['x-environment-context-version'], '3');
    expect(calls.last.headers['authorization'], 'Bearer ${'a' * 64}');
  });

  test('AVAILABLE permits only its exact local playback reference', () async {
    final wav = pcmWavFixture();
    var audioCalls = 0;
    final client = BackendApiClient(
      config: config,
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/audio')) {
          audioCalls++;
          return http.Response.bytes(
            wav,
            200,
            headers: {'content-type': 'audio/wav'},
          );
        }
        return http.Response(
          '{"status":"AVAILABLE","contentVersion":2,"playbackUrl":"/api/v1/pronunciations/audio?itemId=$id&contentVersion=2","failureCode":null}',
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      readSessionToken: () async => 'a' * 64,
    );
    final repository = PronunciationRemoteRepository(client);
    final available = await repository.read(target, '3');
    expect(available.canPlay, isTrue);
    expect(await repository.fetchAudio(target, '3', available), wav);
    expect(audioCalls, 1);
  });

  test(
    'wrong playback target or version is rejected before audio fetch',
    () async {
      var audioCalls = 0;
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/audio')) audioCalls++;
          return http.Response(
            '{"status":"AVAILABLE","contentVersion":2,"playbackUrl":"/api/v1/pronunciations/audio?itemId=22222222-2222-4222-8222-222222222222&contentVersion=2","failureCode":null}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        readSessionToken: () async => 'a' * 64,
      );
      final repository = PronunciationRemoteRepository(client);
      await expectLater(
        repository.read(target, '3'),
        throwsA(isA<PronunciationContractException>()),
      );
      expect(audioCalls, 0);
    },
  );
}
