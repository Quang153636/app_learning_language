import '../../../core/networking/backend_api_client.dart';
import '../domain/registration_repository.dart';

export '../domain/registration_repository.dart' show RegistrationAttempt;

final class RegistrationContractException implements Exception {
  const RegistrationContractException();

  @override
  String toString() => 'RegistrationContractException';
}

/// I01/I03/I04/I05 local adapter. The caller owns the in-memory continuation.
final class RegistrationRemoteDataSource implements RegistrationRepository {
  const RegistrationRemoteDataSource(this._client);

  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _secret = RegExp(r'^[0-9a-fA-F]{64}$');
  static final _otp = RegExp(r'^\d{6}$');

  @override
  Future<RegistrationAttempt> start({
    required String email,
    required String displayName,
    required String password,
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    if (!termsAccepted ||
        !privacyAcknowledged ||
        termsVersion.isEmpty ||
        privacyVersion.isEmpty) {
      throw const RegistrationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/registrations/email',
        jsonBody: {
          'email': email,
          'displayName': displayName,
          'password': password,
          'termsVersion': termsVersion,
          'privacyVersion': privacyVersion,
          'termsAccepted': termsAccepted,
          'privacyAcknowledged': privacyAcknowledged,
        },
      ),
    );
    final body = _body(response, 202);
    return RegistrationAttempt(
      attemptId: _field(body, 'attemptId', _uuid),
      flowSecret: _field(body, 'flowSecret', _secret),
    );
  }

  @override
  Future<void> requestOtp(RegistrationAttempt attempt) async {
    _validateAttempt(attempt);
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/registrations/${attempt.attemptId}/verification-requests',
        jsonBody: {'flowSecret': attempt.flowSecret},
      ),
    );
    if (_body(response, 202)['accepted'] != true) {
      throw const RegistrationContractException();
    }
  }

  @override
  Future<void> verifyOtp(RegistrationAttempt attempt, String code) async {
    _validateAttempt(attempt);
    if (!_otp.hasMatch(code)) throw const RegistrationContractException();
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/registrations/${attempt.attemptId}/email-verifications',
        jsonBody: {'flowSecret': attempt.flowSecret, 'code': code},
      ),
    );
    if (_body(response, 200)['verified'] != true) {
      throw const RegistrationContractException();
    }
  }

  @override
  Future<String> complete(
    RegistrationAttempt attempt, {
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    _validateAttempt(attempt);
    if (!termsAccepted ||
        !privacyAcknowledged ||
        termsVersion.isEmpty ||
        privacyVersion.isEmpty) {
      throw const RegistrationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/registrations/${attempt.attemptId}/completion',
        jsonBody: {
          'flowSecret': attempt.flowSecret,
          'termsVersion': termsVersion,
          'privacyVersion': privacyVersion,
          'termsAccepted': termsAccepted,
          'privacyAcknowledged': privacyAcknowledged,
        },
      ),
    );
    return _field(_body(response, 201), 'accountId', _uuid);
  }

  static void _validateAttempt(RegistrationAttempt attempt) {
    if (!_uuid.hasMatch(attempt.attemptId) ||
        !_secret.hasMatch(attempt.flowSecret)) {
      throw const RegistrationContractException();
    }
  }

  static Map<String, dynamic> _body(BackendResponse response, int status) {
    if (response.status != status || response.data is! Map<String, dynamic>) {
      throw const RegistrationContractException();
    }
    return response.data! as Map<String, dynamic>;
  }

  static String _field(Map<String, dynamic> body, String name, RegExp pattern) {
    final value = body[name];
    if (value is! String || !pattern.hasMatch(value)) {
      throw const RegistrationContractException();
    }
    return value;
  }
}
