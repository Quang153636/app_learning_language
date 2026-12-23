import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/notification_preferences_remote_repository.dart';

final class NotificationPreferencesScope {
  const NotificationPreferencesScope(this.accountId, this.sessionId);

  final String accountId;
  final String sessionId;

  @override
  bool operator ==(Object other) =>
      other is NotificationPreferencesScope &&
      other.accountId == accountId &&
      other.sessionId == sessionId;

  @override
  int get hashCode => Object.hash(accountId, sessionId);
}

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>((ref) {
      final store = ref.watch(sessionStoreProvider);
      return NotificationPreferencesRemoteRepository(
        BackendApiClient(
          config: ref.watch(backendTransportConfigProvider),
          httpClient: ref.watch(backendHttpClientProvider),
          readSessionToken: store.readToken,
        ),
      );
    });

final notificationPreferencesProvider = FutureProvider.autoDispose
    .family<NotificationPreferences, NotificationPreferencesScope>((
      ref,
      scope,
    ) async {
      try {
        return await ref
            .watch(notificationPreferencesRepositoryProvider)
            .read();
      } on BackendApiException catch (error) {
        if (error.kind == BackendFailureKind.unauthenticated) {
          await ref
              .read(authSessionControllerProvider.notifier)
              .invalidateProtectedSession(
                accountId: scope.accountId,
                sessionId: scope.sessionId,
              );
        }
        rethrow;
      }
    }, retry: (_, _) => null);
