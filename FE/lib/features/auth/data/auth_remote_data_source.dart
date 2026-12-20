import '../../../core/networking/backend_api_client.dart';
import '../domain/auth_repository.dart';

export '../domain/auth_repository.dart' show AuthContractException;

/// Maps only the selected I10-I13 wire contracts into Identity domain values.
final class AuthRemoteDataSource implements AuthRepository {
  const AuthRemoteDataSource(this._client);

  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _token = RegExp(r'^[0-9a-fA-F]{64}$');
  static final _version = RegExp(r'^(0|[1-9][0-9]*)$');

  @override
  Future<IssuedSession> signIn({
    required String email,
    required String password,
    required bool rememberMe,
  }) async {
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/sessions',
        jsonBody: {
          'email': email,
          'password': password,
          'rememberMe': rememberMe,
        },
      ),
    );
    final body = _object(response.data, response.status, 201);
    final token = _string(body, 'token', _token);
    return IssuedSession(
      token: token,
      accountId: _string(body, 'accountId', _uuid),
      sessionId: _string(body, 'sessionId', _uuid),
      absoluteExpiresAt: _date(body, 'absoluteExpiresAt'),
    );
  }

  @override
  Future<SessionContext> currentSession() async {
    final response = await _client.send(
      const BackendRequest(
        method: 'GET',
        path: '/me/session',
        requiresSession: true,
      ),
    );
    final body = _object(response.data, response.status, 200);
    if (body['status'] != 'ACTIVE') throw const AuthContractException();
    final environmentId = body['activeEnvironmentId'];
    if (environmentId != null &&
        (environmentId is! String || !_uuid.hasMatch(environmentId))) {
      throw const AuthContractException();
    }
    return SessionContext(
      accountId: _string(body, 'accountId', _uuid),
      sessionId: _string(body, 'sessionId', _uuid),
      absoluteExpiresAt: _date(body, 'absoluteExpiresAt'),
      idleExpiresAt: _date(body, 'idleExpiresAt'),
      activeEnvironmentId: environmentId as String?,
      contextVersion: _string(body, 'contextVersion', _version),
    );
  }

  @override
  Future<void> logout({required bool allDevices, required String token}) async {
    final oneShotClient = BackendApiClient(
      config: _client.config,
      httpClient: _client.httpClient,
      readSessionToken: () async => token,
    );
    final response = await oneShotClient.send(
      BackendRequest(
        method: 'DELETE',
        path: allDevices ? '/me/sessions' : '/me/session',
        requiresSession: true,
      ),
    );
    if (response.status != 204 || response.data != null) {
      throw const AuthContractException();
    }
  }

  static Map<String, dynamic> _object(
    Object? data,
    int actualStatus,
    int expectedStatus,
  ) {
    if (actualStatus != expectedStatus || data is! Map<String, dynamic>) {
      throw const AuthContractException();
    }
    return data;
  }

  static String _string(Map<String, dynamic> body, String key, RegExp pattern) {
    final value = body[key];
    if (value is! String || !pattern.hasMatch(value)) {
      throw const AuthContractException();
    }
    return value;
  }

  static DateTime _date(Map<String, dynamic> body, String key) {
    final value = body[key];
    if (value is! String) throw const AuthContractException();
    final parsed = DateTime.tryParse(value);
    if (parsed == null || !parsed.isUtc) throw const AuthContractException();
    return parsed;
  }
}
