import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/environment_deletion_remote_repository.dart';
import '../domain/environment_deletion_repository.dart';

final environmentDeletionRepositoryProvider =
    Provider<EnvironmentDeletionRepository>((ref) {
      final store = ref.watch(sessionStoreProvider);
      return EnvironmentDeletionRemoteRepository(
        BackendApiClient(
          config: ref.watch(backendTransportConfigProvider),
          httpClient: ref.watch(backendHttpClientProvider),
          readSessionToken: store.readToken,
        ),
      );
    });
