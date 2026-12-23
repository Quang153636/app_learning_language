import '../../../core/networking/backend_api_client.dart';
import '../domain/community_block_repository.dart';

export '../domain/community_block_repository.dart';

final class CommunityBlockContractException implements Exception {
  const CommunityBlockContractException();
}

/// Scoped D11 local adapter for U13a/U13b/U14; no public Community feed or UI.
final class CommunityBlockRemoteRepository implements CommunityBlockRepository {
  const CommunityBlockRemoteRepository(this._client);
  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<CommunityBlockPage> list({String? cursor}) async {
    if (cursor != null && !_uuid.hasMatch(cursor)) {
      throw const CommunityBlockContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/me/blocked-accounts',
        query: cursor == null ? const {} : {'cursor': cursor},
        requiresSession: true,
      ),
    );
    final page = _page(response);
    if (page.items.any((item) => !item.active)) {
      throw const CommunityBlockContractException();
    }
    return page;
  }

  @override
  Future<CommunityBlockState> exact(String accountId) async {
    _target(accountId);
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/me/blocked-accounts',
        query: {'accountId': accountId},
        requiresSession: true,
      ),
    );
    final page = _page(response);
    if (page.items.length != 1 ||
        page.items.single.accountId.toLowerCase() != accountId.toLowerCase() ||
        page.nextCursor != null) {
      throw const CommunityBlockContractException();
    }
    return page.items.single;
  }

  @override
  Future<CommunityBlockState> block(
    String accountId,
    int expectedVersion,
  ) async {
    _target(accountId);
    _version(expectedVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'PUT',
        path: '/me/blocked-accounts/$accountId',
        requiresSession: true,
        ifMatch: '"block-$expectedVersion"',
      ),
    );
    if (response.status != 200) throw const CommunityBlockContractException();
    final state = _state(response.data);
    if (!state.active ||
        state.accountId.toLowerCase() != accountId.toLowerCase() ||
        response.etag != '"block-${state.version}"' ||
        state.version < expectedVersion) {
      throw const CommunityBlockContractException();
    }
    return state;
  }

  @override
  Future<void> unblock(String accountId, int expectedVersion) async {
    _target(accountId);
    _version(expectedVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'DELETE',
        path: '/me/blocked-accounts/$accountId',
        requiresSession: true,
        ifMatch: '"block-$expectedVersion"',
      ),
    );
    if (response.status != 204 ||
        (response.etag != '"block-$expectedVersion"' &&
            response.etag != '"block-${expectedVersion + 1}"')) {
      throw const CommunityBlockContractException();
    }
  }

  static CommunityBlockPage _page(BackendResponse response) {
    final body = response.data;
    if (response.status != 200 ||
        body is! Map<String, dynamic> ||
        body['items'] is! List) {
      throw const CommunityBlockContractException();
    }
    final rows = body['items'] as List;
    final cursor = body['nextCursor'];
    if (rows.length > 20 ||
        (cursor != null && (cursor is! String || !_uuid.hasMatch(cursor)))) {
      throw const CommunityBlockContractException();
    }
    final items = rows.map(_state).toList(growable: false);
    if (items.map((item) => item.accountId.toLowerCase()).toSet().length !=
        items.length) {
      throw const CommunityBlockContractException();
    }
    return CommunityBlockPage(items: items, nextCursor: cursor as String?);
  }

  static CommunityBlockState _state(Object? value) {
    if (value is! Map<String, dynamic> ||
        value['accountId'] is! String ||
        !_uuid.hasMatch(value['accountId'] as String) ||
        value['active'] is! bool ||
        value['version'] is! int ||
        (value['version'] as int) < 0 ||
        (value['version'] as int) > 2147483647) {
      throw const CommunityBlockContractException();
    }
    return CommunityBlockState(
      accountId: value['accountId'] as String,
      active: value['active'] as bool,
      version: value['version'] as int,
    );
  }

  static void _target(String value) {
    if (!_uuid.hasMatch(value)) {
      throw const CommunityBlockContractException();
    }
  }

  static void _version(int value) {
    if (value < 0 || value > 2147483647) {
      throw const CommunityBlockContractException();
    }
  }
}
