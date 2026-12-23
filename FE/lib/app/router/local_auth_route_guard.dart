import '../../features/auth/presentation/auth_session_controller.dart';
import '../../features/learning_environment/presentation/learning_scope_controller.dart';

/// Local learning routes require the I11 session and matching Account scope.
String? localAuthRedirect(
  String path,
  AuthState auth,
  DateTime now, {
  LearningScopeState? learning,
  bool securityInbox = false,
}) {
  final verified = auth.canAccessLearningAt(now);
  if (securityInbox && path == '/__local/notifications') {
    return verified
        ? null
        : auth.phase == AuthPhase.unverified
        ? '/__local/reconnect'
        : '/login';
  }
  if (path == '/__local/home' ||
      path == '/__local/profile' ||
      path == '/__local/profile/settings' ||
      path == '/__local/switch-language' ||
      path == '/__local/choose-language' ||
      path == '/__local/library' ||
      path == '/__local/camera' ||
      path == '/__local/flashcard' ||
      path == '/__local/practice-history' ||
      path == '/__local/quiz' ||
      path.startsWith('/__local/vocabulary/')) {
    if (!verified) {
      return auth.phase == AuthPhase.unverified
          ? '/__local/reconnect'
          : '/login';
    }
    final sameSession =
        learning?.accountId == auth.session?.accountId &&
        learning?.sessionId == auth.session?.sessionId;
    if (!sameSession ||
        learning == null ||
        !const {
          LearningPhase.ready,
          LearningPhase.empty,
          LearningPhase.needsSelection,
        }.contains(learning.phase)) {
      return '/__local/session';
    }
    if (path == '/__local/home' && learning.phase == LearningPhase.empty) {
      return '/__local/choose-language';
    }
    if ((path == '/__local/profile' || path == '/__local/profile/settings') &&
        learning.phase != LearningPhase.ready) {
      return learning.phase == LearningPhase.empty
          ? '/__local/choose-language'
          : '/__local/switch-language';
    }
    if ((path == '/__local/library' ||
            path == '/__local/camera' ||
            path == '/__local/flashcard' ||
            path == '/__local/practice-history' ||
            path == '/__local/quiz' ||
            path.startsWith('/__local/vocabulary/')) &&
        learning.phase != LearningPhase.ready) {
      return learning.phase == LearningPhase.empty
          ? '/__local/choose-language'
          : '/__local/switch-language';
    }
    if (path == '/__local/home' &&
        learning.phase == LearningPhase.needsSelection) {
      return '/__local/switch-language';
    }
    if (path == '/__local/switch-language' &&
        !const {
          LearningPhase.ready,
          LearningPhase.needsSelection,
        }.contains(learning.phase)) {
      return '/__local/session';
    }
    if (path == '/__local/choose-language' &&
        learning.phase == LearningPhase.needsSelection) {
      return '/__local/switch-language';
    }
    return null;
  }
  if (path == '/__local/session') {
    if (verified) return securityInbox ? '/__local/notifications' : null;
    return auth.phase == AuthPhase.unverified ? '/__local/reconnect' : '/login';
  }
  if (path == '/__local/reconnect') {
    return verified ? '/__local/session' : null;
  }
  if (path == '/' || path == '/login') {
    if (verified) return '/__local/session';
    if (path == '/' && auth.phase == AuthPhase.unverified) {
      return '/__local/reconnect';
    }
  }
  return null;
}
