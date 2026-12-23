import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/notifications/data/notification_preferences_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );

  test(
    'N01 reads Account preferences with session and exact version ETag',
    () async {
      final remote = NotificationPreferencesRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            expect(request.method, 'GET');
            expect(request.url.path, '/api/v1/me/notification-preferences');
            expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
            return http.Response(
              jsonEncode({
                'learningEnabled': false,
                'communityEnabled': false,
                'version': 0,
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"notification-preferences-0"',
              },
            );
          }),
        ),
      );
      final value = await remote.read();
      expect(value.learningEnabled, isFalse);
      expect(value.communityEnabled, isFalse);
      expect(value.version, 0);
    },
  );

  test('N02 sends only chosen optional setting with exact If-Match', () async {
    final remote = NotificationPreferencesRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient((request) async {
          expect(request.method, 'PATCH');
          expect(request.headers['if-match'], '"notification-preferences-1"');
          expect(jsonDecode(request.body), {'learningEnabled': true});
          return http.Response(
            jsonEncode({
              'learningEnabled': true,
              'communityEnabled': false,
              'version': 2,
            }),
            200,
            headers: {
              'content-type': 'application/json',
              'etag': '"notification-preferences-2"',
            },
          );
        }),
      ),
    );
    final value = await remote.update(
      expectedVersion: 1,
      learningEnabled: true,
    );
    expect(value.version, 2);
    expect(value.learningEnabled, isTrue);
  });

  test(
    'N01 rejects mismatched ETag; N02 rejects empty patch locally',
    () async {
      var calls = 0;
      final remote = NotificationPreferencesRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            calls++;
            return http.Response(
              jsonEncode({
                'learningEnabled': false,
                'communityEnabled': false,
                'version': 1,
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"notification-preferences-0"',
              },
            );
          }),
        ),
      );
      await expectLater(
        remote.read(),
        throwsA(isA<NotificationPreferencesContractException>()),
      );
      await expectLater(
        remote.update(expectedVersion: 1),
        throwsA(isA<NotificationPreferencesContractException>()),
      );
      expect(calls, 1);
    },
  );
}
