import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/pronunciation_remote_repository.dart';
import '../domain/pronunciation_repository.dart';

final pronunciationRepositoryProvider = Provider<PronunciationRepository>((
  ref,
) {
  final store = ref.watch(sessionStoreProvider);
  return PronunciationRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});
