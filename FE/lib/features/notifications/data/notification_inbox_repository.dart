import '../../../core/networking/backend_api_client.dart';

typedef SecurityNotice = ({String id, DateTime createdAt, bool unread});
typedef InboxPage = ({
  List<SecurityNotice> items,
  String watermark,
  String? cursor,
});

final class NotificationInboxRepository {
  const NotificationInboxRepository(this._client);
  final BackendApiClient _client;

  Future<InboxPage> list({required bool unread, String? cursor}) async {
    final body = await _json(
      'GET',
      '/me/notifications',
      query: {'category': unread ? 'UNREAD' : 'ALL', 'cursor': ?cursor},
    );
    if (body case {
      'items': final List<Object?> items,
      'readAllWatermark': final String watermark,
      'nextCursor': final String? next,
    }) {
      return (
        items: items.map(_notice).toList(),
        watermark: watermark,
        cursor: next,
      );
    }
    throw _invalid;
  }

  static SecurityNotice _notice(Object? value) {
    if (value case {
      'id': final String id,
      'kind': 'SECURITY_ACCOUNT',
      'messageCode': 'ACCOUNT_SECURITY_ACTIVITY',
      'createdAt': final String created,
      'readAt': final String? readAt,
    }) {
      final date = DateTime.tryParse(created);
      if (date != null && RegExp(r'^[a-f0-9-]{36}$').hasMatch(id)) {
        return (id: id, createdAt: date, unread: readAt == null);
      }
    }
    throw _invalid;
  }

  Future<int> unreadCount() async {
    final body = await _json('GET', '/me/notifications/unread-count');
    if (body['count'] case final int count when count >= 0) return count;
    throw _invalid;
  }

  Future<void> markRead(String id) async {
    final body = await _json('PUT', '/me/notifications/$id/read');
    if (body['id'] != id || body['readAt'] is! String) throw _invalid;
  }

  Future<void> markAll(String watermark) async {
    await _json(
      'POST',
      '/me/notifications/read-all',
      body: {'watermark': watermark},
    );
  }

  Future<void> changePassword(String current, String next) async {
    final result = await _json(
      'POST',
      '/me/reauthentications',
      body: {'password': current, 'operationScope': 'PASSWORD_CHANGE'},
    );
    if (result['grant'] case final String grant) {
      await _client.send(
        BackendRequest(
          method: 'POST',
          path: '/me/password-changes',
          requiresSession: true,
          reauthenticationGrant: grant,
          jsonBody: {'currentPassword': current, 'newPassword': next},
        ),
      );
      return;
    }
    throw _invalid;
  }

  Future<Map<String, Object?>> _json(
    String method,
    String path, {
    Map<String, String> query = const {},
    Map<String, Object?>? body,
  }) async {
    final response = await _client.send(
      BackendRequest(
        method: method,
        path: path,
        query: query,
        requiresSession: true,
        jsonBody: body,
      ),
    );
    if (response.data case final Map<String, Object?> data) return data;
    throw _invalid;
  }

  static const _invalid = BackendApiException(
    kind: BackendFailureKind.invalidResponse,
  );
}
