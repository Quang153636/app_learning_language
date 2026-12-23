import 'package:app_learning_language/app/app.dart';
import 'package:app_learning_language/core/networking/backend_api_provider.dart';
import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:app_learning_language/features/auth/presentation/auth_session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'an invalid 3011 build stops before opening Identity or reading a session',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            localBackendBuildRequestedProvider.overrideWithValue(true),
            backendTransportConfigProvider.overrideWith(
              (ref) => BackendTransportConfig.fromValues(
                enabled: true,
                debugMode: true,
                baseUrl: 'http://127.0.0.1:3011/api/v1',
              ),
            ),
            localIdentityRuntimeProvider.overrideWithValue(true),
            sessionStoreProvider.overrideWith(
              (ref) =>
                  throw StateError('Invalid build must not read a session'),
            ),
          ],
          child: const LingoLensApp(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Cấu hình Backend chưa hợp lệ'), findsOneWidget);
      expect(find.textContaining('LOCAL_API_BASE_URL_INVALID'), findsOneWidget);
      expect(find.textContaining('Bắt đầu học'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
