import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/networking/backend_api_client.dart';
import '../../../core/networking/backend_api_provider.dart';
import '../../auth/presentation/auth_session_controller.dart';
import '../data/learning_calendar_remote_repository.dart';
import '../data/profile_remote_repository.dart';

/// Account-scoped reads never reuse an older opaque session's result.
final class ProfileScope {
  const ProfileScope(this.accountId, this.sessionId);
  final String accountId, sessionId;

  @override
  bool operator ==(Object other) =>
      other is ProfileScope &&
      other.accountId == accountId &&
      other.sessionId == sessionId;
  @override
  int get hashCode => Object.hash(accountId, sessionId);
}

final class ProfileScopeException implements Exception {
  const ProfileScopeException();
}

final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return ProfileRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

final learningCalendarRepositoryProvider = Provider<LearningCalendarRepository>(
  (ref) {
    final store = ref.watch(sessionStoreProvider);
    return LearningCalendarRemoteRepository(
      BackendApiClient(
        config: ref.watch(backendTransportConfigProvider),
        httpClient: ref.watch(backendHttpClientProvider),
        readSessionToken: store.readToken,
      ),
    );
  },
);

final privateProfileProvider = FutureProvider.autoDispose
    .family<PrivateProfile, ProfileScope>((ref, scope) async {
      try {
        final profile = await ref.watch(profileRepositoryProvider).read();
        if (profile.accountId != scope.accountId) {
          throw const ProfileScopeException();
        }
        return profile;
      } on BackendApiException catch (error) {
        await _invalidateOn401(ref, scope, error);
        rethrow;
      }
    }, retry: (_, _) => null);

final learningCalendarProvider = FutureProvider.autoDispose
    .family<LearningCalendar, ProfileScope>((ref, scope) async {
      try {
        return await ref.watch(learningCalendarRepositoryProvider).read();
      } on BackendApiException catch (error) {
        await _invalidateOn401(ref, scope, error);
        rethrow;
      }
    }, retry: (_, _) => null);

Future<void> _invalidateOn401(
  Ref ref,
  ProfileScope scope,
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
