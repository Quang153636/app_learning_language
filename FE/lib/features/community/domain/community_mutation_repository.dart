final class CommunityReportReference {
  const CommunityReportReference(this.token, this.expiresAt);
  final String token;
  final DateTime expiresAt;
}

/// Test-instance commands. Callers retain the original context and submission key.
abstract interface class CommunityMutationRepository {
  Future<String> createPost(
    String environmentId,
    String context,
    String requestKey,
    String title,
    String body,
  );
  Future<String> editPost(
    String postId,
    String context,
    int version,
    String title,
    String body,
  );
  Future<void> deletePost(String postId, String context, int version);
  Future<String> createComment(
    String postId,
    String context,
    String requestKey,
    String body, {
    String? parentCommentId,
  });
  Future<String> editComment(
    String commentId,
    String context,
    int version,
    String body,
  );
  Future<void> deleteComment(String commentId, String context, int version);
  Future<CommunityReportReference> issueReference(
    String context,
    String targetKind,
    String targetId,
    int targetVersion,
    String acceptedRevisionId,
  );
  Future<String> reportReferenced(
    String context,
    String targetKind,
    String reference,
    String targetAccountId,
    String submissionKey,
    String reasonCode,
  );
  Future<String> reportDirect(
    String context,
    String targetKind,
    String targetId,
    int targetVersion,
    String targetRevisionId,
    String submissionKey,
    String reasonCode,
  );
}
