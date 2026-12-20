/// Study owns accepted assessment and Progress credit. These are server facts.
final class StudyContractException implements Exception {
  const StudyContractException();
}

enum StudyRating { remembered, notRemembered }

final class StudyQuestion {
  const StudyQuestion({
    required this.id,
    required this.itemId,
    required this.sequence,
    required this.front,
    required this.revealed,
    required this.version,
    required this.status,
    this.back,
    this.readingText,
    this.exampleTarget,
    this.exampleVi,
  });
  final String id, front, status;
  final String? itemId;
  final int sequence, version;
  final bool revealed;
  final String? back, readingText, exampleTarget, exampleVi;
}

final class StudySession {
  const StudySession({
    required this.id,
    required this.environmentId,
    required this.status,
    required this.version,
    required this.questions,
    this.assessedCount,
  });
  final String id, environmentId, status;
  final int version;
  final int? assessedCount;
  final List<StudyQuestion> questions;
}

final class StudyAssessment {
  const StudyAssessment({
    required this.id,
    required this.questionId,
    required this.effectiveResult,
    required this.version,
    required this.distinctItemsToday,
    required this.xpToday,
    required this.goalCompleted,
    required this.vocabularyStatus,
  });
  final String id, questionId, effectiveResult, vocabularyStatus;
  final int version, distinctItemsToday, xpToday;
  final bool goalCompleted;
}

final class StudyHistoryEntry {
  const StudyHistoryEntry({
    required this.assessmentId,
    required this.sessionId,
    required this.redacted,
    required this.originalOrder,
    required this.effectiveResult,
    this.itemId,
  });
  final String assessmentId, sessionId, originalOrder, effectiveResult;
  final String? itemId;
  final bool redacted;
}

final class StudyHistoryPage {
  const StudyHistoryPage({
    required this.items,
    required this.hasMore,
    this.nextCursor,
  });
  final List<StudyHistoryEntry> items;
  final bool hasMore;
  final String? nextCursor;
}

abstract interface class StudyRepository {
  Future<StudyHistoryPage> history(
    String environmentId,
    String contextVersion, {
    String? cursor,
    int limit = 20,
  });
  Future<StudySession> start(
    String environmentId,
    String contextVersion,
    String idempotencyKey, {
    String? collectionId,
  });
  Future<StudySession> read(
    String sessionId,
    String environmentId,
    String contextVersion,
  );
  Future<StudyQuestion> reveal(
    String sessionId,
    String questionId,
    String contextVersion,
    int expectedVersion,
  );
  Future<StudyAssessment> assess(
    String sessionId,
    String questionId,
    String contextVersion,
    StudyRating rating,
    int expectedVersion,
  );
  Future<StudySession> pause(
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  );
  Future<StudySession> complete(
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  );
  Future<void> abandon(
    String sessionId,
    String contextVersion,
    int expectedVersion,
  );
}
