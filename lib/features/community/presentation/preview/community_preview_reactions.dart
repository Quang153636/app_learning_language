import 'package:app_learning_language/features/community/presentation/preview/community_preview_fixtures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef CommunityPreviewReaction = ({bool liked, bool bookmarked});

final communityPreviewReactionsProvider =
    NotifierProvider<
      CommunityPreviewReactions,
      Map<String, CommunityPreviewReaction>
    >(CommunityPreviewReactions.new);

class CommunityPreviewReactions
    extends Notifier<Map<String, CommunityPreviewReaction>> {
  @override
  Map<String, CommunityPreviewReaction> build() => {};

  String _key(String language, CommunityPostPreview post) =>
      '$language:${post.id}';

  CommunityPreviewReaction _reaction(
    String language,
    CommunityPostPreview post,
  ) =>
      state[_key(language, post)] ??
      (liked: post.liked, bookmarked: post.bookmarked);

  bool liked(String language, CommunityPostPreview post) =>
      _reaction(language, post).liked;

  bool bookmarked(String language, CommunityPostPreview post) =>
      _reaction(language, post).bookmarked;

  int likeCount(String language, CommunityPostPreview post) =>
      post.likes + (liked(language, post) ? 1 : 0) - (post.liked ? 1 : 0);

  void toggleLike(String language, CommunityPostPreview post) {
    final current = _reaction(language, post);
    state = {
      ...state,
      _key(language, post): (
        liked: !current.liked,
        bookmarked: current.bookmarked,
      ),
    };
  }

  void toggleBookmark(String language, CommunityPostPreview post) {
    final current = _reaction(language, post);
    state = {
      ...state,
      _key(language, post): (
        liked: current.liked,
        bookmarked: !current.bookmarked,
      ),
    };
  }
}
