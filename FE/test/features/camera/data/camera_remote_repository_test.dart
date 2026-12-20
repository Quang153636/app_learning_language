import 'dart:convert';
import 'dart:typed_data';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/camera/data/camera_remote_repository.dart';
import 'package:app_learning_language/features/camera/domain/camera_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const environmentId = '11111111-1111-4111-8111-111111111111';
  const requestId = '22222222-2222-4222-8222-222222222222';
  const firstId = '33333333-3333-4333-8333-333333333333';
  const secondId = '44444444-4444-4444-8444-444444444444';
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  final requestState = {
    'requestId': requestId,
    'status': 'DETECTED',
    'version': 2,
    'generation': 1,
    'useExpiresAt': '2026-12-20T10:00:00.000Z',
    'cleanupDueAt': '2026-12-20T11:00:00.000Z',
    'width': 1024,
    'height': 1024,
    'selectedCandidateId': null,
    'failureCode': null,
    'candidates': [
      {
        'candidateId': firstId,
        'label': 'mug',
        'uncertainty': 'HIGH',
        'box': {'x1': 0.1, 'y1': 0.2, 'x2': 0.4, 'y2': 0.7},
      },
      {
        'candidateId': secondId,
        'label': 'mug',
        'uncertainty': 'HIGH',
        'box': {'x1': 0.5, 'y1': 0.3, 'x2': 0.8, 'y2': 0.9},
      },
    ],
  };

  test(
    'maps distinct same-label candidates and selects the exact ID',
    () async {
      final requests = <http.Request>[];
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/selections')) {
            return http.Response(
              jsonEncode({
                'requestId': requestId,
                'candidateId': secondId,
                'label': 'mug',
                'uncertainty': 'HIGH',
                'box': {'x1': 0.5, 'y1': 0.3, 'x2': 0.8, 'y2': 0.9},
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(requestState),
            request.method == 'POST' ? 202 : 200,
            headers: {'content-type': 'application/json'},
          );
        }),
        readSessionToken: () async => 'a' * 64,
      );
      final repository = CameraRemoteRepository(client);
      final submitted = await repository.submit(
        environmentId: environmentId,
        contextVersion: '3',
        intentKey: 'capture-1',
        imageBytes: Uint8List.fromList([0xff, 0xd8, 0xff, 0xd9]),
        mediaType: 'image/jpeg',
      );
      expect(submitted.candidates.map((c) => c.id), [firstId, secondId]);
      expect(submitted.candidates.last.box.x1, 0.5);
      final selected = await repository.select(requestId, '3', 2, secondId);
      expect(selected.id, secondId);
      expect(
        requests.last.body,
        '{"expectedVersion":2,"candidateId":"$secondId"}',
      );
      expect(requests.first.headers['x-environment-context-version'], '3');
      expect(
        String.fromCharCodes(requests.first.bodyBytes),
        contains('localFixturePurposeAccepted'),
      );
    },
  );

  test('rejects an out-of-range or zero-area provider box', () async {
    final invalid =
        jsonDecode(jsonEncode(requestState)) as Map<String, dynamic>;
    (invalid['candidates'] as List)[0]['box']['x2'] = 0.1;
    final repository = CameraRemoteRepository(
      BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(invalid),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
        readSessionToken: () async => 'a' * 64,
      ),
    );
    await expectLater(
      repository.read(requestId, '3'),
      throwsA(isA<CameraContractException>()),
    );
  });
}
