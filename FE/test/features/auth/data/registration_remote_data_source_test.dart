import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/auth/data/registration_remote_data_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  const attemptId = '11111111-1111-4111-8111-111111111111';
  const accountId = '22222222-2222-4222-8222-222222222222';
  final flowSecret = 'a' * 64;

  test(
    'I01 passes separate human policy actions and validates continuation',
    () async {
      late http.Request sent;
      final remote = RegistrationRemoteDataSource(
        BackendApiClient(
          config: config,
          httpClient: MockClient((request) async {
            sent = request;
            return http.Response(
              jsonEncode({'attemptId': attemptId, 'flowSecret': flowSecret}),
              202,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final attempt = await remote.start(
        email: 'new-synthetic@example.test',
        displayName: 'Synthetic Learner',
        password: 'sample password only',
        termsVersion: 'terms-test-v2',
        privacyVersion: 'privacy-test-v2',
        termsAccepted: true,
        privacyAcknowledged: true,
      );
      expect(sent.url.path, '/api/v1/registrations/email');
      expect(sent.headers.containsKey('authorization'), isFalse);
      expect(jsonDecode(sent.body), {
        'email': 'new-synthetic@example.test',
        'displayName': 'Synthetic Learner',
        'password': 'sample password only',
        'termsVersion': 'terms-test-v2',
        'privacyVersion': 'privacy-test-v2',
        'termsAccepted': true,
        'privacyAcknowledged': true,
      });
      expect(attempt.attemptId, attemptId);
      expect(attempt.flowSecret, flowSecret);
    },
  );

  test(
    'I03/I04/I05 use the same transient attempt and exact policy versions',
    () async {
      final paths = <String>[];
      final remote = RegistrationRemoteDataSource(
        BackendApiClient(
          config: config,
          httpClient: MockClient((request) async {
            paths.add(request.url.path);
            if (paths.length == 1) {
              expect(jsonDecode(request.body), {'flowSecret': flowSecret});
              return http.Response(
                '{"accepted":true}',
                202,
                headers: {'content-type': 'application/json'},
              );
            }
            if (paths.length == 2) {
              expect(jsonDecode(request.body), {
                'flowSecret': flowSecret,
                'code': '012345',
              });
              return http.Response(
                '{"verified":true}',
                200,
                headers: {'content-type': 'application/json'},
              );
            }
            expect(jsonDecode(request.body), {
              'flowSecret': flowSecret,
              'termsVersion': 'terms-test-v2',
              'privacyVersion': 'privacy-test-v2',
              'termsAccepted': true,
              'privacyAcknowledged': true,
            });
            return http.Response(
              jsonEncode({'accountId': accountId}),
              201,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final attempt = RegistrationAttempt(
        attemptId: attemptId,
        flowSecret: flowSecret,
      );
      await remote.requestOtp(attempt);
      await remote.verifyOtp(attempt, '012345');
      final result = await remote.complete(
        attempt,
        termsVersion: 'terms-test-v2',
        privacyVersion: 'privacy-test-v2',
        termsAccepted: true,
        privacyAcknowledged: true,
      );
      expect(result, accountId);
      expect(paths, [
        '/api/v1/registrations/$attemptId/verification-requests',
        '/api/v1/registrations/$attemptId/email-verifications',
        '/api/v1/registrations/$attemptId/completion',
      ]);
    },
  );

  test(
    'malformed continuation and invalid OTP fail before transport',
    () async {
      var calls = 0;
      final remote = RegistrationRemoteDataSource(
        BackendApiClient(
          config: config,
          httpClient: MockClient((_) async {
            calls++;
            return http.Response('{}', 200);
          }),
        ),
      );
      await expectLater(
        remote.verifyOtp(
          RegistrationAttempt(attemptId: attemptId, flowSecret: flowSecret),
          '12345',
        ),
        throwsA(isA<RegistrationContractException>()),
      );
      expect(calls, 0);
    },
  );
}
