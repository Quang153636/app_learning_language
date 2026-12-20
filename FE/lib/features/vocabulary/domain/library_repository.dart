enum LibrarySort { newest, oldest }

enum LibraryStatus { notStudied, learning, needsReview, mastered }

final class LibraryQuery {
  const LibraryQuery({
    this.search,
    this.sort = LibrarySort.newest,
    this.limit = 20,
    this.cursor,
    this.collectionId,
    this.status,
    this.reviewDue,
  });
  final String? search;
  final LibrarySort sort;
  final int limit;
  final String? cursor;
  final String? collectionId;
  final LibraryStatus? status;
  final bool? reviewDue;

  @override
  bool operator ==(Object other) =>
      other is LibraryQuery &&
      other.search == search &&
      other.sort == sort &&
      other.limit == limit &&
      other.cursor == cursor &&
      other.collectionId == collectionId &&
      other.status == status &&
      other.reviewDue == reviewDue;
  @override
  int get hashCode =>
      Object.hash(search, sort, limit, cursor, collectionId, status, reviewDue);
}

final class LibraryItem {
  const LibraryItem({
    required this.id,
    required this.environmentId,
    required this.term,
    required this.meaningVi,
    required this.status,
    required this.reviewDue,
    required this.contentVersion,
    required this.materialVersion,
    this.readingText,
    this.readingKind,
    this.exampleTarget,
    this.exampleVi,
    required this.savedAt,
  });
  final String id, environmentId;
  final String? term,
      meaningVi,
      readingText,
      readingKind,
      exampleTarget,
      exampleVi;
  final LibraryStatus status;
  final bool reviewDue;
  final int contentVersion, materialVersion;
  final DateTime savedAt;
}

final class LibraryPage<T> {
  const LibraryPage({
    required this.items,
    required this.nextCursor,
    required this.hasMore,
  });
  final List<T> items;
  final String? nextCursor;
  final bool hasMore;
}

final class LibraryCollection {
  const LibraryCollection({
    required this.id,
    required this.name,
    required this.version,
    required this.itemCount,
  });
  final String id, name;
  final int version, itemCount;
  String get etag => '"collection-$version"';
}

final class VocabularyDetail {
  const VocabularyDetail({
    required this.item,
    required this.language,
    required this.etag,
    this.sourceLabel,
    this.partOfSpeech,
    this.nextDueOrdinal,
  });
  final LibraryItem item;
  final String language, etag;
  final String? sourceLabel, partOfSpeech;
  final String? nextDueOrdinal;
}

final class LibraryContractException implements Exception {
  const LibraryContractException();
}

abstract interface class LibraryRepository {
  Future<LibraryPage<LibraryItem>> browse(
    String environmentId,
    String contextVersion,
    LibraryQuery query,
  );
  Future<List<LibraryCollection>> collections(
    String environmentId,
    String contextVersion,
  );
  Future<LibraryCollection> createCollection(
    String environmentId,
    String contextVersion,
    String name,
  );
  Future<LibraryCollection> renameCollection(
    String collectionId,
    String contextVersion,
    String name,
    String etag,
  );
  Future<List<LibraryCollection>> addMembership(
    String environmentId,
    String contextVersion,
    String collectionId,
    String itemId,
    int expectedVersion,
  );
  Future<void> removeMembership(
    String collectionId,
    String itemId,
    String contextVersion,
    String etag,
  );
  Future<VocabularyDetail> detail(String itemId, String contextVersion);
  Future<VocabularyDetail> edit(
    String itemId,
    String contextVersion,
    String etag,
    Map<String, Object?> changes,
  );
}
