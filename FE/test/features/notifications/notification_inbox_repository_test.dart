import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/notifications/data/notification_inbox_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'uses the Inbox watermark and scoped I14 grant without automatic replay',
    () async {
      final calls = <String>[];
      final repository = NotificationInboxRepository(
        BackendApiClient(
          config: BackendTransportConfig.fromValues(
            enabled: true,
            debugMode: true,
            d11TestInstance: true,
            baseUrl: 'http://127.0.0.1:3011/api/v1/',
          ),
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            calls.add(request.url.path);
            expect(request.headers['Authorization'], 'Bearer ${'a' * 64}');
            Object payload = <String, Object>{};
            switch (request.url.path) {
              case '/api/v1/me/notifications':
                expect(request.url.queryParameters['category'], 'UNREAD');
                payload = {
                  'items': [],
                  'readAllWatermark': 'server-watermark',
                  'nextCursor': null,
                };
              case '/api/v1/me/notifications/read-all':
                expect(jsonDecode(request.body), {
                  'watermark': 'server-watermark',
                });
                payload = {'count': 0};
              case '/api/v1/me/reauthentications':
                expect(
                  jsonDecode(request.body)['operationScope'],
                  'PASSWORD_CHANGE',
                );
                payload = {'grant': 'b' * 64};
              case '/api/v1/me/password-changes':
                expect(request.headers['X-Reauthentication-Grant'], 'b' * 64);
                throw http.ClientException('response lost');
            }
            return http.Response(
              jsonEncode(payload),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final page = await repository.list(unread: true);
      await repository.markAll(page.watermark);
      await expectLater(
        repository.changePassword('current synthetic', 'new synthetic'),
        throwsA(isA<BackendApiException>()),
      );
      expect(calls, [
        '/api/v1/me/notifications',
        '/api/v1/me/notifications/read-all',
        '/api/v1/me/reauthentications',
        '/api/v1/me/password-changes',
      ]);
    },
  );
}
