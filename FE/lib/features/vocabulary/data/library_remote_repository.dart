import '../../../core/networking/backend_api_client.dart';
import '../domain/library_repository.dart';

final class LibraryRemoteRepository implements LibraryRepository {
  const LibraryRemoteRepository(this._client);
  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _version = RegExp(r'^[1-9][0-9]*$');

  @override
  Future<LibraryPage<LibraryItem>> browse(
    String environmentId,
    String contextVersion,
    LibraryQuery query,
  ) async {
    _scope(environmentId, contextVersion);
    if (query.limit < 1 ||
        query.limit > 50 ||
        (query.collectionId != null && !_uuid.hasMatch(query.collectionId!)) ||
        (query.reviewDue == true && query.sort != LibrarySort.newest)) {
      throw const LibraryContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/environments/$environmentId/vocabulary',
        requiresSession: true,
        contextVersion: contextVersion,
        query: {
          if (query.search != null && query.search!.isNotEmpty)
            'q': query.search!,
          if (query.reviewDue != true) 'sort': query.sort.name,
          'limit': '${query.limit}',
          if (query.cursor != null) 'cursor': query.cursor!,
          if (query.collectionId != null) 'collectionId': query.collectionId!,
          if (query.status != null) 'status': _statusWire(query.status!),
          if (query.reviewDue != null) 'reviewDue': '${query.reviewDue}',
        },
      ),
    );
    final data = _response(response, 200);
    final items = _list(
      data,
      'items',
    ).map((e) => _item(_map(e), environmentId)).toList();
    if (items.length > query.limit ||
        items.map((entry) => entry.id).toSet().length != items.length) {
      throw const LibraryContractException();
    }
    final cursor = data['nextCursor'];
    final hasMore = _bool(data, 'hasMore');
    if (cursor != null && (cursor is! String || cursor.isEmpty) ||
        hasMore != (cursor != null)) {
      throw const LibraryContractException();
    }
    return LibraryPage(
      items: items,
      nextCursor: cursor as String?,
      hasMore: hasMore,
    );
  }

  @override
  Future<List<LibraryCollection>> collections(
    String environmentId,
    String contextVersion,
  ) async {
    _scope(environmentId, contextVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/environments/$environmentId/collections',
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
    final data = _response(response, 200);
    if (data['nextCursor'] != null || data['hasMore'] != false) {
      throw const LibraryContractException();
    }
    final items = _list(
      data,
      'items',
    ).map((e) => _collection(_map(e))).toList();
    if (items.length > 50 ||
        items.map((e) => e.id).toSet().length != items.length) {
      throw const LibraryContractException();
    }
    return items;
  }

  @override
  Future<LibraryCollection> createCollection(
    String environmentId,
    String contextVersion,
    String name,
  ) async {
    _scope(environmentId, contextVersion);
    _name(name);
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/collections',
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: {'name': name},
      ),
    );
    return _collection(_response(response, 201));
  }

  @override
  Future<LibraryCollection> renameCollection(
    String collectionId,
    String contextVersion,
    String name,
    String etag,
  ) async {
    _id(collectionId);
    _context(contextVersion);
    _name(name);
    _etag(etag, 'collection');
    final response = await _client.send(
      BackendRequest(
        method: 'PATCH',
        path: '/collections/$collectionId',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: etag,
        jsonBody: {'name': name},
      ),
    );
    return _collection(_response(response, 200));
  }

  @override
  Future<List<LibraryCollection>> addMembership(
    String environmentId,
    String contextVersion,
    String collectionId,
    String itemId,
    int expectedVersion,
  ) async {
    _scope(environmentId, contextVersion);
    _id(collectionId);
    _id(itemId);
    if (expectedVersion < 1) throw const LibraryContractException();
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/collection-memberships',
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: {
          'pairs': [
            {
              'collectionId': collectionId,
              'itemId': itemId,
              'expectedVersion': expectedVersion,
            },
          ],
        },
      ),
    );
    final data = _response(response, 200);
    final accepted = _list(data, 'acceptedPairs');
    if (accepted.length != 1 ||
        _map(accepted.single)['collectionId'] != collectionId ||
        _map(accepted.single)['itemId'] != itemId) {
      throw const LibraryContractException();
    }
    final collections = _list(
      data,
      'collections',
    ).map((e) => _collection(_map(e))).toList();
    if (collections.length != 1 ||
        collections.single.id != collectionId ||
        collections.single.version < expectedVersion) {
      throw const LibraryContractException();
    }
    return collections;
  }

  @override
  Future<void> removeMembership(
    String collectionId,
    String itemId,
    String contextVersion,
    String etag,
  ) async {
    _id(collectionId);
    _id(itemId);
    _context(contextVersion);
    _etag(etag, 'collection');
    final response = await _client.send(
      BackendRequest(
        method: 'DELETE',
        path: '/collections/$collectionId/items/$itemId',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: etag,
      ),
    );
    if (response.status != 204 || response.data != null) {
      throw const LibraryContractException();
    }
  }

  @override
  Future<VocabularyDetail> detail(String itemId, String contextVersion) async {
    _id(itemId);
    _context(contextVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/vocabulary-items/$itemId',
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
    return _detail(_response(response, 200), response.etag, itemId);
  }

  @override
  Future<VocabularyDetail> edit(
    String itemId,
    String contextVersion,
    String etag,
    Map<String, Object?> changes,
  ) async {
    _id(itemId);
    _context(contextVersion);
    _etag(etag, 'vocabulary');
    if (changes.isEmpty ||
        changes.keys.any(
          (e) => !const {
            'term',
            'meaningVi',
            'exampleTarget',
            'exampleVi',
            'readingText',
            'readingKind',
            'duplicateReview',
          }.contains(e),
        )) {
      throw const LibraryContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'PATCH',
        path: '/vocabulary-items/$itemId',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: etag,
        jsonBody: changes,
      ),
    );
    return _detail(_response(response, 200), response.etag, itemId);
  }

  static void _id(String value) {
    if (!_uuid.hasMatch(value)) throw const LibraryContractException();
  }

  static void _context(String value) {
    if (!_version.hasMatch(value)) throw const LibraryContractException();
  }

  static void _scope(String id, String context) {
    _id(id);
    _context(context);
  }

  static void _etag(String value, String kind) {
    if (!RegExp('^"$kind-[1-9][0-9]*"\$').hasMatch(value)) {
      throw const LibraryContractException();
    }
  }

  static void _name(String value) {
    if (value.trim().isEmpty || value.length > 60) {
      throw const LibraryContractException();
    }
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) throw const LibraryContractException();
    return value;
  }

  static Map<String, dynamic> _response(BackendResponse response, int status) {
    if (response.status != status) throw const LibraryContractException();
    return _map(response.data);
  }

  static List<dynamic> _list(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! List) throw const LibraryContractException();
    return value;
  }

  static String _string(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! String || value.isEmpty) {
      throw const LibraryContractException();
    }
    return value;
  }

  static String? _nullable(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value != null && value is! String) {
      throw const LibraryContractException();
    }
    return value as String?;
  }

  static int _positive(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || value < 1) throw const LibraryContractException();
    return value;
  }

  static int _nonnegative(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! int || value < 0) throw const LibraryContractException();
    return value;
  }

  static bool _bool(Map<String, dynamic> data, String key) {
    final value = data[key];
    if (value is! bool) throw const LibraryContractException();
    return value;
  }

  static String _statusWire(LibraryStatus value) => switch (value) {
    LibraryStatus.notStudied => 'NOT_STUDIED',
    LibraryStatus.learning => 'LEARNING',
    LibraryStatus.needsReview => 'NEEDS_REVIEW',
    LibraryStatus.mastered => 'MASTERED',
  };
  static LibraryStatus _status(String value) => switch (value) {
    'NOT_STUDIED' => LibraryStatus.notStudied,
    'LEARNING' => LibraryStatus.learning,
    'NEEDS_REVIEW' => LibraryStatus.needsReview,
    'MASTERED' => LibraryStatus.mastered,
    _ => throw const LibraryContractException(),
  };
  static LibraryItem _item(
    Map<String, dynamic> data,
    String environmentId, {
    bool detail = false,
  }) {
    final id = _string(data, detail ? 'itemId' : 'id');
    _id(id);
    final env = _string(data, 'environmentId');
    if (env != environmentId) throw const LibraryContractException();
    final savedAt = DateTime.tryParse(_string(data, 'savedAt'));
    if (savedAt == null || !savedAt.isUtc) {
      throw const LibraryContractException();
    }
    return LibraryItem(
      id: id,
      environmentId: env,
      term: detail ? _string(data, 'term') : _nullable(data, 'term'),
      meaningVi: detail
          ? _string(data, 'meaningVi')
          : _nullable(data, 'meaningVi'),
      readingText: _nullable(data, 'readingText'),
      readingKind: _nullable(data, 'readingKind'),
      exampleTarget: _nullable(data, 'exampleTarget'),
      exampleVi: _nullable(data, 'exampleVi'),
      savedAt: savedAt,
      contentVersion: _positive(data, 'contentVersion'),
      materialVersion: _positive(data, 'materialVersion'),
      status: _status(_string(data, 'status')),
      reviewDue: _bool(data, 'reviewDue'),
    );
  }

  static LibraryCollection _collection(Map<String, dynamic> data) {
    final id = _string(data, 'id');
    _id(id);
    return LibraryCollection(
      id: id,
      name: _string(data, 'name'),
      version: _positive(data, 'version'),
      itemCount: _nonnegative(data, 'itemCount'),
    );
  }

  static VocabularyDetail _detail(
    Map<String, dynamic> data,
    String? etag,
    String requestedId,
  ) {
    final env = _string(data, 'environmentId');
    _id(env);
    final item = _item(data, env, detail: true);
    final version = item.contentVersion;
    if (item.id != requestedId || etag != '"vocabulary-$version"') {
      throw const LibraryContractException();
    }
    final language = _string(data, 'language');
    if (!const {'EN', 'ZH', 'JA', 'KO'}.contains(language)) {
      throw const LibraryContractException();
    }
    final due = data['nextDueOrdinal'];
    if (due != null && (due is! String || !RegExp(r'^[0-9]+$').hasMatch(due))) {
      throw const LibraryContractException();
    }
    return VocabularyDetail(
      item: item,
      language: language,
      etag: etag!,
      sourceLabel: _nullable(data, 'sourceLabel'),
      partOfSpeech: _nullable(data, 'partOfSpeech'),
      nextDueOrdinal: due as String?,
    );
  }
}
