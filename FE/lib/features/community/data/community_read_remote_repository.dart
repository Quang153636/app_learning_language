import '../../../core/networking/backend_api_client.dart';
import '../domain/community_read_repository.dart';

final class CommunityReadContractException implements Exception {
  const CommunityReadContractException();
}

/// Test-harness contract adapter. Presentation is not bound to Community runtime.
final class CommunityReadRemoteRepository implements CommunityReadRepository {
  const CommunityReadRemoteRepository(this.client);
  final BackendApiClient client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static void _scope(String id, String version) {
    if (!_uuid.hasMatch(id) || !RegExp(r'^[1-9][0-9]*$').hasMatch(version)) {
      throw const CommunityReadContractException();
    }
  }

  static CommunityPostView _post(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['id'] is! String ||
        !_uuid.hasMatch(value['id'] as String) ||
        value['version'] is! int ||
        (value['version'] as int) < 1) {
      throw const CommunityReadContractException();
    }
    final author = value['author'];
    if (author != null &&
        (author is! Map<String, dynamic> ||
            author['accountId'] is! String ||
            !_uuid.hasMatch(author['accountId'] as String))) {
      throw const CommunityReadContractException();
    }
    return CommunityPostView(
      id: value['id'] as String,
      version: value['version'] as int,
      title: value['title'] as String?,
      body: value['body'] as String?,
      authorAccountId: author == null ? null : author['accountId'] as String,
      acceptedRevisionId: value['acceptedRevisionId'] as String?,
      likeVersion: value['likeVersion'] as int?,
      bookmarkVersion: value['bookmarkVersion'] as int?,
    );
  }

  static CommunityPostPage _page(BackendResponse response) {
    final body = response.data;
    if (response.status != 200 ||
        body is! Map<String, dynamic> ||
        body['items'] is! List ||
        (body['nextCursor'] != null && body['nextCursor'] is! String)) {
      throw const CommunityReadContractException();
    }
    return CommunityPostPage(
      (body['items'] as List).map(_post).toList(growable: false),
      body['nextCursor'] as String?,
    );
  }

  @override
  Future<CommunityPostPage> feed(
    String environmentId,
    String contextVersion, {
    String? cursor,
    String sort = 'NEWEST',
  }) async {
    _scope(environmentId, contextVersion);
    if (sort != 'NEWEST' && sort != 'POPULAR') {
      throw const CommunityReadContractException();
    }
    return _page(
      await client.send(
        BackendRequest(
          method: 'GET',
          path: '/environments/$environmentId/community/feed',
          query: {'sort': sort, 'cursor': ?cursor},
          requiresSession: true,
          contextVersion: contextVersion,
        ),
      ),
    );
  }

  @override
  Future<CommunityPostView> detail(String postId, String contextVersion) async {
    _scope(postId, contextVersion);
    final response = await client.send(
      BackendRequest(
        method: 'GET',
        path: '/community/posts/$postId',
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
    if (response.status != 200) {
      throw const CommunityReadContractException();
    }
    return _post(response.data);
  }

  @override
  Future<CommunityPostPage> comments(
    String postId,
    String contextVersion, {
    String? cursor,
  }) async {
    _scope(postId, contextVersion);
    return _page(
      await client.send(
        BackendRequest(
          method: 'GET',
          path: '/community/posts/$postId/comments',
          query: {'cursor': ?cursor},
          requiresSession: true,
          contextVersion: contextVersion,
        ),
      ),
    );
  }

  @override
  Future<int?> setInteraction(
    String postId,
    String contextVersion,
    String kind,
    int relationVersion,
    bool active,
  ) async {
    _scope(postId, contextVersion);
    if (!['LIKE', 'BOOKMARK'].contains(kind) || relationVersion < 0) {
      throw const CommunityReadContractException();
    }
    final response = await client.send(
      BackendRequest(
        method: active ? 'PUT' : 'DELETE',
        path: '/community/posts/$postId/${kind.toLowerCase()}',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: '"interaction-$relationVersion"',
      ),
    );
    if (!active) {
      if (response.status != 204) {
        throw const CommunityReadContractException();
      }
      return null;
    }
    final body = response.data;
    if (response.status != 200 ||
        body is! Map<String, dynamic> ||
        body['kind'] != kind ||
        body['postId'] != postId ||
        body['active'] != true ||
        body['version'] is! int) {
      throw const CommunityReadContractException();
    }
    return body['version'] as int;
  }
}
