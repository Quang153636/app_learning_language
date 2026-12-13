import 'package:material_ui/material_ui.dart';
import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/community_preview_fixtures.dart';
import 'package:app_learning_language/features/community/presentation/preview/community_preview_reactions.dart';
import 'package:app_learning_language/features/community/presentation/widgets/study_groups_section.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CommunityPage extends ConsumerStatefulWidget {
  const CommunityPage({
    super.key,
    required this.languageCode,
    required this.onHome,
    required this.onCamera,
    required this.onLearning,
    required this.onProfile,
    required this.onCreatePost,
    required this.onCreateStudyGroup,
    required this.onJoinStudyGroup,
    required this.onMessageFriend,
    required this.onPostDetail,
    required this.onNotifications,
  });
  final String languageCode;
  final ValueChanged<String> onHome;
  final ValueChanged<String> onCamera;
  final ValueChanged<String> onLearning;
  final ValueChanged<String> onProfile;
  final ValueChanged<String> onCreatePost;
  final ValueChanged<String> onCreateStudyGroup;
  final ValueChanged<String> onJoinStudyGroup;
  final void Function(String languageCode, String friendId) onMessageFriend;
  final void Function(String languageCode, String postId) onPostDetail;
  final ValueChanged<String> onNotifications;
  @override
  ConsumerState<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends ConsumerState<CommunityPage> {
  late String languageCode = widget.languageCode;
  int tabIndex = 0;
  final Map<String, int> filters = {};
  int get filter => filters[languageCode] ?? 0;
  set filter(int value) => filters[languageCode] = value;
  void pending() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
      );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(communityPreviewReactionsProvider);
    final reactions = ref.read(communityPreviewReactionsProvider.notifier);
    final s = AppLocalizations.of(context);
    final zh = languageCode == 'ZH';
    final posts =
        (zh
                ? CommunityPreviewFixtures.chinese
                : CommunityPreviewFixtures.english)
            .where((p) => filter != 2 || p.image != null)
            .toList();
    if (filter == 1) posts.sort((a, b) => b.likes.compareTo(a.likes));
    Widget communityTab(String label, bool selected, VoidCallback onPressed) {
      final colors = Theme.of(context).colorScheme;
      return Semantics(
        selected: selected,
        child: TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            minimumSize: const Size(0, AppSpacing.controlMinHeight),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            backgroundColor: selected ? colors.surface : Colors.transparent,
            foregroundColor: selected
                ? colors.primary
                : colors.onSurfaceVariant,
            textStyle: AppTypography.label,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.control),
            ),
          ),
          child: Text(label, textAlign: TextAlign.center),
        ),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final availableTitleWidth =
                              (constraints.maxWidth - 48 - 40 - AppSpacing.xs)
                                  .clamp(80.0, 220.0)
                                  .toDouble();
                          final titleWidth =
                              MediaQuery.textScalerOf(context).scale(1) >= 1.5
                              ? availableTitleWidth
                              : 110.0;
                          final singleRow =
                              constraints.maxWidth >= 280 &&
                              MediaQuery.textScalerOf(context).scale(14) <= 18;
                          final compactHeader =
                              singleRow && constraints.maxWidth < 340;
                          final titleLabel = tabIndex == 1
                              ? '${s.communityGroups} ${zh ? s.homeChinese : s.homeEnglish}'
                              : zh
                              ? s.communityChinese
                              : s.communityEnglish;
                          final headerItems = <Widget>[
                            SizedBox(
                              width: singleRow ? null : titleWidth,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (singleRow)
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        titleLabel,
                                        style: AppTypography.cardTitle,
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    )
                                  else
                                    Text(
                                      titleLabel,
                                      style: AppTypography.cardTitle,
                                    ),
                                  Text(
                                    s.homeEnvironment(
                                      zh ? s.homeChinese : s.homeEnglish,
                                    ),
                                    style: AppTypography.caption.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                                    maxLines: singleRow ? 1 : null,
                                    overflow: singleRow
                                        ? TextOverflow.ellipsis
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuButton<String>(
                              tooltip: s.communityLanguage,
                              onSelected: (value) =>
                                  setState(() => languageCode = value),
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'EN',
                                  child: Text('EN ${s.homeEnglish}'),
                                ),
                                PopupMenuItem(
                                  value: 'ZH',
                                  child: Text('ZH ${s.homeChinese}'),
                                ),
                              ],
                              child: SizedBox(
                                width: compactHeader ? 108 : null,
                                child: AppEnvironmentSwitchChip(
                                  label: zh
                                      ? 'ZH ${s.homeChinese}'
                                      : 'EN ${s.homeEnglish}',
                                  isChinese: zh,
                                  compact: compactHeader,
                                ),
                              ),
                            ),
                          ];
                          final bell = NotificationBell(
                            languageCode: languageCode,
                            onPressed: () =>
                                widget.onNotifications(languageCode),
                          );
                          if (singleRow) {
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(child: headerItems[0]),
                                const SizedBox(width: AppSpacing.xs),
                                headerItems[1],
                                bell,
                              ],
                            );
                          }
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Wrap(
                                  spacing: AppSpacing.xs,
                                  runSpacing: AppSpacing.xs,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: headerItems,
                                ),
                              ),
                              bell,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerLow,
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.xxs),
                          child: Row(
                            children: [
                              Expanded(
                                child: communityTab(
                                  s.communityPosts,
                                  tabIndex == 0,
                                  () => setState(() => tabIndex = 0),
                                ),
                              ),
                              Expanded(
                                child: communityTab(
                                  s.communityGroups,
                                  tabIndex == 1,
                                  () => setState(() => tabIndex = 1),
                                ),
                              ),
                              Expanded(
                                child: communityTab(
                                  s.communityLeagues,
                                  false,
                                  pending,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (tabIndex == 1)
                        StudyGroupsSection(
                          key: ValueKey('groups-$languageCode'),
                          languageCode: languageCode,
                          onCreateGroup: () =>
                              widget.onCreateStudyGroup(languageCode),
                          onJoinGroup: () =>
                              widget.onJoinStudyGroup(languageCode),
                          onMessageFriend: (friendId) =>
                              widget.onMessageFriend(languageCode, friendId),
                          onPending: pending,
                        ),
                      if (tabIndex == 0) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                final avatar = const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                );
                                final prompt = Text(
                                  s.communityCompose,
                                  style: AppTypography.caption.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                );
                                final action = TextButton(
                                  onPressed: () =>
                                      widget.onCreatePost(languageCode),
                                  style: TextButton.styleFrom(
                                    backgroundColor: AppColors.primarySoft,
                                    foregroundColor: AppColors.onPrimarySoft,
                                    textStyle: AppTypography.label,
                                    minimumSize: const Size(
                                      0,
                                      AppSpacing.controlMinHeight,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.control,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.post_add, size: 14),
                                      const SizedBox(width: 2),
                                      Text(s.communityCreate),
                                    ],
                                  ),
                                );
                                if (constraints.maxWidth < 260 ||
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        18) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(
                                        children: [
                                          avatar,
                                          const SizedBox(width: AppSpacing.xs),
                                          Expanded(child: prompt),
                                        ],
                                      ),
                                      const SizedBox(height: AppSpacing.xs),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: action,
                                      ),
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    avatar,
                                    const SizedBox(width: AppSpacing.xs),
                                    Expanded(child: prompt),
                                    const SizedBox(width: AppSpacing.xs),
                                    action,
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                        Wrap(
                          spacing: AppSpacing.xs,
                          children: [
                            for (final entry in [
                              s.communityNewest,
                              s.communityPopular,
                              s.communityImages,
                            ].indexed)
                              ChoiceChip(
                                selectedColor: AppColors.primary,
                                showCheckmark: false,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.pill,
                                  ),
                                ),
                                labelStyle: AppTypography.label.copyWith(
                                  color: filter == entry.$1
                                      ? AppColors.onPrimary
                                      : Theme.of(context).colorScheme.onSurface,
                                ),
                                label: Text(entry.$2),
                                selected: filter == entry.$1,
                                onSelected: (_) =>
                                    setState(() => filter = entry.$1),
                              ),
                          ],
                        ),
                        for (final post in posts)
                          Padding(
                            padding: const EdgeInsets.only(top: AppSpacing.sm),
                            child: Card(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  AppSpacing.cardCompact,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        CircleAvatar(
                                          child: Text(
                                            post.author.substring(0, 1),
                                          ),
                                        ),
                                        const SizedBox(width: AppSpacing.xs),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                post.author,
                                                style: AppTypography.bodyStrong,
                                              ),
                                              Text(
                                                '$languageCode · ${post.metadata}',
                                                style: AppTypography.caption,
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: pending,
                                          tooltip: s.communityMore,
                                          icon: const Icon(Icons.more_horiz),
                                        ),
                                      ],
                                    ),
                                    TextButton(
                                      style: TextButton.styleFrom(
                                        padding: EdgeInsets.zero,
                                        alignment: Alignment.centerLeft,
                                        foregroundColor: Theme.of(context)
                                            .colorScheme
                                            .onSurface,
                                      ),
                                      onPressed: () => widget.onPostDetail(
                                        languageCode,
                                        post.id,
                                      ),
                                      child: Text(
                                        post.title,
                                        style: AppTypography.bodyStrong,
                                      ),
                                    ),
                                    Text(
                                      post.body,
                                      style: AppTypography.caption.copyWith(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                    if (post.image != null)
                                      Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppSpacing.xs,
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            AppRadius.control,
                                          ),
                                          child: AspectRatio(
                                            aspectRatio: 16 / 9,
                                            child: Image.asset(
                                              post.image!,
                                              fit: BoxFit.cover,
                                              semanticLabel: s.communityImage,
                                            ),
                                          ),
                                        ),
                                      ),
                                    const Divider(),
                                    Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        TextButton.icon(
                                          style: TextButton.styleFrom(
                                            foregroundColor:
                                                reactions.liked(
                                                  languageCode,
                                                  post,
                                                )
                                                ? Theme.of(context)
                                                      .colorScheme
                                                      .error
                                                : Theme.of(context)
                                                      .colorScheme
                                                      .onSurfaceVariant,
                                          ),
                                          onPressed: () => reactions.toggleLike(
                                            languageCode,
                                            post,
                                          ),
                                          icon: Icon(
                                            reactions.liked(languageCode, post)
                                                ? Icons.favorite
                                                : Icons.favorite_border,
                                            semanticLabel: s.communityLike,
                                          ),
                                          label: Text(
                                            '${reactions.likeCount(languageCode, post)}',
                                          ),
                                        ),
                                        TextButton.icon(
                                          onPressed: () => widget.onPostDetail(
                                            languageCode,
                                            post.id,
                                          ),
                                          icon: const Icon(
                                            Icons.chat_bubble_outline,
                                          ),
                                          label: Text('${post.comments}'),
                                        ),
                                        IconButton(
                                          onPressed: () =>
                                              reactions.toggleBookmark(
                                                languageCode,
                                                post,
                                              ),
                                          isSelected: reactions.bookmarked(
                                            languageCode,
                                            post,
                                          ),
                                          tooltip: s.communityBookmark,
                                          selectedIcon: const Icon(
                                            Icons.bookmark,
                                          ),
                                          icon: const Icon(
                                            Icons.bookmark_border,
                                          ),
                                        ),
                                        IconButton(
                                          onPressed: pending,
                                          tooltip: s.communityShare,
                                          icon: const Icon(
                                            Icons.share_outlined,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            AppBottomNavigation(
              selectedTab: AppBottomTab.community,
              onHome: () => widget.onHome(languageCode),
              onCamera: () => widget.onCamera(languageCode),
              onLearning: () => widget.onLearning(languageCode),
              onProfile: () => widget.onProfile(languageCode),
              onCommunity: () {},
            ),
          ],
        ),
      ),
    );
  }
}
