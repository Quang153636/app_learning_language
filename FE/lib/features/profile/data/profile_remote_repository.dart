import '../../../core/networking/backend_api_client.dart';
import '../domain/profile_repository.dart';

export '../domain/profile_repository.dart';

final class ProfileContractException implements Exception {
  const ProfileContractException();
  @override
  String toString() => 'ProfileContractException';
}

/// Local M01/M06 adapter. M03, public Profile and Avatar remain outside this seam.
final class ProfileRemoteRepository implements ProfileRepository {
  const ProfileRemoteRepository(this._client);
  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<PrivateProfile> read() async {
    final response = await _client.send(
      const BackendRequest(
        method: 'GET',
        path: '/me/profile',
        requiresSession: true,
      ),
    );
    final body = _body(response, 200);
    final version = _positiveInt(body['version']);
    _etag(response, version);
    final age = _age(body['ageEligibility']);
    if (body['communityEligible'] != false || body['avatar'] != null) {
      throw const ProfileContractException();
    }
    final declaredAt = _dateOrNull(body['ageDeclaredAt']);
    if ((age == 'UNKNOWN') != (declaredAt == null)) {
      throw const ProfileContractException();
    }
    final pendingRaw = body['pendingNameRevision'];
    PendingProfileName? pending;
    if (pendingRaw != null) {
      final row = _map(pendingRaw);
      if (row['status'] != 'PENDING') throw const ProfileContractException();
      pending = PendingProfileName(
        id: _string(row['id'], pattern: _uuid),
        proposedName: _string(row['proposedName']),
      );
    }
    final rawEnvironments = body['environments'];
    if (rawEnvironments is! List) throw const ProfileContractException();
    final environments = <ProfileEnvironment>[];
    final seen = <String>{};
    for (final raw in rawEnvironments) {
      final row = _map(raw);
      final id = _string(row['id'], pattern: _uuid);
      final language = _string(row['language']);
      if (!const {'EN', 'ZH', 'JA', 'KO'}.contains(language) ||
          !seen.add(id) ||
          row['active'] is! bool) {
        throw const ProfileContractException();
      }
      environments.add(
        ProfileEnvironment(
          id: id,
          language: language,
          active: row['active'] as bool,
          xp: _nonnegativeInt(row['xp']),
          savedWords: _nonnegativeInt(row['savedWords']),
        ),
      );
    }
    return PrivateProfile(
      accountId: _string(body['accountId'], pattern: _uuid),
      displayName: _string(body['displayName']),
      contactEmail: _string(body['contactEmail']),
      version: version,
      ageEligibility: age,
      ageDeclaredAt: declaredAt,
      communityEligible: false,
      pendingName: pending,
      totalXp: _nonnegativeInt(body['totalXp']),
      totalSavedWords: _nonnegativeInt(body['totalSavedWords']),
      environments: List.unmodifiable(environments),
    );
  }

  @override
  Future<AgeDeclarationResult> declareAge(
    int expectedVersion,
    String declaration,
  ) async {
    if (expectedVersion < 1 ||
        !const {'UNDER_18', 'DECLARED_ADULT'}.contains(declaration)) {
      throw const ProfileContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/me/age-declarations',
        requiresSession: true,
        ifMatch: '"profile-$expectedVersion"',
        jsonBody: {'declaration': declaration},
      ),
    );
    final body = _body(response, 200);
    final age = _age(body['ageEligibility']);
    if (age != declaration || body['communityEligible'] != false) {
      throw const ProfileContractException();
    }
    final version = _positiveInt(body['version']);
    _etag(response, version);
    final declaredAt = _dateOrNull(body['declaredAt']);
    if (declaredAt == null) throw const ProfileContractException();
    return AgeDeclarationResult(
      ageEligibility: age,
      communityEligible: false,
      version: version,
      declaredAt: declaredAt,
    );
  }

  static Map<String, dynamic> _body(BackendResponse response, int status) {
    if (response.status != status) throw const ProfileContractException();
    return _map(response.data);
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) throw const ProfileContractException();
    return value;
  }

  static void _etag(BackendResponse response, int version) {
    if (response.etag != '"profile-$version"') {
      throw const ProfileContractException();
    }
  }

  static String _string(Object? value, {RegExp? pattern}) {
    if (value is! String ||
        value.isEmpty ||
        (pattern != null && !pattern.hasMatch(value))) {
      throw const ProfileContractException();
    }
    return value;
  }

  static int _positiveInt(Object? value) {
    if (value is! int || value < 1) throw const ProfileContractException();
    return value;
  }

  static int _nonnegativeInt(Object? value) {
    if (value is! int || value < 0) throw const ProfileContractException();
    return value;
  }

  static String _age(Object? value) {
    if (value is! String ||
        !const {
          'UNKNOWN',
          'UNDER_18',
          'DECLARED_ADULT',
          'REVIEW_REQUIRED',
        }.contains(value)) {
      throw const ProfileContractException();
    }
    return value;
  }

  static DateTime? _dateOrNull(Object? value) {
    if (value == null) return null;
    if (value is! String) throw const ProfileContractException();
    final parsed = DateTime.tryParse(value);
    if (parsed == null || !parsed.isUtc) throw const ProfileContractException();
    return parsed;
  }
}
