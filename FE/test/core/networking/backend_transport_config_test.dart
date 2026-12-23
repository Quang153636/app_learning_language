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

  test('D11 test instance requires its own debug declaration and port', () {
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: true,
        baseUrl: 'http://127.0.0.1:3011/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );
    final sandbox = BackendTransportConfig.fromValues(
      enabled: true,
      debugMode: true,
      d11TestInstance: true,
      baseUrl: 'http://127.0.0.1:3011/api/v1',
    );
    expect(sandbox.baseUri.port, 3011);
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: false,
        d11TestInstance: true,
        baseUrl: 'http://127.0.0.1:3011/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );
    expect(
      () => BackendTransportConfig.fromValues(
        enabled: true,
        debugMode: true,
        d11TestInstance: true,
        baseUrl: 'http://127.0.0.1:3000/api/v1',
      ),
      throwsA(isA<BackendConfigurationException>()),
    );
  });
}
