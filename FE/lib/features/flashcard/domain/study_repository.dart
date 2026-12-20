/// Study owns accepted assessment and Progress credit. These are server facts.
final class StudyContractException implements Exception {
  const StudyContractException();
}

enum StudyRating { remembered, notRemembered }

final class StudyOption {
  const StudyOption({required this.id, required this.text});
  final String id, text;
}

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
    this.direction,
    this.options = const [],
    this.selectedOptionId,
    this.correctOptionId,
    this.correctAnswer,
    this.isCorrect,
  });
  final String id, front, status;
  final String? itemId;
  final int sequence, version;
  final bool revealed;
  final String? back, readingText, exampleTarget, exampleVi;
  final String? direction, selectedOptionId, correctOptionId, correctAnswer;
  final List<StudyOption> options;
  final bool? isCorrect;
}

final class StudySession {
  const StudySession({
    required this.id,
    required this.environmentId,
    required this.status,
    required this.version,
    required this.questions,
    this.mode = 'FLASHCARD',
    this.assessedCount,
  });
  final String id, environmentId, status;
  final String mode;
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
    this.selectedOptionId,
    this.correctOptionId,
    this.correctAnswer,
    this.isCorrect,
  });
  final String id, questionId, effectiveResult, vocabularyStatus;
  final int version, distinctItemsToday, xpToday;
  final bool goalCompleted;
  final String? selectedOptionId, correctOptionId, correctAnswer;
  final bool? isCorrect;
}

final class StudyHistoryEntry {
  const StudyHistoryEntry({
    required this.assessmentId,
    required this.sessionId,
    required this.redacted,
    required this.originalOrder,
    required this.effectiveResult,
    required this.mode,
    required this.acceptedAt,
    this.itemId,
  });
  final String assessmentId, sessionId, originalOrder, effectiveResult, mode;
  final DateTime acceptedAt;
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
  Future<StudySession> startQuiz(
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
  Future<StudyAssessment> assessQuiz(
    String sessionId,
    String questionId,
    String contextVersion,
    String optionId,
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
