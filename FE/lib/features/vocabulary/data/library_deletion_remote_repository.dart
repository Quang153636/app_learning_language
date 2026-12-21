import '../../../core/networking/backend_api_client.dart';
import '../domain/library_deletion_repository.dart';

final class LibraryDeletionRemoteRepository
    implements LibraryDeletionRepository {
  const LibraryDeletionRemoteRepository(this._client);
  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _context = RegExp(r'^[1-9][0-9]*$');

  @override
  Future<void> deleteVocabulary({
    required String itemId,
    required String contextVersion,
    required String etag,
  }) => _delete(
    itemId,
    contextVersion,
    etag,
    'vocabulary',
    '/vocabulary-items/$itemId/deletion-confirmations',
  );

  @override
  Future<void> deleteCollection({
    required String collectionId,
    required String contextVersion,
    required String etag,
  }) => _delete(
    collectionId,
    contextVersion,
    etag,
    'collection',
    '/collections/$collectionId/deletion-confirmations',
  );

  Future<void> _delete(
    String id,
    String contextVersion,
    String etag,
    String kind,
    String path,
  ) async {
    if (!_uuid.hasMatch(id) ||
        !_context.hasMatch(contextVersion) ||
        !RegExp('^"$kind-[1-9][0-9]*"\$').hasMatch(etag)) {
      throw const LibraryDeletionContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: path,
        requiresSession: true,
        contextVersion: contextVersion,
        ifMatch: etag,
        jsonBody: const {'confirmDeletion': true},
      ),
    );
    if (response.status != 204 || response.data != null) {
      throw const LibraryDeletionContractException();
    }
  }
}
