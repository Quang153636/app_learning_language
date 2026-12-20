import '../../../core/networking/backend_api_client.dart';
import '../domain/study_repository.dart';

final class StudyRemoteRepository implements StudyRepository {
  const StudyRemoteRepository(this._client);
  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _context = RegExp(r'^[1-9][0-9]*$');

  @override
  Future<StudyHistoryPage> history(
    String environmentId,
    String contextVersion, {
    String? cursor,
    int limit = 20,
  }) async {
    _scope(environmentId, contextVersion);
    if (limit < 1 || limit > 50 || (cursor != null && cursor.isEmpty)) {
      throw const StudyContractException();
    }
    final data = _response(
      await _client.send(
        BackendRequest(
          method: 'GET',
          path: '/environments/$environmentId/practice-history',
          requiresSession: true,
          contextVersion: contextVersion,
          query: {'limit': '$limit', 'cursor': ?cursor},
        ),
      ),
      200,
    );
    final raw = data['items'];
    if (raw is! List || raw.length > limit) {
      throw const StudyContractException();
    }
    final items = raw.map((value) {
      final row = _map(value);
      final redacted = _bool(row, 'redacted');
      final item = row['itemId'];
      if ((redacted && item != null) ||
          (!redacted && (item is! String || !_uuid.hasMatch(item))) ||
          !RegExp(r'^[1-9][0-9]*$').hasMatch(_string(row, 'originalOrder')) ||
          !const {
            'POSITIVE',
            'NEGATIVE',
          }.contains(_string(row, 'effectiveResult')) ||
          !const {'FLASHCARD', 'QUIZ'}.contains(_string(row, 'mode')) ||
          !RegExp(r'Z$').hasMatch(_string(row, 'acceptedAt')) ||
          DateTime.tryParse(_string(row, 'acceptedAt')) == null) {
        throw const StudyContractException();
      }
      _string(row, 'learningDayId', _uuid);
      _int(row, 'materialVersion');
      _string(row, 'sessionStatus');
      return StudyHistoryEntry(
        assessmentId: _string(row, 'assessmentId', _uuid),
        itemId: item as String?,
        redacted: redacted,
        sessionId: _string(row, 'sessionId', _uuid),
        originalOrder: _string(row, 'originalOrder'),
        effectiveResult: _string(row, 'effectiveResult'),
        mode: _string(row, 'mode'),
        acceptedAt: DateTime.parse(_string(row, 'acceptedAt')),
      );
    }).toList();
    final hasMore = _bool(data, 'hasMore');
    final next = data['nextCursor'];
    if (items.map((e) => e.assessmentId).toSet().length != items.length ||
        hasMore != (next is String && next.isNotEmpty) ||
        (!hasMore && next != null)) {
      throw const StudyContractException();
    }
    return StudyHistoryPage(
      items: items,
      hasMore: hasMore,
      nextCursor: next as String?,
    );
  }

  @override
  Future<StudySession> start(
    String environmentId,
    String contextVersion,
    String idempotencyKey, {
    String? collectionId,
  }) async {
    _scope(environmentId, contextVersion);
    if (idempotencyKey.isEmpty ||
        (collectionId != null && !_uuid.hasMatch(collectionId))) {
      throw const StudyContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/study-sessions',
        requiresSession: true,
        contextVersion: contextVersion,
        idempotencyKey: idempotencyKey,
        jsonBody: <String, Object?>{
          'mode': 'FLASHCARD',
          'sourceKind': collectionId == null ? 'ALL' : 'COLLECTION',
          'collectionId': ?collectionId,
        },
      ),
    );
    return _session(
      _response(response, 201),
      environmentId,
      expectedCollectionId: collectionId,
      expectedMode: 'FLASHCARD',
    );
  }

  @override
  Future<StudySession> startQuiz(
    String environmentId,
    String contextVersion,
    String idempotencyKey, {
    String? collectionId,
  }) async {
    _scope(environmentId, contextVersion);
    if (idempotencyKey.isEmpty ||
        (collectionId != null && !_uuid.hasMatch(collectionId))) {
      throw const StudyContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/study-sessions',
        requiresSession: true,
        contextVersion: contextVersion,
        idempotencyKey: idempotencyKey,
        jsonBody: <String, Object?>{
          'mode': 'QUIZ',
          'sourceKind': collectionId == null ? 'ALL' : 'COLLECTION',
          'collectionId': ?collectionId,
        },
      ),
    );
    return _session(
      _response(response, 201),
      environmentId,
      expectedCollectionId: collectionId,
      expectedMode: 'QUIZ',
    );
  }

  @override
  Future<StudySession> read(
    String sessionId,
    String environmentId,
    String contextVersion,
  ) async {
    _id(sessionId);
    _scope(environmentId, contextVersion);
    return _session(
      _response(
        await _client.send(
          BackendRequest(
            method: 'GET',
            path: '/study-sessions/$sessionId',
            requiresSession: true,
            contextVersion: contextVersion,
          ),
        ),
        200,
      ),
      environmentId,
      expectedId: sessionId,
    );
  }

  @override
  Future<StudyQuestion> reveal(
    String sessionId,
    String questionId,
    String contextVersion,
    int expectedVersion,
  ) async {
    _id(sessionId);
    _id(questionId);
    _version(expectedVersion);
    _contextVersion(contextVersion);
    final result = _question(
      _response(
        await _client.send(
          BackendRequest(
            method: 'POST',
            path: '/study-sessions/$sessionId/questions/$questionId/reveal',
            requiresSession: true,
            contextVersion: contextVersion,
            jsonBody: <String, Object?>{'expectedVersion': expectedVersion},
          ),
        ),
        200,
      ),
      'FLASHCARD',
    );
    if (result.id != questionId || !result.revealed || result.back == null) {
      throw const StudyContractException();
    }
    return result;
  }

  @override
  Future<StudyAssessment> assess(
    String sessionId,
    String questionId,
    String contextVersion,
    StudyRating rating,
    int expectedVersion,
  ) async {
    _id(sessionId);
    _id(questionId);
    _version(expectedVersion);
    _contextVersion(contextVersion);
    final data = _response(
      await _client.send(
        BackendRequest(
          method: 'PUT',
          path: '/study-sessions/$sessionId/questions/$questionId/assessment',
          requiresSession: true,
          contextVersion: contextVersion,
          jsonBody: <String, Object?>{
            'rating': rating == StudyRating.remembered
                ? 'REMEMBERED'
                : 'NOT_REMEMBERED',
            'expectedVersion': expectedVersion,
          },
        ),
      ),
      200,
    );
    return _assessment(data, questionId, quiz: false);
  }

  @override
  Future<StudyAssessment> assessQuiz(
    String sessionId,
    String questionId,
    String contextVersion,
    String optionId,
    int expectedVersion,
  ) async {
    _id(sessionId);
    _id(questionId);
    _id(optionId);
    _version(expectedVersion);
    _contextVersion(contextVersion);
    final data = _response(
      await _client.send(
        BackendRequest(
          method: 'PUT',
          path: '/study-sessions/$sessionId/questions/$questionId/assessment',
          requiresSession: true,
          contextVersion: contextVersion,
          jsonBody: <String, Object?>{
            'optionId': optionId,
            'expectedVersion': expectedVersion,
          },
        ),
      ),
      200,
    );
    return _assessment(data, questionId, quiz: true, optionId: optionId);
  }

  StudyAssessment _assessment(
    Map<String, Object?> data,
    String questionId, {
    required bool quiz,
    String? optionId,
  }) {
    if (_string(data, 'questionId', _uuid) != questionId ||
        !_uuid.hasMatch(_string(data, 'learningDayId', _uuid)) ||
        !RegExp(r'^(0|[1-9][0-9]*)$')
            .hasMatch(_string(data, 'originalOrder'))) {
      throw const StudyContractException();
    }
    final progress = _map(data['progress']);
    final result = _string(data, 'effectiveResult');
    if (!const {'POSITIVE', 'NEGATIVE'}.contains(result)) {
      throw const StudyContractException();
    }
    String? selectedOptionId, correctOptionId, correctAnswer;
    bool? isCorrect;
    if (quiz) {
      selectedOptionId = _string(data, 'selectedOptionId', _uuid);
      correctOptionId = _string(data, 'correctOptionId', _uuid);
      correctAnswer = _string(data, 'correctAnswer');
      isCorrect = _bool(data, 'isCorrect');
      if (selectedOptionId != optionId ||
          isCorrect != (selectedOptionId == correctOptionId) ||
          isCorrect != (result == 'POSITIVE')) {
        throw const StudyContractException();
      }
    } else if (data.containsKey('selectedOptionId') ||
        data.containsKey('correctOptionId') ||
        data.containsKey('correctAnswer') ||
        data.containsKey('isCorrect')) {
      throw const StudyContractException();
    }
    return StudyAssessment(
      id: _string(data, 'assessmentId', _uuid),
      questionId: questionId,
      effectiveResult: result,
      version: _int(data, 'version'),
      distinctItemsToday: _int(progress, 'distinctItemsToday', min: 0),
      xpToday: _int(progress, 'xpToday', min: 0),
      goalCompleted: _bool(progress, 'goalCompleted'),
      vocabularyStatus: _string(progress, 'vocabularyStatus'),
      selectedOptionId: selectedOptionId,
      correctOptionId: correctOptionId,
      correctAnswer: correctAnswer,
      isCorrect: isCorrect,
    );
  }

  @override
  Future<StudySession> pause(
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  ) => _statusChange(
    'pause',
    'PAUSED',
    sessionId,
    environmentId,
    contextVersion,
    expectedVersion,
  );

  @override
  Future<StudySession> complete(
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  ) => _statusChange(
    'completion',
    'COMPLETED',
    sessionId,
    environmentId,
    contextVersion,
    expectedVersion,
  );

  Future<StudySession> _statusChange(
    String path,
    String status,
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  ) async {
    _id(sessionId);
    _scope(environmentId, contextVersion);
    _version(expectedVersion);
    final result = _session(
      _response(
        await _client.send(
          BackendRequest(
            method: 'POST',
            path: '/study-sessions/$sessionId/$path',
            requiresSession: true,
            contextVersion: contextVersion,
            jsonBody: <String, Object?>{'expectedVersion': expectedVersion},
          ),
        ),
        200,
      ),
      environmentId,
      expectedId: sessionId,
    );
    if (result.status != status || result.assessedCount == null) {
      throw const StudyContractException();
    }
    return result;
  }

  @override
  Future<void> abandon(
    String sessionId,
    String contextVersion,
    int expectedVersion,
  ) async {
    _id(sessionId);
    _contextVersion(contextVersion);
    _version(expectedVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'DELETE',
        path: '/study-sessions/$sessionId',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: '"study-$expectedVersion"',
      ),
    );
    if (response.status != 204 || response.data != null) {
      throw const StudyContractException();
    }
  }

  StudySession _session(
    Map<String, Object?> data,
    String environmentId, {
    String? expectedId,
    String? expectedCollectionId,
    String? expectedMode,
  }) {
    final id = _string(data, 'id', _uuid);
    final mode = _string(data, 'mode');
    final source = _string(data, 'sourceKind');
    final sourceCollection = data['sourceCollectionId'];
    if (id != expectedId && expectedId != null ||
        _string(data, 'environmentId', _uuid) != environmentId ||
        !const {'FLASHCARD', 'QUIZ'}.contains(mode) ||
        (expectedMode != null && mode != expectedMode) ||
        !const {'ALL', 'COLLECTION'}.contains(source) ||
        (source == 'ALL' && sourceCollection != null) ||
        (source == 'COLLECTION' &&
            (sourceCollection is! String ||
                !_uuid.hasMatch(sourceCollection))) ||
        (expectedCollectionId != null &&
            sourceCollection != expectedCollectionId) ||
        (expectedCollectionId == null &&
            expectedId == null &&
            source != 'ALL') ||
        !const {
          'ACTIVE',
          'PAUSED',
          'COMPLETED',
          'ABANDONED',
          'INVALID',
        }.contains(_string(data, 'status'))) {
      throw const StudyContractException();
    }
    final rawQuestions = data['questions'];
    if (rawQuestions is! List || rawQuestions.length > 20) {
      throw const StudyContractException();
    }
    final questions = rawQuestions
        .map((e) => _question(_map(e), mode))
        .toList();
    if (questions.map((e) => e.id).toSet().length != questions.length ||
        questions.map((e) => e.sequence).toSet().length != questions.length) {
      throw const StudyContractException();
    }
    questions.sort((a, b) => a.sequence.compareTo(b.sequence));
    return StudySession(
      id: id,
      environmentId: environmentId,
      mode: mode,
      status: _string(data, 'status'),
      version: _int(data, 'version'),
      questions: questions,
      assessedCount: data.containsKey('assessedCount')
          ? _int(data, 'assessedCount', min: 0)
          : null,
    );
  }

  StudyQuestion _question(Map<String, Object?> data, String mode) {
    final revealed = _bool(data, 'revealed');
    final back = data['back'];
    final status = _string(data, 'status');
    if (!const {'FROZEN', 'REVEALED', 'ANSWERED', 'INVALID'}.contains(status)) {
      throw const StudyContractException();
    }
    final invalid = status == 'INVALID';
    final front = data['front'];
    if (front is! String ||
        (!invalid && front.isEmpty) ||
        (invalid && (front.isNotEmpty || data['itemId'] != null))) {
      throw const StudyContractException();
    }
    if (mode == 'QUIZ') {
      if (invalid) {
        if (revealed ||
            data.containsKey('direction') ||
            data.containsKey('options') ||
            data.containsKey('correctAnswer')) {
          throw const StudyContractException();
        }
        return StudyQuestion(
          id: _string(data, 'id', _uuid),
          itemId: null,
          sequence: _int(data, 'sequence'),
          front: front,
          revealed: false,
          version: _int(data, 'version'),
          status: status,
        );
      }
      final direction = _string(data, 'direction');
      final rawOptions = data['options'];
      if (!const {'TERM_TO_MEANING', 'MEANING_TO_TERM'}.contains(direction) ||
          rawOptions is! List ||
          rawOptions.length < 2 ||
          rawOptions.length > 4 ||
          data.containsKey('itemId') ||
          data.containsKey('back') ||
          data.containsKey('readingText') ||
          data.containsKey('exampleTarget') ||
          data.containsKey('exampleVi') ||
          (status == 'FROZEN' && revealed) ||
          (status == 'ANSWERED' && !revealed) ||
          !const {'FROZEN', 'ANSWERED'}.contains(status)) {
        throw const StudyContractException();
      }
      final options = rawOptions.map((raw) {
        final option = _map(raw);
        return StudyOption(
          id: _string(option, 'id', _uuid),
          text: _string(option, 'text'),
        );
      }).toList();
      if (options.map((option) => option.id).toSet().length != options.length ||
          options.map((option) => option.text).toSet().length !=
              options.length) {
        throw const StudyContractException();
      }
      String? selected, correct, answer;
      bool? isCorrect;
      if (status == 'ANSWERED') {
        selected = _string(data, 'selectedOptionId', _uuid);
        correct = _string(data, 'correctOptionId', _uuid);
        answer = _string(data, 'correctAnswer');
        isCorrect = _bool(data, 'isCorrect');
        if (!options.any((option) => option.id == selected) ||
            !options.any((option) => option.id == correct) ||
            isCorrect != (selected == correct)) {
          throw const StudyContractException();
        }
      } else if (data.containsKey('selectedOptionId') ||
          data.containsKey('correctOptionId') ||
          data.containsKey('correctAnswer') ||
          data.containsKey('isCorrect')) {
        throw const StudyContractException();
      }
      return StudyQuestion(
        id: _string(data, 'id', _uuid),
        itemId: null,
        sequence: _int(data, 'sequence'),
        front: front,
        revealed: revealed,
        version: _int(data, 'version'),
        status: status,
        direction: direction,
        options: options,
        selectedOptionId: selected,
        correctOptionId: correct,
        correctAnswer: answer,
        isCorrect: isCorrect,
      );
    }
    if ((!revealed &&
            (data.containsKey('back') ||
                data.containsKey('readingText') ||
                data.containsKey('exampleTarget') ||
                data.containsKey('exampleVi'))) ||
        (revealed && back is! String) ||
        (back is String && back.isEmpty)) {
      throw const StudyContractException();
    }
    if (data.containsKey('direction') ||
        data.containsKey('options') ||
        data.containsKey('correctOptionId') ||
        data.containsKey('correctAnswer') ||
        data.containsKey('isCorrect') ||
        data.containsKey('selectedOptionId')) {
      throw const StudyContractException();
    }
    return StudyQuestion(
      id: _string(data, 'id', _uuid),
      itemId: invalid ? null : _string(data, 'itemId', _uuid),
      sequence: _int(data, 'sequence'),
      front: front,
      revealed: revealed,
      version: _int(data, 'version'),
      status: status,
      back: back as String?,
      readingText: _nullableString(data, 'readingText'),
      exampleTarget: _nullableString(data, 'exampleTarget'),
      exampleVi: _nullableString(data, 'exampleVi'),
    );
  }

  Map<String, Object?> _response(BackendResponse response, int status) {
    if (response.status != status) throw const StudyContractException();
    return _map(response.data);
  }

  Map<String, Object?> _map(Object? value) {
    if (value is! Map<String, dynamic>) throw const StudyContractException();
    return value;
  }

  String _string(Map<String, Object?> map, String key, [RegExp? pattern]) {
    final value = map[key];
    if (value is! String ||
        value.isEmpty ||
        (pattern != null && !pattern.hasMatch(value))) {
      throw const StudyContractException();
    }
    return value;
  }

  String? _nullableString(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value == null) return null;
    if (value is! String) throw const StudyContractException();
    return value;
  }

  int _int(Map<String, Object?> map, String key, {int min = 1}) {
    final value = map[key];
    if (value is! int || value < min) throw const StudyContractException();
    return value;
  }

  bool _bool(Map<String, Object?> map, String key) {
    final value = map[key];
    if (value is! bool) throw const StudyContractException();
    return value;
  }

  void _id(String id) {
    if (!_uuid.hasMatch(id)) throw const StudyContractException();
  }

  void _version(int version) {
    if (version < 1) throw const StudyContractException();
  }

  void _contextVersion(String version) {
    if (!_context.hasMatch(version)) throw const StudyContractException();
  }

  void _scope(String id, String version) {
    _id(id);
    _contextVersion(version);
  }
}
