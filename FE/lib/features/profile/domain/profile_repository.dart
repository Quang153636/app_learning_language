final class ProfileEnvironment {
  const ProfileEnvironment({
    required this.id,
    required this.language,
    required this.active,
    required this.xp,
    required this.savedWords,
  });
  final String id, language;
  final bool active;
  final int xp, savedWords;
}

final class PendingProfileName {
  const PendingProfileName({required this.id, required this.proposedName});
  final String id, proposedName;
}

final class PrivateProfile {
  const PrivateProfile({
    required this.accountId,
    required this.displayName,
    required this.contactEmail,
    required this.version,
    required this.ageEligibility,
    required this.ageDeclaredAt,
    required this.communityEligible,
    required this.pendingName,
    required this.totalXp,
    required this.totalSavedWords,
    required this.environments,
  });
  final String accountId, displayName, contactEmail, ageEligibility;
  final int version, totalXp, totalSavedWords;
  final DateTime? ageDeclaredAt;
  final bool communityEligible;
  final PendingProfileName? pendingName;
  final List<ProfileEnvironment> environments;
}

final class AgeDeclarationResult {
  const AgeDeclarationResult({
    required this.ageEligibility,
    required this.communityEligible,
    required this.version,
    required this.declaredAt,
  });
  final String ageEligibility;
  final bool communityEligible;
  final int version;
  final DateTime declaredAt;
}

abstract interface class ProfileRepository {
  Future<PrivateProfile> read();
  Future<AgeDeclarationResult> declareAge(
    int expectedVersion,
    String declaration,
  );
}
