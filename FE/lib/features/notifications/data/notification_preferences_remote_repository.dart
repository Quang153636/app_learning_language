import '../../../core/networking/backend_api_client.dart';
import '../domain/notification_preferences_repository.dart';

export '../domain/notification_preferences_repository.dart';

final class NotificationPreferencesContractException implements Exception {
  const NotificationPreferencesContractException();

  @override
  String toString() => 'NotificationPreferencesContractException';
}

/// The only D12 HTTP adapter. Inbox and device operations remain gated.
final class NotificationPreferencesRemoteRepository
    implements NotificationPreferencesRepository {
  const NotificationPreferencesRemoteRepository(this._client);

  final BackendApiClient _client;

  @override
  Future<NotificationPreferences> read() async => _decode(
    await _client.send(
      const BackendRequest(
        method: 'GET',
        path: '/me/notification-preferences',
        requiresSession: true,
      ),
    ),
  );

  @override
  Future<NotificationPreferences> update({
    required int expectedVersion,
    bool? learningEnabled,
    bool? communityEnabled,
  }) async {
    if (expectedVersion < 0 ||
        expectedVersion > 2147483647 ||
        (learningEnabled == null && communityEnabled == null)) {
      throw const NotificationPreferencesContractException();
    }
    final patch = <String, bool>{};
    if (learningEnabled != null) patch['learningEnabled'] = learningEnabled;
    if (communityEnabled != null) patch['communityEnabled'] = communityEnabled;
    return _decode(
      await _client.send(
        BackendRequest(
          method: 'PATCH',
          path: '/me/notification-preferences',
          requiresSession: true,
          ifMatch: '"notification-preferences-$expectedVersion"',
          jsonBody: patch,
        ),
      ),
    );
  }

  static NotificationPreferences _decode(BackendResponse response) {
    final body = response.data;
    if (response.status != 200 || body is! Map<String, dynamic>) {
      throw const NotificationPreferencesContractException();
    }
    final learning = body['learningEnabled'];
    final community = body['communityEnabled'];
    final version = body['version'];
    if (learning is! bool ||
        community is! bool ||
        version is! int ||
        version < 0 ||
        version > 2147483647 ||
        response.etag != '"notification-preferences-$version"') {
      throw const NotificationPreferencesContractException();
    }
    return NotificationPreferences(
      learningEnabled: learning,
      communityEnabled: community,
      version: version,
    );
  }
}
