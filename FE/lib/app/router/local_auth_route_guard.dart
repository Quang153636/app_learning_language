import '../../features/auth/presentation/auth_session_controller.dart';

/// The local runtime has no learning route until D2. Its session route is gated.
String? localAuthRedirect(String path, AuthState auth, DateTime now) {
  final verified = auth.canAccessLearningAt(now);
  if (path == '/__local/session') {
    if (verified) return null;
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
