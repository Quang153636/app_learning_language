import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/flashcard/data/study_remote_repository.dart';
import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const session = '22222222-2222-4222-8222-222222222222';
  const question = '33333333-3333-4333-8333-333333333333';
  const item = '44444444-4444-4444-8444-444444444444';

  test(
    'S01 sends scoped idempotent FLASHCARD intent and hides the back',
    () async {
      final repo = _repo((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/v1/environments/$env/study-sessions');
        expect(request.headers['x-environment-context-version'], '3');
        expect(request.headers['idempotency-key'], 'intent-1');
        expect(jsonDecode(request.body), {
          'mode': 'FLASHCARD',
          'sourceKind': 'ALL',
        });
        return _json(201, _session());
      });
      final result = await repo.start(env, '3', 'intent-1');
      expect(result.questions.single.front, 'Cup');
      expect(result.questions.single.back, isNull);
      expect(result.questions.single.revealed, false);
    },
  );

  test('S01 rejects an unrevealed back payload', () async {
    final repo = _repo(
      (_) async => _json(201, _session(questionOverride: {'back': 'Cái cốc'})),
    );
    await expectLater(
      repo.start(env, '3', 'intent-1'),
      throwsA(isA<StudyContractException>()),
    );
  });

  test('S01 Collection intent rejects a different returned source', () async {
    final repo = _repo((request) async {
      expect(jsonDecode(request.body), {
        'mode': 'FLASHCARD',
        'sourceKind': 'COLLECTION',
        'collectionId': item,
      });
      return _json(201, _session());
    });
    await expectLater(
      repo.start(env, '3', 'intent-1', collectionId: item),
      throwsA(isA<StudyContractException>()),
    );
  });

  test(
    'Quiz S01 exposes only frozen options, never the correct answer',
    () async {
      final repo = _repo((request) async {
        expect(jsonDecode(request.body), {'mode': 'QUIZ', 'sourceKind': 'ALL'});
        return _json(201, _quizSession());
      });
      final result = await repo.startQuiz(env, '3', 'quiz-intent');
      expect(result.mode, 'QUIZ');
      expect(result.questions.single.direction, 'TERM_TO_MEANING');
      expect(result.questions.single.options.map((option) => option.text), [
        'Cái cốc',
        'Cái bàn',
      ]);
      expect(result.questions.single.correctOptionId, isNull);
      expect(result.questions.single.correctAnswer, isNull);
    },
  );

  test('Quiz S01 rejects a leaked correct option before assessment', () async {
    final repo = _repo(
      (_) async =>
          _json(201, _quizSession(questionOverride: {'correctOptionId': item})),
    );
    await expectLater(
      repo.startQuiz(env, '3', 'quiz-intent'),
      throwsA(isA<StudyContractException>()),
    );
  });

  test('Quiz S03 sends one option and reads Backend scoring', () async {
    final repo = _repo((request) async {
      expect(request.method, 'PUT');
      expect(jsonDecode(request.body), {
        'optionId': item,
        'expectedVersion': 1,
      });
      return _json(200, {
        'assessmentId': '55555555-5555-4555-8555-555555555555',
        'questionId': question,
        'learningDayId': '66666666-6666-4666-8666-666666666666',
        'originalOrder': '1',
        'effectiveResult': 'POSITIVE',
        'version': 1,
        'selectedOptionId': item,
        'correctOptionId': item,
        'correctAnswer': 'Cái cốc',
        'isCorrect': true,
        'progress': {
          'distinctItemsToday': 1,
          'xpToday': 5,
          'goalCompleted': false,
          'vocabularyStatus': 'LEARNING',
          'nextDueOrdinal': '3',
        },
      });
    });
    final accepted = await repo.assessQuiz(session, question, '3', item, 1);
    expect(accepted.isCorrect, true);
    expect(accepted.correctAnswer, 'Cái cốc');
  });

  test('Quiz S02 accepts answer disclosure only after ANSWERED', () async {
    final repo = _repo((request) async {
      expect(request.method, 'GET');
      return _json(
        200,
        _quizSession(
          questionOverride: {
            'status': 'ANSWERED',
            'revealed': true,
            'version': 2,
            'selectedOptionId': item,
            'correctOptionId': item,
            'correctAnswer': 'Cái cốc',
            'isCorrect': true,
          },
        ),
      );
    });
    final result = await repo.read(session, env, '3');
    expect(result.questions.single.correctAnswer, 'Cái cốc');
    expect(result.questions.single.isCorrect, true);
  });

  test('S02 accepts redacted invalid question without content', () async {
    final repo = _repo(
      (_) async => _json(
        200,
        _session(
          questionOverride: {'status': 'INVALID', 'front': '', 'itemId': null},
        ),
      ),
    );
    final result = await repo.read(session, env, '3');
    expect(result.questions.single.status, 'INVALID');
    expect(result.questions.single.front, isEmpty);
  });

  test(
    'S02a reveals only the exact question and S03 uses returned version',
    () async {
      var requests = 0;
      final repo = _repo((request) async {
        requests++;
        expect(request.headers['x-environment-context-version'], '3');
        if (requests == 1) {
          expect(
            request.url.path,
            '/api/v1/study-sessions/$session/questions/$question/reveal',
          );
          expect(jsonDecode(request.body), {'expectedVersion': 1});
          return _json(200, {
            ..._question(),
            'revealed': true,
            'version': 2,
            'status': 'REVEALED',
            'back': 'Cái cốc',
            'readingText': null,
            'exampleTarget': null,
            'exampleVi': null,
          });
        }
        expect(request.method, 'PUT');
        expect(
          request.url.path,
          '/api/v1/study-sessions/$session/questions/$question/assessment',
        );
        expect(jsonDecode(request.body), {
          'rating': 'REMEMBERED',
          'expectedVersion': 2,
        });
        return _json(200, {
          'assessmentId': '55555555-5555-4555-8555-555555555555',
          'questionId': question,
          'learningDayId': '66666666-6666-4666-8666-666666666666',
          'originalOrder': '1',
          'effectiveResult': 'POSITIVE',
          'version': 1,
          'progress': {
            'distinctItemsToday': 1,
            'xpToday': 10,
            'goalCompleted': false,
            'vocabularyStatus': 'LEARNING',
            'nextDueOrdinal': '3',
          },
        });
      });
      final revealed = await repo.reveal(session, question, '3', 1);
      expect(revealed.back, 'Cái cốc');
      final accepted = await repo.assess(
        session,
        question,
        '3',
        StudyRating.remembered,
        revealed.version,
      );
      expect(accepted.questionId, question);
      expect(accepted.xpToday, 10);
    },
  );

  test('S02a rejects a different question identity', () async {
    final repo = _repo(
      (_) async => _json(200, {
        ..._question(),
        'id': item,
        'revealed': true,
        'back': 'Cái cốc',
        'version': 2,
      }),
    );
    await expectLater(
      repo.reveal(session, question, '3', 1),
      throwsA(isA<StudyContractException>()),
    );
  });

  test('S04/S05 and S06 use version and approved paths', () async {
    var requests = 0;
    final repo = _repo((request) async {
      requests++;
      if (requests == 1) {
        expect(request.url.path, '/api/v1/study-sessions/$session/pause');
        expect(jsonDecode(request.body), {'expectedVersion': 1});
        return _json(200, {
          ..._session(),
          'status': 'PAUSED',
          'version': 2,
          'assessedCount': 0,
        });
      }
      if (requests == 2) {
        expect(request.url.path, '/api/v1/study-sessions/$session/completion');
        return _json(200, {
          ..._session(),
          'status': 'COMPLETED',
          'version': 3,
          'assessedCount': 1,
        });
      }
      expect(request.method, 'DELETE');
      expect(request.headers['if-match'], '"study-3"');
      return http.Response('', 204);
    });
    expect((await repo.pause(session, env, '3', 1)).status, 'PAUSED');
    expect((await repo.complete(session, env, '3', 2)).assessedCount, 1);
    await repo.abandon(session, '3', 3);
  });

  test(
    'S07 maps scoped redacted history and signed cursor without content',
    () async {
      final repo = _repo((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/v1/environments/$env/practice-history');
        expect(request.url.queryParameters, {
          'limit': '20',
          'cursor': 'signed',
        });
        return _json(200, {
          'items': [
            {
              'assessmentId': item,
              'itemId': null,
              'redacted': true,
              'sessionId': session,
              'sessionStatus': 'COMPLETED',
              'mode': 'FLASHCARD',
              'learningDayId': env,
              'originalOrder': '7',
              'acceptedAt': '2026-12-20T00:00:00.000Z',
              'effectiveResult': 'POSITIVE',
              'rating': 'REMEMBERED',
              'materialVersion': 1,
            },
          ],
          'nextCursor': null,
          'hasMore': false,
        });
      });
      final page = await repo.history(env, '3', cursor: 'signed');
      expect(page.items.single.redacted, true);
      expect(page.items.single.itemId, isNull);
      expect(page.items.single.mode, 'FLASHCARD');
      expect(page.items.single.acceptedAt, DateTime.utc(2026, 12, 20));
      expect(page.hasMore, false);
    },
  );
}

Map<String, Object?> _question() => {
  'id': '33333333-3333-4333-8333-333333333333',
  'itemId': '44444444-4444-4444-8444-444444444444',
  'sequence': 1,
  'front': 'Cup',
  'revealed': false,
  'version': 1,
  'status': 'FROZEN',
};

Map<String, Object?> _session({
  Map<String, Object?> questionOverride = const {},
}) => {
  'id': '22222222-2222-4222-8222-222222222222',
  'environmentId': '11111111-1111-4111-8111-111111111111',
  'mode': 'FLASHCARD',
  'sourceKind': 'ALL',
  'sourceCollectionId': null,
  'status': 'ACTIVE',
  'version': 1,
  'questions': [
    {..._question(), ...questionOverride},
  ],
};

Map<String, Object?> _quizSession({
  Map<String, Object?> questionOverride = const {},
}) => {
  'id': '22222222-2222-4222-8222-222222222222',
  'environmentId': '11111111-1111-4111-8111-111111111111',
  'mode': 'QUIZ',
  'sourceKind': 'ALL',
  'sourceCollectionId': null,
  'status': 'ACTIVE',
  'version': 1,
  'questions': [
    {
      'id': '33333333-3333-4333-8333-333333333333',
      'sequence': 1,
      'front': 'Cup',
      'revealed': false,
      'version': 1,
      'status': 'FROZEN',
      'direction': 'TERM_TO_MEANING',
      'options': [
        {'id': '44444444-4444-4444-8444-444444444444', 'text': 'Cái cốc'},
        {'id': '77777777-7777-4777-8777-777777777777', 'text': 'Cái bàn'},
      ],
      ...questionOverride,
    },
  ],
};

StudyRemoteRepository _repo(
  Future<http.Response> Function(http.Request) handler,
) => StudyRemoteRepository(
  BackendApiClient(
    config: BackendTransportConfig.fromValues(
      baseUrl: 'http://127.0.0.1:3000/api/v1',
      debugMode: true,
      enabled: true,
    ),
    httpClient: MockClient(handler),
    readSessionToken: () async => 'a' * 64,
  ),
);

http.Response _json(int status, Object body) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);
