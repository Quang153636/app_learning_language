import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/core/networking/backend_api_provider.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('local transport stays unavailable without explicit build opt-in', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      () => container.read(backendApiClientProvider),
      throwsA(
        isA<Object>().having(
          (error) => error.toString(),
          'configuration failure',
          contains('LOCAL_API_DISABLED'),
        ),
      ),
    );
  });

  test(
    'Riverpod transport seam accepts a test client and session reader',
    () async {
      final config = BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: true,
        baseUrl: 'http://127.0.0.1:3000/api/v1',
      );
      final container = ProviderContainer(
        overrides: [
          backendTransportConfigProvider.overrideWithValue(config),
          backendHttpClientProvider.overrideWithValue(
            MockClient((request) async {
              expect(request.headers['authorization'], 'Bearer ${'a' * 64}');
              return http.Response(
                '{"status":"ok"}',
                200,
                headers: {'content-type': 'application/json'},
              );
            }),
          ),
          backendSessionReaderProvider.overrideWithValue(() async => 'a' * 64),
        ],
      );
      addTearDown(container.dispose);

      final response = await container
          .read(backendApiClientProvider)
          .send(
            const BackendRequest(
              method: 'GET',
              path: '/me/session',
              requiresSession: true,
            ),
          );
      expect(response.data, {'status': 'ok'});
    },
  );
}
