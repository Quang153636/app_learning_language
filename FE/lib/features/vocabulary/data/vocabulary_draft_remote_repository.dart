import '../../../core/networking/backend_api_client.dart';
import '../domain/vocabulary_draft_repository.dart';

final class VocabularyDraftRemoteRepository
    implements VocabularyDraftRepository {
  const VocabularyDraftRemoteRepository(this.client);
  final BackendApiClient client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _context = RegExp(r'^[1-9][0-9]*$');

  void _scope(String id, String contextVersion) {
    if (!_uuid.hasMatch(id) || !_context.hasMatch(contextVersion)) {
      throw const VocabularyDraftContractException();
    }
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) {
      throw const VocabularyDraftContractException();
    }
    return value;
  }

  String _text(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw const VocabularyDraftContractException();
    }
    return value;
  }

  int _version(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! int || value < 1) {
      throw const VocabularyDraftContractException();
    }
    return value;
  }

  String? _optionalText(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value != null && value is! String) {
      throw const VocabularyDraftContractException();
    }
    return value as String?;
  }

  VocabularyDraftState _draft(BackendResponse response, int status) {
    if (response.status != status) {
      throw const VocabularyDraftContractException();
    }
    final map = _map(response.data);
    final id = _text(map, 'draftId');
    final environmentId = _text(map, 'environmentId');
    final requestId = _text(map, 'sourceRequestId');
    final candidateId = _text(map, 'sourceCandidateId');
    if ([
          id,
          environmentId,
          requestId,
          candidateId,
        ].any((id) => !_uuid.hasMatch(id)) ||
        !const {'EN', 'ZH', 'JA', 'KO'}.contains(map['language'])) {
      throw const VocabularyDraftContractException();
    }
    final box = _map(map['sourceBox']);
    final values = ['x1', 'y1', 'x2', 'y2'].map((key) => box[key]).toList();
    if (values.any((v) => v is! num || !v.isFinite || v < 0 || v > 1)) {
      throw const VocabularyDraftContractException();
    }
    final xyxy = values.map((v) => (v as num).toDouble()).toList();
    if (xyxy[0] >= xyxy[2] ||
        xyxy[1] >= xyxy[3] ||
        map['duplicateCandidates'] is! List) {
      throw const VocabularyDraftContractException();
    }
    final duplicates = <DraftDuplicate>[];
    for (final raw in map['duplicateCandidates'] as List) {
      final entry = _map(raw);
      final duplicateId = _text(entry, 'id');
      if (!_uuid.hasMatch(duplicateId)) {
        throw const VocabularyDraftContractException();
      }
      duplicates.add(
        DraftDuplicate(
          duplicateId,
          _version(entry, 'version'),
          _optionalText(entry, 'term'),
          _optionalText(entry, 'meaningVi'),
        ),
      );
    }
    if (duplicates.map((d) => d.id).toSet().length != duplicates.length) {
      throw const VocabularyDraftContractException();
    }
    DraftContent? content;
    if (map['content'] != null) {
      final value = _map(map['content']);
      content = DraftContent(
        term: _text(value, 'term'),
        meaningVi: _text(value, 'meaningVi'),
        exampleTarget: _text(value, 'exampleTarget'),
        exampleVi: _text(value, 'exampleVi'),
        contentVersion: _version(value, 'contentVersion'),
        readingText: _optionalText(value, 'readingText'),
        readingKind: _optionalText(value, 'readingKind'),
        partOfSpeech: _optionalText(value, 'partOfSpeech'),
      );
    }
    final saved = _optionalText(map, 'savedItemId');
    if (saved != null && !_uuid.hasMatch(saved)) {
      throw const VocabularyDraftContractException();
    }
    return VocabularyDraftState(
      id: id,
      status: _text(map, 'status'),
      version: _version(map, 'version'),
      generation: _version(map, 'generation'),
      environmentId: environmentId,
      language: _text(map, 'language'),
      sourceRequestId: requestId,
      sourceCandidateId: candidateId,
      sourceLabel: _text(map, 'sourceLabel'),
      sourceBox: xyxy,
      content: content,
      duplicateCandidates: duplicates,
      failureCode: _optionalText(map, 'failureCode'),
      savedItemId: saved,
    );
  }

  Future<VocabularyDraftState> _readWrite(
    String method,
    String path,
    String contextVersion,
    int responseStatus, {
    Map<String, Object?>? body,
  }) async {
    final response = await client.send(
      BackendRequest(
        method: method,
        path: path,
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: body,
      ),
    );
    return _draft(response, responseStatus);
  }

  @override
  Future<VocabularyDraftState> create(
    String requestId,
    String candidateId,
    String contextVersion,
  ) async {
    _scope(requestId, contextVersion);
    if (!_uuid.hasMatch(candidateId)) {
      throw const VocabularyDraftContractException();
    }
    return _readWrite(
      'POST',
      '/camera-requests/$requestId/candidates/$candidateId/drafts',
      contextVersion,
      202,
    );
  }

  @override
  Future<VocabularyDraftState> read(
    String draftId,
    String contextVersion,
  ) async {
    _scope(draftId, contextVersion);
    return _readWrite(
      'GET',
      '/vocabulary-drafts/$draftId',
      contextVersion,
      200,
    );
  }

  @override
  Future<VocabularyDraftState> edit(
    String draftId,
    String contextVersion,
    int expectedVersion,
    DraftEdit edit,
  ) async {
    _scope(draftId, contextVersion);
    if (expectedVersion < 1) throw const VocabularyDraftContractException();
    return _readWrite(
      'PATCH',
      '/vocabulary-drafts/$draftId',
      contextVersion,
      200,
      body: {
        'expectedVersion': expectedVersion,
        if (edit.term != null) 'term': edit.term,
        if (edit.meaningVi != null) 'meaningVi': edit.meaningVi,
        if (edit.exampleTarget != null) 'exampleTarget': edit.exampleTarget,
        if (edit.exampleVi != null) 'exampleVi': edit.exampleVi,
        if (edit.readingText != null) 'readingText': edit.readingText,
        if (edit.readingKind != null) 'readingKind': edit.readingKind,
      },
    );
  }

  @override
  Future<VocabularyDraftState> regenerate(
    String draftId,
    String contextVersion,
    int expectedVersion,
    String reason,
  ) async {
    _scope(draftId, contextVersion);
    if (expectedVersion < 1 || reason.trim().isEmpty) {
      throw const VocabularyDraftContractException();
    }
    return _readWrite(
      'POST',
      '/vocabulary-drafts/$draftId/regenerations',
      contextVersion,
      202,
      body: {'expectedVersion': expectedVersion, 'reason': reason},
    );
  }

  @override
  Future<SavedVocabulary> save(
    String draftId,
    String contextVersion,
    int expectedVersion,
    String sourceRequestId,
    String sourceCandidateId,
    DuplicateReview review,
    List<String> collectionIds,
    String intentKey,
  ) async {
    _scope(draftId, contextVersion);
    if (expectedVersion < 1 ||
        !_uuid.hasMatch(sourceRequestId) ||
        !_uuid.hasMatch(sourceCandidateId) ||
        intentKey.isEmpty ||
        collectionIds.any((id) => !_uuid.hasMatch(id)) ||
        review.reviewedCandidates.any(
          (item) => !_uuid.hasMatch(item.id) || item.version < 1,
        ) ||
        review.existingItemId != null &&
            !_uuid.hasMatch(review.existingItemId!)) {
      throw const VocabularyDraftContractException();
    }
    final choice = switch (review.decision) {
      DuplicateDecision.createNew => 'CREATE_NEW',
      DuplicateDecision.distinctSense => 'DISTINCT_SENSE',
      DuplicateDecision.useExisting => 'USE_EXISTING',
    };
    final response = await client.send(
      BackendRequest(
        method: 'POST',
        path: '/vocabulary-drafts/$draftId/save',
        requiresSession: true,
        contextVersion: contextVersion,
        idempotencyKey: intentKey,
        jsonBody: {
          'expectedVersion': expectedVersion,
          'sourceRequestId': sourceRequestId,
          'sourceCandidateId': sourceCandidateId,
          'duplicateReview': {
            'decision': choice,
            'reviewedCandidates': review.reviewedCandidates
                .map((item) => {'id': item.id, 'version': item.version})
                .toList(),
            if (review.existingItemId != null)
              'existingItemId': review.existingItemId,
          },
          'collectionIds': collectionIds,
        },
      ),
    );
    if (response.status != 201 && response.status != 200) {
      throw const VocabularyDraftContractException();
    }
    final value = _map(response.data);
    final itemId = _text(value, 'itemId');
    final environmentId = _text(value, 'environmentId');
    if (!_uuid.hasMatch(itemId) ||
        !_uuid.hasMatch(environmentId) ||
        value['replayed'] is! bool ||
        (response.status == 200) != value['replayed']) {
      throw const VocabularyDraftContractException();
    }
    return SavedVocabulary(
      itemId: itemId,
      environmentId: environmentId,
      term: _text(value, 'term'),
      replayed: value['replayed'] as bool,
    );
  }
}
