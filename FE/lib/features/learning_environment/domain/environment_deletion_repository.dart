final class EnvironmentDeletionContractException implements Exception {
  const EnvironmentDeletionContractException();
}

final class EnvironmentReauthGrant {
  const EnvironmentReauthGrant(this.grant, this.expiresAt);
  final String grant;
  final DateTime expiresAt;
}

final class EnvironmentDeletionReceipt {
  const EnvironmentDeletionReceipt({
    required this.deletionId,
    required this.environmentId,
    required this.activeEnvironmentId,
    required this.contextVersion,
    required this.status,
    required this.acceptedAt,
    required this.cleanupDueAt,
    required this.completedAt,
  });
  final String deletionId, environmentId, contextVersion, status;
  final String? activeEnvironmentId;
  final DateTime acceptedAt, cleanupDueAt;
  final DateTime? completedAt;
}

abstract interface class EnvironmentDeletionRepository {
  Future<EnvironmentReauthGrant> reauthenticate(String password);
  Future<EnvironmentDeletionReceipt> deleteEnvironment({
    required String environmentId,
    required String contextVersion,
    required String etag,
    required String idempotencyKey,
    required String grant,
    String? replacementEnvironmentId,
  });
}
