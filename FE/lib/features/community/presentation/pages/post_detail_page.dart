import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/community_preview_fixtures.dart';
import 'package:app_learning_language/features/community/presentation/preview/community_preview_reactions.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class PostDetailPage extends ConsumerStatefulWidget {
  const PostDetailPage({
    super.key,
    required this.languageCode,
    required this.post,
    required this.onBack,
  });
  final String languageCode;
  final CommunityPostPreview? post;
  final VoidCallback onBack;

  @override
  ConsumerState<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends ConsumerState<PostDetailPage> {
  final Set<String> likedComments = {};
  String? replyingTo;
  final commentDraft = TextEditingController();

  @override
  void dispose() {
    commentDraft.dispose();
    super.dispose();
  }

  void pending() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    ref.watch(communityPreviewReactionsProvider);
    final reactions = ref.read(communityPreviewReactionsProvider.notifier);
    final item = widget.post;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.postDetailBack,
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  Expanded(
                    child: Text(
                      s.postDetailTitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.cardTitle,
                    ),
                  ),
                  Chip(
                    backgroundColor: widget.languageCode == 'ZH'
                        ? AppColors.infoBackground
                        : AppColors.primarySoft,
                    label: Text(
                      widget.languageCode,
                      style: AppTypography.label.copyWith(
                        color: widget.languageCode == 'ZH'
                            ? AppColors.infoForeground
                            : AppColors.onPrimarySoft,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: s.postDetailReport,
                    onPressed: pending,
                    icon: const Icon(Icons.flag_outlined),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: item == null
                  ? Center(child: Text(s.postDetailMissing))
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(
                                AppSpacing.cardCompact,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        child: Text(
                                          item.author.substring(0, 1),
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.xs),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item.author,
                                              style: AppTypography.bodyStrong,
                                            ),
                                            Text(
                                              item.metadata,
                                              style: AppTypography.caption,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    item.title,
                                    style: AppTypography.cardTitle,
                                  ),
                                  const SizedBox(height: AppSpacing.xs),
                                  Text(
                                    item.detailBody ?? item.body,
                                    style: AppTypography.body,
                                  ),
                                  if (item.image != null) ...[
                                    const SizedBox(height: AppSpacing.xs),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: AspectRatio(
                                        aspectRatio: 16 / 9,
                                        child: Image.asset(
                                          item.image!,
                                          fit: BoxFit.cover,
                                          semanticLabel: s.communityImage,
                                        ),
                                      ),
                                    ),
                                  ],
                                  const Divider(),
                                  Wrap(
                                    alignment: WrapAlignment.spaceBetween,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => reactions.toggleLike(
                                          widget.languageCode,
                                          item,
                                        ),
                                        icon: Icon(
                                          reactions.liked(
                                                widget.languageCode,
                                                item,
                                              )
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color:
                                              reactions.liked(
                                                widget.languageCode,
                                                item,
                                              )
                                              ? Theme.of(context)
                                                    .colorScheme
                                                    .error
                                              : Theme.of(context)
                                                    .colorScheme
                                                    .onSurfaceVariant,
                                        ),
                                        label: Text(
                                          s.postDetailLikes(
                                            reactions.likeCount(
                                              widget.languageCode,
                                              item,
                                            ),
                                          ),
                                        ),
                                      ),
                                      TextButton.icon(
                                        onPressed: null,
                                        icon: const Icon(
                                          Icons.chat_bubble_outline,
                                        ),
                                        label: Text(
                                          s.postDetailCommentCount(
                                            item.comments,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: s.communityBookmark,
                                        onPressed: () =>
                                            reactions.toggleBookmark(
                                              widget.languageCode,
                                              item,
                                            ),
                                        isSelected: reactions.bookmarked(
                                          widget.languageCode,
                                          item,
                                        ),
                                        selectedIcon: const Icon(
                                          Icons.bookmark,
                                        ),
                                        icon: const Icon(Icons.bookmark_border),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            s.postDetailComments,
                            style: AppTypography.cardTitle,
                          ),
                          if (replyingTo != null)
                            Text(s.postDetailReplyingTo(replyingTo!)),
                          for (final comment
                              in CommunityPreviewFixtures.comments[item.id] ??
                                  <CommunityCommentPreview>[])
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.cardCompact,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: AppSpacing.xs,
                                      runSpacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        CircleAvatar(
                                          child: Text(
                                            comment.author.substring(0, 1),
                                          ),
                                        ),
                                        Text(
                                          comment.author,
                                          style: AppTypography.bodyStrong,
                                        ),
                                        Text(
                                          comment.time,
                                          style: AppTypography.caption,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      comment.body,
                                      style: AppTypography.body,
                                    ),
                                    Wrap(
                                      spacing: AppSpacing.xs,
                                      children: [
                                        TextButton(
                                          onPressed: () => setState(() {
                                            if (!likedComments.add(
                                              comment.id,
                                            )) {
                                              likedComments.remove(comment.id);
                                            }
                                          }),
                                          child: Text(
                                            s.postDetailCommentLikes(
                                              comment.likes +
                                                  (likedComments.contains(
                                                        comment.id,
                                                      )
                                                      ? 1
                                                      : 0),
                                            ),
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: () => setState(
                                            () => replyingTo = comment.author,
                                          ),
                                          child: Text(s.postDetailReply),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
            if (item != null)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact =
                        constraints.maxWidth < 350 ||
                        MediaQuery.textScalerOf(context).scale(1) > 1.4;
                    return Row(
                      children: [
                        if (!compact) ...[
                          const CircleAvatar(child: Icon(Icons.person_outline)),
                          const SizedBox(width: AppSpacing.xs),
                        ],
                        Expanded(
                          child: TextField(
                            key: const ValueKey('comment-input'),
                            controller: commentDraft,
                            decoration: InputDecoration(
                              hintText: s.postDetailCommentHint,
                            ),
                            minLines: 1,
                            maxLines: 3,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        IconButton.filled(
                          tooltip: s.postDetailSend,
                          onPressed: pending,
                          icon: const Icon(Icons.send_outlined),
                        ),
                      ],
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
