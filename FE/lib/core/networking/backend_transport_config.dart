import 'package:flutter/foundation.dart';

class BackendConfigurationException implements Exception {
  const BackendConfigurationException(this.code);

  final String code;

  @override
  String toString() => 'BackendConfigurationException($code)';
}

/// Explicit local-only transport settings. Build declarations are not secrets.
final class BackendTransportConfig {
  BackendTransportConfig._(this.baseUri, this.requestTimeout);

  final Uri baseUri;
  final Duration requestTimeout;

  static BackendTransportConfig fromBuildEnvironment() => fromValues(
    enabled: const bool.fromEnvironment('LINGOLENS_ENABLE_LOCAL_API'),
    debugMode: kDebugMode,
    baseUrl: const String.fromEnvironment('LINGOLENS_API_BASE_URL'),
    d11TestInstance: const bool.fromEnvironment('LINGOLENS_D11_TEST_INSTANCE'),
  );

  static BackendTransportConfig fromValues({
    required bool enabled,
    required bool debugMode,
    required String baseUrl,
    bool d11TestInstance = false,
    Duration requestTimeout = const Duration(seconds: 15),
  }) {
    if (!enabled) {
      throw const BackendConfigurationException('LOCAL_API_DISABLED');
    }
    if (!debugMode) {
      throw const BackendConfigurationException('LOCAL_API_DEBUG_ONLY');
    }
    final uri = Uri.tryParse(baseUrl);
    if (uri == null ||
        uri.scheme != 'http' ||
        !const {'127.0.0.1', 'localhost', '10.0.2.2'}.contains(uri.host) ||
        uri.port != (d11TestInstance ? 3011 : 3000) ||
        (uri.path != '/api/v1' && uri.path != '/api/v1/') ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        requestTimeout <= Duration.zero) {
      throw const BackendConfigurationException('LOCAL_API_BASE_URL_INVALID');
    }
    return BackendTransportConfig._(
      uri.replace(path: '/api/v1/'),
      requestTimeout,
    );
  }
}
