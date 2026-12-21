import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/profile/data/profile_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  const accountId = '11111111-1111-4111-8111-111111111111';
  const environmentId = '22222222-2222-4222-8222-222222222222';

  test('M01 reads only owned private profile with matching ETag', () async {
    final remote = ProfileRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/me/profile');
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          return http.Response(
            jsonEncode({
              'accountId': accountId,
              'displayName': 'Synthetic Learner',
              'contactEmail': 'synthetic@example.test',
              'version': 2,
              'ageEligibility': 'UNKNOWN',
              'ageDeclaredAt': null,
              'communityEligible': false,
              'avatar': null,
              'pendingNameRevision': null,
              'totalXp': 5,
              'totalSavedWords': 1,
              'environments': [
                {
                  'id': environmentId,
                  'language': 'EN',
                  'active': true,
                  'xp': 5,
                  'savedWords': 1,
                },
              ],
            }),
            200,
            headers: {
              'content-type': 'application/json',
              'etag': '"profile-2"',
            },
          );
        }),
      ),
    );
    final profile = await remote.read();
    expect(profile.accountId, accountId);
    expect(profile.displayName, 'Synthetic Learner');
    expect(profile.totalXp, 5);
    expect(profile.environments.single.id, environmentId);
    expect(profile.version, 2);
  });

  test(
    'M06 sends current profile precondition and never grants Community',
    () async {
      final remote = ProfileRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            expect(request.method, 'POST');
            expect(request.url.path, '/api/v1/me/age-declarations');
            expect(request.headers['if-match'], '"profile-2"');
            expect(jsonDecode(request.body), {'declaration': 'DECLARED_ADULT'});
            return http.Response(
              jsonEncode({
                'ageEligibility': 'DECLARED_ADULT',
                'communityEligible': false,
                'version': 3,
                'declaredAt': '2026-12-21T00:00:00.000Z',
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"profile-3"',
              },
            );
          }),
        ),
      );
      final result = await remote.declareAge(2, 'DECLARED_ADULT');
      expect(result.communityEligible, isFalse);
      expect(result.version, 3);
    },
  );

  test(
    'M01 rejects mismatched ETag and M06 rejects invalid declaration locally',
    () async {
      var calls = 0;
      final remote = ProfileRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            calls++;
            return http.Response(
              jsonEncode({
                'accountId': accountId,
                'displayName': 'Synthetic Learner',
                'contactEmail': 'synthetic@example.test',
                'version': 2,
                'ageEligibility': 'UNKNOWN',
                'ageDeclaredAt': null,
                'communityEligible': false,
                'avatar': null,
                'pendingNameRevision': null,
                'totalXp': 0,
                'totalSavedWords': 0,
                'environments': [],
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"profile-1"',
              },
            );
          }),
        ),
      );
      await expectLater(
        remote.read(),
        throwsA(isA<ProfileContractException>()),
      );
      await expectLater(
        remote.declareAge(2, 'GUESSED_ADULT'),
        throwsA(isA<ProfileContractException>()),
      );
      expect(calls, 1);
    },
  );
}
