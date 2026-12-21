import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/library_remote_repository.dart';
import '../data/library_deletion_remote_repository.dart';
import '../domain/library_deletion_repository.dart';
import '../domain/library_repository.dart';

/// A provider key is bound to the verified Account, Session, Environment and context.
final class LibraryScope {
  const LibraryScope(
    this.accountId,
    this.sessionId,
    this.environmentId,
    this.contextVersion,
  );
  final String accountId, sessionId, environmentId, contextVersion;
  @override
  bool operator ==(Object other) =>
      other is LibraryScope &&
      other.accountId == accountId &&
      other.sessionId == sessionId &&
      other.environmentId == environmentId &&
      other.contextVersion == contextVersion;
  @override
  int get hashCode =>
      Object.hash(accountId, sessionId, environmentId, contextVersion);
}

final libraryRepositoryProvider = Provider<LibraryRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return LibraryRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final libraryDeletionRepositoryProvider = Provider<LibraryDeletionRepository>((
  ref,
) {
  final store = ref.watch(sessionStoreProvider);
  return LibraryDeletionRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

typedef LibraryPageKey = (LibraryScope, LibraryQuery);
typedef LibraryDetailKey = (LibraryScope, String);

final libraryPageProvider = FutureProvider.autoDispose
    .family<LibraryPage<LibraryItem>, LibraryPageKey>((ref, key) async {
      try {
        return await ref
            .watch(libraryRepositoryProvider)
            .browse(key.$1.environmentId, key.$1.contextVersion, key.$2);
      } on BackendApiException catch (error) {
        await _invalidateAuthOn401(ref, key.$1, error);
        rethrow;
      }
    });

final libraryCollectionsProvider = FutureProvider.autoDispose
    .family<List<LibraryCollection>, LibraryScope>((ref, scope) async {
      try {
        return await ref
            .watch(libraryRepositoryProvider)
            .collections(scope.environmentId, scope.contextVersion);
      } on BackendApiException catch (error) {
        await _invalidateAuthOn401(ref, scope, error);
        rethrow;
      }
    });

final libraryDetailProvider = FutureProvider.autoDispose
    .family<VocabularyDetail, LibraryDetailKey>((ref, key) async {
      try {
        final detail = await ref
            .watch(libraryRepositoryProvider)
            .detail(key.$2, key.$1.contextVersion);
        if (detail.item.environmentId != key.$1.environmentId) {
          throw const LibraryContractException();
        }
        return detail;
      } on BackendApiException catch (error) {
        await _invalidateAuthOn401(ref, key.$1, error);
        rethrow;
      }
    });

Future<void> _invalidateAuthOn401(
  Ref ref,
  LibraryScope scope,
  BackendApiException error,
) async {
  if (error.kind == BackendFailureKind.unauthenticated) {
    await ref
        .read(authSessionControllerProvider.notifier)
        .invalidateProtectedSession(
          accountId: scope.accountId,
          sessionId: scope.sessionId,
        );
  }
}
