final class VocabularyDraftContractException implements Exception {
  const VocabularyDraftContractException();
}

final class DraftContent {
  const DraftContent({
    required this.term,
    required this.meaningVi,
    required this.exampleTarget,
    required this.exampleVi,
    required this.contentVersion,
    this.readingText,
    this.readingKind,
    this.partOfSpeech,
  });
  final String term, meaningVi, exampleTarget, exampleVi;
  final int contentVersion;
  final String? readingText, readingKind, partOfSpeech;
}

final class DraftDuplicate {
  const DraftDuplicate(this.id, this.version, this.term, this.meaningVi);
  final String id;
  final int version;
  final String? term, meaningVi;
}

final class VocabularyDraftState {
  const VocabularyDraftState({
    required this.id,
    required this.status,
    required this.version,
    required this.generation,
    required this.environmentId,
    required this.language,
    required this.sourceRequestId,
    required this.sourceCandidateId,
    required this.sourceLabel,
    required this.sourceBox,
    required this.duplicateCandidates,
    this.content,
    this.failureCode,
    this.savedItemId,
  });
  final String id, status, environmentId, language;
  final int version, generation;
  final String sourceRequestId, sourceCandidateId, sourceLabel;
  final List<double> sourceBox;
  final DraftContent? content;
  final List<DraftDuplicate> duplicateCandidates;
  final String? failureCode, savedItemId;
}

final class DraftEdit {
  const DraftEdit({
    this.term,
    this.meaningVi,
    this.exampleTarget,
    this.exampleVi,
    this.readingText,
    this.readingKind,
  });
  final String? term, meaningVi, exampleTarget, exampleVi;
  final String? readingText, readingKind;
}

enum DuplicateDecision { createNew, distinctSense, useExisting }

final class ReviewedDuplicate {
  const ReviewedDuplicate(this.id, this.version);
  final String id;
  final int version;
}

final class DuplicateReview {
  const DuplicateReview({
    required this.decision,
    required this.reviewedCandidates,
    this.existingItemId,
  });
  final DuplicateDecision decision;
  final List<ReviewedDuplicate> reviewedCandidates;
  final String? existingItemId;
}

final class SavedVocabulary {
  const SavedVocabulary({
    required this.itemId,
    required this.environmentId,
    required this.term,
    required this.replayed,
  });
  final String itemId, environmentId, term;
  final bool replayed;
}

abstract interface class VocabularyDraftRepository {
  Future<VocabularyDraftState> create(
    String requestId,
    String candidateId,
    String contextVersion,
  );
  Future<VocabularyDraftState> read(String draftId, String contextVersion);
  Future<VocabularyDraftState> edit(
    String draftId,
    String contextVersion,
    int expectedVersion,
    DraftEdit edit,
  );
  Future<VocabularyDraftState> regenerate(
    String draftId,
    String contextVersion,
    int expectedVersion,
    String reason,
  );
  Future<SavedVocabulary> save(
    String draftId,
    String contextVersion,
    int expectedVersion,
    String sourceRequestId,
    String sourceCandidateId,
    DuplicateReview review,
    List<String> collectionIds,
    String intentKey,
  );
}
