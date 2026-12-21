/// V08 and L07 are separate confirmed commands. The Backend owns redaction.
abstract interface class LibraryDeletionRepository {
  Future<void> deleteVocabulary({
    required String itemId,
    required String contextVersion,
    required String etag,
  });

  Future<void> deleteCollection({
    required String collectionId,
    required String contextVersion,
    required String etag,
  });
}

final class LibraryDeletionContractException implements Exception {
  const LibraryDeletionContractException();
}
