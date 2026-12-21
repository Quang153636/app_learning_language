import '../../../core/networking/backend_api_client.dart';
import '../domain/environment_deletion_repository.dart';

final class EnvironmentDeletionRemoteRepository
    implements EnvironmentDeletionRepository {
  const EnvironmentDeletionRemoteRepository(this._client);
  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _version = RegExp(r'^[1-9][0-9]*$');
  static final _etag = RegExp(r'^"environment-[1-9][0-9]*"$');
  static final _grant = RegExp(r'^[0-9a-f]{64}$');

  @override
  Future<EnvironmentReauthGrant> reauthenticate(String password) async {
    if (password.isEmpty || password.length > 1024) {
      throw const EnvironmentDeletionContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/me/reauthentications',
        requiresSession: true,
        jsonBody: {
          'password': password,
          'operationScope': 'ENVIRONMENT_DELETE',
        },
      ),
    );
    final data = _map(response, 201);
    final grant = data['grant'];
    final expires = _date(data['expiresAt']);
    if (grant is! String || !_grant.hasMatch(grant)) {
      throw const EnvironmentDeletionContractException();
    }
    return EnvironmentReauthGrant(grant, expires);
  }

  @override
  Future<EnvironmentDeletionReceipt> deleteEnvironment({
    required String environmentId,
    required String contextVersion,
    required String etag,
    required String idempotencyKey,
    required String grant,
    String? replacementEnvironmentId,
  }) async {
    if (!_uuid.hasMatch(environmentId) ||
        !_version.hasMatch(contextVersion) ||
        !_etag.hasMatch(etag) ||
        !_grant.hasMatch(grant) ||
        idempotencyKey.isEmpty ||
        idempotencyKey.length > 200 ||
        idempotencyKey.runes.any((code) => code < 32 || code == 127) ||
        (replacementEnvironmentId != null &&
            !_uuid.hasMatch(replacementEnvironmentId))) {
      throw const EnvironmentDeletionContractException();
    }
    final body = <String, Object?>{'confirmDeletion': true};
    if (replacementEnvironmentId != null) {
      body['replacementEnvironmentId'] = replacementEnvironmentId;
    }
    body['reauthenticationGrant'] = grant;
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/me/environments/$environmentId/deletion-confirmations',
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: etag,
        idempotencyKey: idempotencyKey,
        jsonBody: body,
      ),
    );
    final data = _map(response, 200);
    final deletionId = data['deletionId'];
    final returnedId = data['environmentId'];
    final active = data['activeEnvironmentId'];
    final nextContext = data['contextVersion'];
    final status = data['status'];
    final completed = data['completedAt'];
    if (deletionId is! String ||
        !_uuid.hasMatch(deletionId) ||
        returnedId != environmentId ||
        (active != null && (active is! String || !_uuid.hasMatch(active))) ||
        (replacementEnvironmentId != null &&
            active != replacementEnvironmentId) ||
        active == environmentId ||
        nextContext is! String ||
        !_version.hasMatch(nextContext) ||
        !const {'PENDING_ACTIVE_CLEANUP', 'COMPLETE_ACTIVE'}.contains(status) ||
        (completed != null && completed is! String)) {
      throw const EnvironmentDeletionContractException();
    }
    final acceptedAt = _date(data['acceptedAt']);
    final cleanupDueAt = _date(data['cleanupDueAt']);
    final completedAt = completed == null ? null : _date(completed);
    if (cleanupDueAt.isBefore(acceptedAt) ||
        (status == 'COMPLETE_ACTIVE' && completedAt == null) ||
        (status == 'PENDING_ACTIVE_CLEANUP' && completedAt != null)) {
      throw const EnvironmentDeletionContractException();
    }
    return EnvironmentDeletionReceipt(
      deletionId: deletionId,
      environmentId: returnedId as String,
      activeEnvironmentId: active as String?,
      contextVersion: nextContext,
      status: status as String,
      acceptedAt: acceptedAt,
      cleanupDueAt: cleanupDueAt,
      completedAt: completedAt,
    );
  }

  static Map<String, dynamic> _map(BackendResponse response, int status) {
    if (response.status != status || response.data is! Map<String, dynamic>) {
      throw const EnvironmentDeletionContractException();
    }
    return response.data as Map<String, dynamic>;
  }

  static DateTime _date(Object? raw) {
    if (raw is! String) throw const EnvironmentDeletionContractException();
    final date = DateTime.tryParse(raw);
    if (date == null || !date.isUtc) {
      throw const EnvironmentDeletionContractException();
    }
    return date;
  }
}
