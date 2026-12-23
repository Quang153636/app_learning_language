import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../data/registration_remote_data_source.dart';
import '../domain/registration_repository.dart';

/// I01/I03/I04/I05 are available only through the explicit local runtime route.
final registrationRepositoryProvider = Provider<RegistrationRepository>((ref) {
  return RegistrationRemoteDataSource(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
    ),
  );
});
