import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/vocabulary/data/vocabulary_draft_remote_repository.dart';
import 'package:app_learning_language/features/vocabulary/domain/vocabulary_draft_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const requestId = '22222222-2222-4222-8222-222222222222';
  const candidateId = '33333333-3333-4333-8333-333333333333';
  const draftId = '55555555-5555-4555-8555-555555555555';
  const environmentId = '11111111-1111-4111-8111-111111111111';
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  final draft = {
    'draftId': draftId,
    'status': 'READY',
    'version': 2,
    'generation': 1,
    'failureCode': null,
    'environmentId': environmentId,
    'language': 'KO',
    'sourceRequestId': requestId,
    'sourceCandidateId': candidateId,
    'sourceLabel': 'mug',
    'sourceBox': {'x1': 0.2, 'y1': 0.2, 'x2': 0.8, 'y2': 0.8},
    'content': {
      'term': '머그컵',
      'meaningVi': 'cốc có quai',
      'exampleTarget': '이것은 머그컵입니다.',
      'exampleVi': 'Đây là cốc có quai.',
      'contentVersion': 1,
      'readingText': null,
      'readingKind': null,
      'partOfSpeech': null,
    },
    'duplicateCandidates': [],
    'savedItemId': null,
  };

  test(
    'reads one original candidate and saves with explicit duplicate choice',
    () async {
      final requests = <http.Request>[];
      final client = BackendApiClient(
        config: config,
        httpClient: MockClient((request) async {
          requests.add(request);
          if (request.url.path.endsWith('/save')) {
            return http.Response(
              jsonEncode({
                'itemId': '66666666-6666-4666-8666-666666666666',
                'environmentId': environmentId,
                'term': '머그컵',
                'meaningVi': 'cốc có quai',
                'exampleTarget': '이것은 머그컵입니다.',
                'exampleVi': 'Đây là cốc có quai.',
                'readingText': null,
                'readingKind': null,
                'partOfSpeech': null,
                'contentVersion': 1,
                'materialVersion': 1,
                'savedAt': '2026-12-20T10:00:00.000Z',
                'replayed': false,
              }),
              201,
              headers: {'content-type': 'application/json'},
            );
          }
          return http.Response(
            jsonEncode(draft),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
        readSessionToken: () async => 'a' * 64,
      );
      final repository = VocabularyDraftRemoteRepository(client);
      final state = await repository.read(draftId, '3');
      expect(state.content?.term, '머그컵');
      expect(state.sourceCandidateId, candidateId);
      final saved = await repository.save(
        draftId,
        '3',
        2,
        requestId,
        candidateId,
        const DuplicateReview(
          decision: DuplicateDecision.createNew,
          reviewedCandidates: [],
        ),
        const [],
        'save-1',
      );
      expect(saved.replayed, isFalse);
      expect(saved.environmentId, environmentId);
      expect(requests.last.headers['idempotency-key'], 'save-1');
      final body = jsonDecode(requests.last.body) as Map<String, dynamic>;
      expect(body['sourceCandidateId'], candidateId);
      expect(body['duplicateReview']['decision'], 'CREATE_NEW');
    },
  );

  test('rejects a draft response whose source box has no area', () async {
    final bad = jsonDecode(jsonEncode(draft)) as Map<String, dynamic>;
    bad['sourceBox']['x2'] = 0.2;
    final repository = VocabularyDraftRemoteRepository(
      BackendApiClient(
        config: config,
        httpClient: MockClient(
          (_) async => http.Response(
            jsonEncode(bad),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
        readSessionToken: () async => 'a' * 64,
      ),
    );
    await expectLater(
      repository.read(draftId, '3'),
      throwsA(isA<VocabularyDraftContractException>()),
    );
  });
}
