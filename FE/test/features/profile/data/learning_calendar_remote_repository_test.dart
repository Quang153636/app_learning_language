import 'dart:convert';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/profile/data/learning_calendar_remote_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final config = BackendTransportConfig.fromValues(
    enabled: true,
    debugMode: true,
    baseUrl: 'http://127.0.0.1:3000/api/v1',
  );
  const dayId = '11111111-1111-4111-8111-111111111111';

  test('P04 reads current and pending timezone without writing', () async {
    final remote = LearningCalendarRemoteRepository(
      BackendApiClient(
        config: config,
        readSessionToken: () async => 'a' * 64,
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url.path, '/api/v1/me/learning-calendar');
          expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
          return http.Response(
            jsonEncode({
              'currentZone': 'Asia/Ho_Chi_Minh',
              'pendingZone': 'Asia/Tokyo',
              'transitionStartedAt': '2026-12-21T00:00:00.000Z',
              'transitionEndsAt': '2026-12-22T00:00:00.000Z',
              'version': 2,
              'currentDay': {
                'id': dayId,
                'ordinal': '3',
                'startsAt': '2026-12-21T00:00:00.000Z',
                'endsAt': '2026-12-22T00:00:00.000Z',
                'zone': 'Asia/Ho_Chi_Minh',
                'transition': true,
              },
            }),
            200,
            headers: {
              'content-type': 'application/json',
              'etag': '"calendar-2"',
            },
          );
        }),
      ),
    );
    final result = await remote.read();
    expect(result.currentZone, 'Asia/Ho_Chi_Minh');
    expect(result.pendingZone, 'Asia/Tokyo');
    expect(result.currentDay?.ordinal, '3');
  });

  test(
    'P05 uses If-Match and accepts only matching version response',
    () async {
      final remote = LearningCalendarRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((request) async {
            expect(request.method, 'PUT');
            expect(request.url.path, '/api/v1/me/learning-timezone');
            expect(request.headers['if-match'], '"calendar-1"');
            expect(jsonDecode(request.body), {'zone': 'Asia/Tokyo'});
            return http.Response(
              jsonEncode({
                'currentZone': 'Asia/Ho_Chi_Minh',
                'pendingZone': 'Asia/Tokyo',
                'transitionStartedAt': '2026-12-21T00:00:00.000Z',
                'transitionEndsAt': '2026-12-22T00:00:00.000Z',
                'version': 2,
                'currentDay': null,
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"calendar-2"',
              },
            );
          }),
        ),
      );
      final result = await remote.changeTimezone('Asia/Tokyo', 1);
      expect(result.version, 2);
      expect(result.pendingZone, 'Asia/Tokyo');
    },
  );

  test(
    'P04 rejects malformed version and P05 rejects empty zone before request',
    () async {
      var calls = 0;
      final remote = LearningCalendarRemoteRepository(
        BackendApiClient(
          config: config,
          readSessionToken: () async => 'a' * 64,
          httpClient: MockClient((_) async {
            calls++;
            return http.Response(
              jsonEncode({
                'currentZone': 'Asia/Ho_Chi_Minh',
                'pendingZone': null,
                'transitionStartedAt': null,
                'transitionEndsAt': null,
                'version': 2,
                'currentDay': null,
              }),
              200,
              headers: {
                'content-type': 'application/json',
                'etag': '"calendar-1"',
              },
            );
          }),
        ),
      );
      await expectLater(
        remote.read(),
        throwsA(isA<CalendarContractException>()),
      );
      await expectLater(
        remote.changeTimezone('', 1),
        throwsA(isA<CalendarContractException>()),
      );
      expect(calls, 1);
    },
  );
}
