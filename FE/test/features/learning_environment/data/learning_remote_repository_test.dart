import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/learning_environment/data/learning_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const day = '22222222-2222-4222-8222-222222222222';
  final progress = {
    'environmentId': env,
    'learningDayId': day,
    'learningDayOrdinal': '12',
    'goalTarget': 10,
    'pendingGoal': null,
    'distinctItemsToday': 3,
    'xpToday': 40,
    'goalCompleted': false,
    'streak': {'current': 2, 'longest': 5, 'atRisk': false},
    'dueCount': 4,
    'vocabularyStates': {
      'NOT_STUDIED': 1,
      'LEARNING': 2,
      'NEEDS_REVIEW': 3,
      'MASTERED': 4,
    },
  };
  final summary = {
    'id': env,
    'version': 1,
    'environmentEtag': '"environment-1"',
    'language': 'EN',
    'active': true,
    'currentGoal': 10,
    'pendingGoal': null,
    'pendingFromOrdinal': null,
    'goalVersion': 2,
    'goalEtag': '"goal-2"',
    'progress': progress,
  };

  test('E01 maps owned summary and progress without fixture values', () async {
    final repository = LearningRemoteRepository(
      _client((request) async {
        expect(request.url.path, '/api/v1/me/environments');
        expect(request.headers['authorization'], startsWith('Bearer '));
        return _json(200, [summary]);
      }),
    );
    final items = await repository.listEnvironments();
    expect(items.single.id, env);
    expect(items.single.progress.distinctItemsToday, 3);
    expect(items.single.progress.dueCount, 4);
    expect(items.single.progress.needsReviewCount, 3);
    expect(items.single.progress.masteredCount, 4);
    expect(items.single.goalEtag, '"goal-2"');
  });

  test('E02 E03 E04 and P01 carry exact headers and context', () async {
    final calls = <String>[];
    final repository = LearningRemoteRepository(
      _client((request) async {
        calls.add('${request.method} ${request.url.path}');
        if (request.method == 'POST') {
          expect(request.headers['idempotency-key'], 'create-1');
          expect(
            jsonDecode(request.body)['confirmedLearningZone'],
            'Asia/Ho_Chi_Minh',
          );
          return _json(201, {...summary}..remove('progress'));
        }
        if (request.method == 'PUT') {
          expect(jsonDecode(request.body)['expectedContextVersion'], '7');
          return _json(200, {'environmentId': env, 'contextVersion': '8'});
        }
        if (request.method == 'PATCH') {
          expect(request.headers['if-match'], '"goal-2"');
          return _json(
            200,
            {
              'currentGoal': 10,
              'pendingGoal': 20,
              'pendingFromOrdinal': '13',
              'version': 3,
            },
            headers: {'etag': '"goal-3"'},
          );
        }
        expect(request.headers['x-environment-context-version'], '8');
        return _json(200, progress);
      }),
    );
    final created = await repository.createEnvironment(
      language: 'EN',
      goal: 10,
      confirmedLearningZone: 'Asia/Ho_Chi_Minh',
      idempotencyKey: 'create-1',
    );
    expect(created.id, env);
    final switched = await repository.switchEnvironment(env, '7');
    expect(switched.contextVersion, '8');
    final goal = await repository.changeGoal(env, 20, '"goal-2"');
    expect(goal.pendingGoal, 20);
    expect(goal.etag, '"goal-3"');
    final overview = await repository.overview(env, '8');
    expect(overview.xpToday, 40);
    expect(calls, hasLength(4));
  });

  test('rejects a foreign progress projection', () async {
    final repository = LearningRemoteRepository(
      _client(
        (_) async => _json(200, [
          {
            ...summary,
            'progress': {...progress, 'environmentId': day},
          },
        ]),
      ),
    );
    await expectLater(
      repository.listEnvironments(),
      throwsA(isA<LearningContractException>()),
    );
  });

  test('E01 rejects a summary missing the resource version', () async {
    final withoutVersion = {...summary}..remove('version');
    final repository = LearningRemoteRepository(
      _client((_) async => _json(200, [withoutVersion])),
    );
    await expectLater(
      repository.listEnvironments(),
      throwsA(isA<LearningContractException>()),
    );
  });

  test('E04 rejects an ETag from another Goal version', () async {
    final repository = LearningRemoteRepository(
      _client(
        (_) async => _json(
          200,
          {
            'currentGoal': 10,
            'pendingGoal': 20,
            'pendingFromOrdinal': '13',
            'version': 3,
          },
          headers: {'etag': '"goal-13"'},
        ),
      ),
    );
    await expectLater(
      repository.changeGoal(env, 20, '"goal-2"'),
      throwsA(isA<LearningContractException>()),
    );
  });

  test('P02 maps overall totals only for the requested Environment', () async {
    final repository = LearningRemoteRepository(
      _client((request) async {
        expect(
          request.url.path,
          '/api/v1/environments/$env/progress/statistics',
        );
        expect(request.url.queryParameters['range'], 'overall');
        expect(request.headers['x-environment-context-version'], '8');
        return _json(200, {
          'environmentId': env,
          'range': 'overall',
          'savedItems': 5,
          'distinctPracticedItems': 4,
          'xpEarned': 80,
        });
      }),
    );
    final totals = await repository.statistics(env, '8');
    expect(totals.xpEarned, 80);
    expect(totals.distinctPracticedItems, 4);
  });
}

BackendApiClient _client(
  Future<http.Response> Function(http.Request) handler,
) => BackendApiClient(
  config: BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  ),
  httpClient: MockClient(handler),
  readSessionToken: () async => 'a' * 64,
);

http.Response _json(
  int status,
  Object body, {
  Map<String, String> headers = const {},
}) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json', ...headers},
);
