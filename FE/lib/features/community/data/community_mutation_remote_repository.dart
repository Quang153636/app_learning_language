import '../../../core/networking/backend_api_client.dart';
import '../domain/community_mutation_repository.dart';

final class CommunityMutationContractException implements Exception {
  const CommunityMutationContractException();
}

/// D11 test-instance contract. The runtime Community UI does not read this yet.
final class CommunityMutationRemoteRepository
    implements CommunityMutationRepository {
  const CommunityMutationRemoteRepository(this._client);
  final BackendApiClient _client;

  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _hex = RegExp(r'^[0-9a-fA-F]{64}$');

  static void _scope(String id, String context) {
    if (!_uuid.hasMatch(id) || !RegExp(r'^[1-9][0-9]*$').hasMatch(context)) {
      throw const CommunityMutationContractException();
    }
  }

  static void _version(int value) {
    if (value < 1 || value > 2147483647) {
      throw const CommunityMutationContractException();
    }
  }

  static String _id(BackendResponse response, int status) {
    final body = response.data;
    if (response.status != status ||
        body is! Map<String, dynamic> ||
        body['id'] is! String ||
        !_uuid.hasMatch(body['id'] as String)) {
      throw const CommunityMutationContractException();
    }
    return body['id'] as String;
  }

  @override
  Future<String> createPost(
    String environmentId,
    String context,
    String requestKey,
    String title,
    String body,
  ) async {
    _scope(environmentId, context);
    if (!_uuid.hasMatch(requestKey)) {
      throw const CommunityMutationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/community/posts',
        requiresSession: true,
        contextVersion: context,
        idempotencyKey: requestKey,
        jsonBody: {'title': title, 'body': body},
      ),
    );
    final id = _id(response, 201);
    if ((response.data as Map<String, dynamic>)['visibility'] != 'PENDING') {
      throw const CommunityMutationContractException();
    }
    return id;
  }

  @override
  Future<String> editPost(
    String postId,
    String context,
    int version,
    String title,
    String body,
  ) async {
    _scope(postId, context);
    _version(version);
    final response = await _client.send(
      BackendRequest(
        method: 'PATCH',
        path: '/community/posts/$postId',
        requiresSession: true,
        contextVersion: context,
        ifMatch: '"post-$version"',
        jsonBody: {'title': title, 'body': body},
      ),
    );
    final id = _id(response, 202);
    if ((response.data as Map<String, dynamic>)['status'] != 'PENDING') {
      throw const CommunityMutationContractException();
    }
    return id;
  }

  @override
  Future<void> deletePost(String postId, String context, int version) async {
    _scope(postId, context);
    _version(version);
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/community/posts/$postId/deletion-confirmations',
        requiresSession: true,
        contextVersion: context,
        ifMatch: '"post-$version"',
        jsonBody: {'confirmed': true},
      ),
    );
    if (response.status != 204) {
      throw const CommunityMutationContractException();
    }
  }

  @override
  Future<String> createComment(
    String postId,
    String context,
    String requestKey,
    String body, {
    String? parentCommentId,
  }) async {
    _scope(postId, context);
    if (!_uuid.hasMatch(requestKey) ||
        (parentCommentId != null && !_uuid.hasMatch(parentCommentId))) {
      throw const CommunityMutationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/community/posts/$postId/comments',
        requiresSession: true,
        contextVersion: context,
        idempotencyKey: requestKey,
        jsonBody: {'body': body, 'parentCommentId': ?parentCommentId},
      ),
    );
    final id = _id(response, 201);
    if ((response.data as Map<String, dynamic>)['visibility'] != 'PENDING') {
      throw const CommunityMutationContractException();
    }
    return id;
  }

  @override
  Future<String> editComment(
    String commentId,
    String context,
    int version,
    String body,
  ) async {
    _scope(commentId, context);
    _version(version);
    final response = await _client.send(
      BackendRequest(
        method: 'PATCH',
        path: '/community/comments/$commentId',
        requiresSession: true,
        contextVersion: context,
        ifMatch: '"comment-$version"',
        jsonBody: {'body': body},
      ),
    );
    final id = _id(response, 202);
    if ((response.data as Map<String, dynamic>)['status'] != 'PENDING') {
      throw const CommunityMutationContractException();
    }
    return id;
  }

  @override
  Future<void> deleteComment(
    String commentId,
    String context,
    int version,
  ) async {
    _scope(commentId, context);
    _version(version);
    final response = await _client.send(
      BackendRequest(
        method: 'DELETE',
        path: '/community/comments/$commentId',
        requiresSession: true,
        contextVersion: context,
        ifMatch: '"comment-$version"',
      ),
    );
    if (response.status != 204) {
      throw const CommunityMutationContractException();
    }
  }

  @override
  Future<CommunityReportReference> issueReference(
    String context,
    String targetKind,
    String targetId,
    int targetVersion,
    String acceptedRevisionId,
  ) async {
    _scope(targetId, context);
    _version(targetVersion);
    if (!_uuid.hasMatch(acceptedRevisionId) ||
        !const {'POST', 'COMMENT'}.contains(targetKind)) {
      throw const CommunityMutationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/community/report-references',
        requiresSession: true,
        contextVersion: context,
        jsonBody: {
          'targetKind': targetKind,
          'targetId': targetId,
          'targetVersion': targetVersion,
          'acceptedRevisionId': acceptedRevisionId,
        },
      ),
    );
    final body = response.data;
    if (response.status != 201 ||
        body is! Map<String, dynamic> ||
        body['reference'] is! String ||
        !_hex.hasMatch(body['reference'] as String) ||
        body['expiresAt'] is! String) {
      throw const CommunityMutationContractException();
    }
    final expires = DateTime.tryParse(body['expiresAt'] as String);
    if (expires == null) throw const CommunityMutationContractException();
    return CommunityReportReference(body['reference'] as String, expires);
  }

  @override
  Future<String> reportReferenced(
    String context,
    String targetKind,
    String reference,
    String targetAccountId,
    String submissionKey,
    String reasonCode,
  ) async {
    _scope(targetAccountId, context);
    if (!_hex.hasMatch(reference) ||
        !_uuid.hasMatch(submissionKey) ||
        !const {'ACCOUNT', 'POST', 'COMMENT'}.contains(targetKind)) {
      throw const CommunityMutationContractException();
    }
    return _report(context, {
      'targetKind': targetKind,
      'reference': reference,
      'targetAccountId': targetAccountId,
      'submissionKey': submissionKey,
      'reasonCode': reasonCode,
    });
  }

  @override
  Future<String> reportDirect(
    String context,
    String targetKind,
    String targetId,
    int targetVersion,
    String targetRevisionId,
    String submissionKey,
    String reasonCode,
  ) async {
    _scope(targetId, context);
    _version(targetVersion);
    if (!_uuid.hasMatch(targetRevisionId) ||
        !_uuid.hasMatch(submissionKey) ||
        !const {'POST', 'COMMENT'}.contains(targetKind)) {
      throw const CommunityMutationContractException();
    }
    return _report(context, {
      'targetKind': targetKind,
      'targetId': targetId,
      'targetVersion': targetVersion,
      'targetRevisionId': targetRevisionId,
      'submissionKey': submissionKey,
      'reasonCode': reasonCode,
    });
  }

  Future<String> _report(String context, Map<String, Object?> body) async {
    if (!const {
      'HARASSMENT',
      'SEXUAL_EXPLOITATION',
      'CHILD_SAFETY',
      'PRIVACY',
      'SPAM',
      'INTELLECTUAL_PROPERTY',
      'OTHER',
    }.contains(body['reasonCode'])) {
      throw const CommunityMutationContractException();
    }
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/community/reports',
        requiresSession: true,
        contextVersion: context,
        jsonBody: body,
      ),
    );
    final id = _id(response, 202);
    if ((response.data as Map<String, dynamic>)['status'] is! String) {
      throw const CommunityMutationContractException();
    }
    return id;
  }
}
