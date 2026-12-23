import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/community_read_remote_repository.dart';
import '../data/community_mutation_remote_repository.dart';
import '../domain/community_read_repository.dart';
import '../domain/community_mutation_repository.dart';

/// Each future is keyed by Account and Environment context. No UI reads this yet.
typedef CommunityScope = ({
  String accountId,
  String environmentId,
  String contextVersion,
});

final communityReadRepositoryProvider = Provider<CommunityReadRepository>((
  ref,
) {
  final session = ref.watch(sessionStoreProvider);
  return CommunityReadRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: session.readToken,
    ),
  );
});

final communityMutationRepositoryProvider =
    Provider<CommunityMutationRepository>((ref) {
      final session = ref.watch(sessionStoreProvider);
      return CommunityMutationRemoteRepository(
        BackendApiClient(
          config: ref.watch(backendTransportConfigProvider),
          httpClient: ref.watch(backendHttpClientProvider),
          readSessionToken: session.readToken,
        ),
      );
    });

final communityFeedControllerProvider =
    FutureProvider.family<CommunityPostPage, CommunityScope>((ref, scope) {
      return ref
          .watch(communityReadRepositoryProvider)
          .feed(scope.environmentId, scope.contextVersion);
    });
