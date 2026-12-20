import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../../vocabulary/data/vocabulary_draft_remote_repository.dart';
import '../../vocabulary/domain/vocabulary_draft_repository.dart';
import '../data/camera_image_source.dart';
import '../data/camera_remote_repository.dart';
import '../domain/camera_image_source.dart';
import '../domain/camera_repository.dart';

final cameraRepositoryProvider = Provider<CameraRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return CameraRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final vocabularyDraftRepositoryProvider = Provider<VocabularyDraftRepository>((
  ref,
) {
  final store = ref.watch(sessionStoreProvider);
  return VocabularyDraftRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final deviceCameraSourceProvider = Provider<CameraImageSource>(
  (ref) => DeviceCameraImageSource(),
);

final debugSampleCameraSourceProvider = Provider<CameraImageSource>(
  (ref) => const DebugSampleCameraImageSource(
    enabled: bool.fromEnvironment('LINGOLENS_D7_DEBUG_SAMPLE'),
  ),
);
