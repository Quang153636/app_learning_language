final class CommunityPostView {
  const CommunityPostView({
    required this.id,
    required this.version,
    this.title,
    this.body,
    this.authorAccountId,
    this.acceptedRevisionId,
    this.likeVersion,
    this.bookmarkVersion,
  });
  final String id;
  final int version;
  final String? title;
  final String? body;
  final String? authorAccountId;
  final String? acceptedRevisionId;
  final int? likeVersion;
  final int? bookmarkVersion;
}

final class CommunityPostPage {
  const CommunityPostPage(this.items, this.nextCursor);
  final List<CommunityPostView> items;
  final String? nextCursor;
}

abstract interface class CommunityReadRepository {
  Future<CommunityPostPage> feed(
    String environmentId,
    String contextVersion, {
    String? cursor,
    String sort = 'NEWEST',
  });
  Future<CommunityPostView> detail(String postId, String contextVersion);
  Future<CommunityPostPage> comments(
    String postId,
    String contextVersion, {
    String? cursor,
  });

  /// A 204 removal has no version; callers refetch before the next mutation.
  Future<int?> setInteraction(
    String postId,
    String contextVersion,
    String kind,
    int relationVersion,
    bool active,
  );
}
