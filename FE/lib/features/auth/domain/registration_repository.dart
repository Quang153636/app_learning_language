/// Transient continuation for local registration. Never persist or log it.
final class RegistrationAttempt {
  const RegistrationAttempt({
    required this.attemptId,
    required this.flowSecret,
  });

  final String attemptId;
  final String flowSecret;
}

abstract interface class RegistrationRepository {
  Future<RegistrationAttempt> start({
    required String email,
    required String displayName,
    required String password,
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  });

  Future<void> requestOtp(RegistrationAttempt attempt);
  Future<void> verifyOtp(RegistrationAttempt attempt, String code);
  Future<String> complete(
    RegistrationAttempt attempt, {
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  });
}
