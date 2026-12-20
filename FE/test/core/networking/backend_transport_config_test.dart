import 'package:app_learning_language/core/networking/backend_transport_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('local API requires explicit debug opt-in and a loopback route', () {
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: false,
        debugMode: true,
        baseUrl: 'http://10.0.2.2:3000/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: false,
        baseUrl: 'http://10.0.2.2:3000/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: true,
        baseUrl: 'http://192.168.1.4:3000/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );

    final config = BackendTransportConfig.fromValues(
      enabled: true,
      debugMode: true,
      baseUrl: 'http://10.0.2.2:3000/api/v1',
    );
    expect(config.baseUri.toString(), 'http://10.0.2.2:3000/api/v1/');
  });
}
