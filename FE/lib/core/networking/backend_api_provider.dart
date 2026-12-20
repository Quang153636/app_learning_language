import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'backend_api_client.dart';
import 'backend_transport_config.dart';

/// Lazy DI: reading this provider requires explicit debug local API opt-in.
final backendTransportConfigProvider = Provider<BackendTransportConfig>((ref) {
  return BackendTransportConfig.fromBuildEnvironment();
});

final backendHttpClientProvider = Provider<http.Client>((ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
});

/// B3 has not selected a storage adapter; authenticated calls fail closed.
final backendSessionReaderProvider = Provider<BackendSessionTokenReader?>((
  ref,
) {
  return null;
});

final backendApiClientProvider = Provider<BackendApiClient>((ref) {
  return BackendApiClient(
    config: ref.watch(backendTransportConfigProvider),
    httpClient: ref.watch(backendHttpClientProvider),
    readSessionToken: ref.watch(backendSessionReaderProvider),
  );
});
