import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderException;
import 'package:http/http.dart' as http;

import 'backend_api_client.dart';
import 'backend_transport_config.dart';

final localBackendBuildRequestedProvider = Provider<bool>((ref) {
  return kDebugMode &&
      const bool.fromEnvironment('LINGOLENS_ENABLE_LOCAL_API') &&
      !const bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW');
});

/// Lazy DI: reading this provider requires explicit debug local API opt-in.
final backendTransportConfigProvider = Provider<BackendTransportConfig>(
  (ref) => BackendTransportConfig.fromBuildEnvironment(),
  retry: (_, _) => null,
);

final localBackendStartupIssueProvider = Provider<String?>((ref) {
  if (!ref.watch(localBackendBuildRequestedProvider)) return null;
  try {
    ref.watch(backendTransportConfigProvider);
    return null;
  } on BackendConfigurationException catch (error) {
    return error.code;
  } on ProviderException catch (error) {
    if (error.exception case final BackendConfigurationException failure) {
      return failure.code;
    }
    rethrow;
  }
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
