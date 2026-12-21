import '../../../core/networking/backend_api_client.dart';
import '../domain/learning_repository.dart';

export '../domain/learning_repository.dart' show LearningContractException;

/// Strict maps for the selected E01-E04/P01-P02 local wire contracts.
final class LearningRemoteRepository implements LearningRepository {
  const LearningRemoteRepository(this._client);
  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _version = RegExp(r'^[1-9][0-9]*$');
  static final _goalTag = RegExp(r'^"goal-[1-9][0-9]*"$');
  static final _environmentTag = RegExp(r'^"environment-[1-9][0-9]*"$');

  @override
  Future<List<LearningEnvironment>> listEnvironments() async {
    final response = await _client.send(
      const BackendRequest(
        method: 'GET',
        path: '/me/environments',
        requiresSession: true,
      ),
    );
    if (response.status != 200 || response.data is! List) {
      throw const LearningContractException();
    }
    final items = (response.data as List)
        .map((value) => _environment(_map(value)))
        .toList();
    if (items.map((item) => item.id).toSet().length != items.length ||
        items.where((item) => item.active).length > 1) {
      throw const LearningContractException();
    }
    return items;
  }

  @override
  Future<CreatedEnvironment> createEnvironment({
    required String language,
    required int goal,
    String? confirmedLearningZone,
    required String idempotencyKey,
  }) async {
    if (!const {'EN', 'ZH', 'JA', 'KO'}.contains(language) ||
        !const {5, 10, 20}.contains(goal)) {
      throw const LearningContractException();
    }
    final body = <String, Object?>{'language': language, 'goal': goal};
    if (confirmedLearningZone != null) {
      body['confirmedLearningZone'] = confirmedLearningZone;
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/me/environments',
        requiresSession: true,
        idempotencyKey: idempotencyKey,
        jsonBody: body,
      ),
    );
    final data = _responseMap(response, 201);
    _validateSummaryFields(data);
    return CreatedEnvironment(
      _string(data, 'id', _uuid),
      _language(data),
      _boolean(data, 'active'),
    );
  }

  @override
  Future<ActiveSelection> switchEnvironment(
    String environmentId,
    String expectedContextVersion,
  ) async {
    if (!_uuid.hasMatch(environmentId) ||
        !_version.hasMatch(expectedContextVersion)) {
      throw const LearningContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'PUT',
        path: '/me/active-environment',
        requiresSession: true,
        jsonBody: {
          'environmentId': environmentId,
          'expectedContextVersion': expectedContextVersion,
        },
      ),
    );
    final data = _responseMap(response, 200);
    final result = ActiveSelection(
      _string(data, 'environmentId', _uuid),
      _string(data, 'contextVersion', _version),
    );
    if (result.environmentId != environmentId) {
      throw const LearningContractException();
    }
    return result;
  }

  @override
  Future<GoalChange> changeGoal(
    String environmentId,
    int goal,
    String goalEtag,
  ) async {
    if (!_uuid.hasMatch(environmentId) ||
        !const {5, 10, 20}.contains(goal) ||
        !_goalTag.hasMatch(goalEtag)) {
      throw const LearningContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'PATCH',
        path: '/me/environments/$environmentId/goal',
        requiresSession: true,
        ifMatch: goalEtag,
        jsonBody: {'goal': goal},
      ),
    );
    final data = _responseMap(response, 200);
    final etag = response.etag;
    if (etag == null || etag != '"goal-${_positive(data, 'version')}"') {
      throw const LearningContractException();
    }
    return GoalChange(
      currentGoal: _goal(data, 'currentGoal'),
      pendingGoal: _nullableGoal(data, 'pendingGoal'),
      etag: etag,
    );
  }

  @override
  Future<LearningProgress> overview(
    String environmentId,
    String contextVersion,
  ) async {
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/environments/$environmentId/progress/overview',
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
    final result = _progress(_responseMap(response, 200));
    if (result.environmentId != environmentId) {
      throw const LearningContractException();
    }
    return result;
  }

  @override
  Future<LearningStatistics> statistics(
    String environmentId,
    String contextVersion, {
    String range = 'overall',
  }) async {
    if (!const {'day', 'week', 'overall'}.contains(range)) {
      throw const LearningContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/environments/$environmentId/progress/statistics',
        requiresSession: true,
        contextVersion: contextVersion,
        query: {'range': range},
      ),
    );
    final data = _responseMap(response, 200);
    if (_string(data, 'environmentId', _uuid) != environmentId ||
        data['range'] != range) {
      throw const LearningContractException();
    }
    return LearningStatistics(
      environmentId: environmentId,
      savedItems: _nonnegative(data, 'savedItems'),
      distinctPracticedItems: _nonnegative(data, 'distinctPracticedItems'),
      xpEarned: _nonnegative(data, 'xpEarned'),
    );
  }

  static LearningEnvironment _environment(Map<String, dynamic> data) {
    _validateSummaryFields(data);
    final id = _string(data, 'id', _uuid);
    final progress = _progress(_map(data['progress']));
    if (progress.environmentId != id) throw const LearningContractException();
    final goalVersion = _positive(data, 'goalVersion');
    final goalEtag = _string(data, 'goalEtag', _goalTag);
    if (goalEtag != '"goal-$goalVersion"') {
      throw const LearningContractException();
    }
    return LearningEnvironment(
      id: id,
      language: _language(data),
      active: _boolean(data, 'active'),
      currentGoal: _goal(data, 'currentGoal'),
      pendingGoal: _nullableGoal(data, 'pendingGoal'),
      goalEtag: goalEtag,
      environmentEtag: _string(data, 'environmentEtag', _environmentTag),
      progress: progress,
    );
  }

  static void _validateSummaryFields(Map<String, dynamic> data) {
    final version = _positive(data, 'version');
    if (_string(data, 'environmentEtag', _environmentTag) !=
        '"environment-$version"') {
      throw const LearningContractException();
    }
    if (!data.containsKey('pendingFromOrdinal') ||
        (data['pendingFromOrdinal'] != null &&
            (data['pendingFromOrdinal'] is! String ||
                !_version.hasMatch(data['pendingFromOrdinal'] as String)))) {
      throw const LearningContractException();
    }
  }

  static LearningProgress _progress(Map<String, dynamic> data) {
    final states = _map(data['vocabularyStates']);
    final streak = _map(data['streak']);
    _nonnegative(streak, 'longest');
    _boolean(streak, 'atRisk');
    _boolean(data, 'goalCompleted');
    if (!_version.hasMatch(
          data['learningDayOrdinal'] is String
              ? data['learningDayOrdinal'] as String
              : '',
        ) ||
        !_uuid.hasMatch(
          data['learningDayId'] is String
              ? data['learningDayId'] as String
              : '',
        )) {
      throw const LearningContractException();
    }
    return LearningProgress(
      environmentId: _string(data, 'environmentId', _uuid),
      distinctItemsToday: _nonnegative(data, 'distinctItemsToday'),
      xpToday: _nonnegative(data, 'xpToday'),
      goalTarget: _goal(data, 'goalTarget'),
      pendingGoal: _nullableGoal(data, 'pendingGoal'),
      streakDays: _nonnegative(streak, 'current'),
      dueCount: _nonnegative(data, 'dueCount'),
      needsReviewCount: _nonnegative(states, 'NEEDS_REVIEW'),
      masteredCount: _nonnegative(states, 'MASTERED'),
      vocabularyTotal: [
        'NOT_STUDIED',
        'LEARNING',
        'NEEDS_REVIEW',
        'MASTERED',
      ].map((key) => _nonnegative(states, key)).fold(0, (a, b) => a + b),
    );
  }

  static Map<String, dynamic> _responseMap(
    BackendResponse response,
    int status,
  ) {
    if (response.status != status) throw const LearningContractException();
    return _map(response.data);
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) throw const LearningContractException();
    return value;
  }

  static String _string(Map<String, dynamic> data, String key, RegExp pattern) {
    final value = data[key];
    if (value is! String || !pattern.hasMatch(value)) {
      throw const LearningContractException();
    }
    return value;
  }

  static String _language(Map<String, dynamic> data) {
    final value = data['language'];
    if (!const {'EN', 'ZH', 'JA', 'KO'}.contains(value)) {
      throw const LearningContractException();
    }
    return value as String;
  }

  static bool _boolean(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! bool) throw const LearningContractException();
    return value;
  }

  static int _positive(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || value <= 0) throw const LearningContractException();
    return value;
  }

  static int _nonnegative(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || value < 0) throw const LearningContractException();
    return value;
  }

  static int _goal(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || !const {5, 10, 20}.contains(value)) {
      throw const LearningContractException();
    }
    return value;
  }

  static int? _nullableGoal(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value == null) return null;
    return _goal(data, key);
  }
}
