/// The Backend is authoritative for Environment identity, context and credit.
final class LearningContractException implements Exception {
  const LearningContractException();
  @override
  String toString() => 'LearningContractException';
}

final class LearningProgress {
  const LearningProgress({
    required this.environmentId,
    required this.distinctItemsToday,
    required this.xpToday,
    required this.goalTarget,
    required this.pendingGoal,
    required this.streakDays,
    required this.dueCount,
    required this.vocabularyTotal,
    this.needsReviewCount = 0,
    this.masteredCount = 0,
  });
  final String environmentId;
  final int distinctItemsToday;
  final int xpToday;
  final int goalTarget;
  final int? pendingGoal;
  final int streakDays;
  final int dueCount;
  final int vocabularyTotal;
  final int needsReviewCount;
  final int masteredCount;
}

final class LearningEnvironment {
  const LearningEnvironment({
    required this.id,
    required this.language,
    required this.active,
    required this.currentGoal,
    required this.pendingGoal,
    required this.goalEtag,
    this.environmentEtag,
    required this.progress,
  });
  final String id;
  final String language;
  final bool active;
  final int currentGoal;
  final int? pendingGoal;
  final String goalEtag;
  final String? environmentEtag;
  final LearningProgress progress;
}

final class CreatedEnvironment {
  const CreatedEnvironment(this.id, this.language, this.active);
  final String id;
  final String language;
  final bool active;
}

final class ActiveSelection {
  const ActiveSelection(this.environmentId, this.contextVersion);
  final String environmentId;
  final String contextVersion;
}

final class GoalChange {
  const GoalChange({
    required this.currentGoal,
    required this.pendingGoal,
    required this.etag,
  });
  final int currentGoal;
  final int? pendingGoal;
  final String etag;
}

final class LearningStatistics {
  const LearningStatistics({
    required this.environmentId,
    required this.savedItems,
    required this.distinctPracticedItems,
    required this.xpEarned,
  });
  final String environmentId;
  final int savedItems;
  final int distinctPracticedItems;
  final int xpEarned;
}

abstract interface class LearningRepository {
  Future<List<LearningEnvironment>> listEnvironments();
  Future<CreatedEnvironment> createEnvironment({
    required String language,
    required int goal,
    String? confirmedLearningZone,
    required String idempotencyKey,
  });
  Future<ActiveSelection> switchEnvironment(
    String environmentId,
    String expectedContextVersion,
  );
  Future<GoalChange> changeGoal(
    String environmentId,
    int goal,
    String goalEtag,
  );
  Future<LearningProgress> overview(
    String environmentId,
    String contextVersion,
  );
  Future<LearningStatistics> statistics(
    String environmentId,
    String contextVersion, {
    String range = 'overall',
  });
}
