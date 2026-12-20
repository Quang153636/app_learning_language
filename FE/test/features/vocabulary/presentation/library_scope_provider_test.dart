import 'dart:async';

import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/library_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'a late page for the old Environment cannot populate the new scope',
    () async {
      const oldScope = LibraryScope('account', 'session', 'env-old', '1');
      const newScope = LibraryScope('account', 'session', 'env-new', '2');
      final fake = _Repository();
      final container = ProviderContainer(
        overrides: [libraryRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
      final old = container.read(
        libraryPageProvider((oldScope, const LibraryQuery())).future,
      );
      final current = container.read(
        libraryPageProvider((newScope, const LibraryQuery())).future,
      );
      fake.complete(newScope.environmentId, 'new');
      expect((await current).items.single.term, 'new');
      fake.complete(oldScope.environmentId, 'old');
      expect((await old).items.single.term, 'old');
      expect(
        container
            .read(libraryPageProvider((newScope, const LibraryQuery())))
            .asData
            ?.value
            .items
            .single
            .term,
        'new',
      );
    },
  );
}

class _Repository implements LibraryRepository {
  final pending = <String, Completer<LibraryPage<LibraryItem>>>{};
  void complete(String environmentId, String term) {
    pending[environmentId]!.complete(
      LibraryPage(
        items: [
          LibraryItem(
            id: 'item',
            environmentId: environmentId,
            term: term,
            meaningVi: 'nghĩa',
            status: LibraryStatus.notStudied,
            reviewDue: false,
            contentVersion: 1,
            materialVersion: 1,
            savedAt: DateTime.utc(2026),
          ),
        ],
        nextCursor: null,
        hasMore: false,
      ),
    );
  }

  @override
  Future<LibraryPage<LibraryItem>> browse(
    String environmentId,
    String contextVersion,
    LibraryQuery query,
  ) =>
      (pending[environmentId] ??= Completer<LibraryPage<LibraryItem>>()).future;
  @override
  Future<List<LibraryCollection>> collections(
    String environmentId,
    String contextVersion,
  ) async => [];
  @override
  Future<LibraryCollection> createCollection(
    String environmentId,
    String contextVersion,
    String name,
  ) => throw UnimplementedError();
  @override
  Future<LibraryCollection> renameCollection(
    String collectionId,
    String contextVersion,
    String name,
    String etag,
  ) => throw UnimplementedError();
  @override
  Future<List<LibraryCollection>> addMembership(
    String environmentId,
    String contextVersion,
    String collectionId,
    String itemId,
    int expectedVersion,
  ) => throw UnimplementedError();
  @override
  Future<void> removeMembership(
    String collectionId,
    String itemId,
    String contextVersion,
    String etag,
  ) => throw UnimplementedError();
  @override
  Future<VocabularyDetail> detail(String itemId, String contextVersion) =>
      throw UnimplementedError();
  @override
  Future<VocabularyDetail> edit(
    String itemId,
    String contextVersion,
    String etag,
    Map<String, Object?> changes,
  ) => throw UnimplementedError();
}
