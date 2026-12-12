import 'package:material_ui/material_ui.dart';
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
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const CircleAvatar(child: Icon(Icons.person_outline)),
                          SizedBox(
                            width: 110,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  tabIndex == 1
                                      ? '${s.communityGroups} ${zh ? s.homeChinese : s.homeEnglish}'
                                      : zh
                                      ? s.communityChinese
                                      : s.communityEnglish,
                                  style: AppTypography.cardTitle,
                                ),
                                Text(
                                  tabIndex == 1
                                      ? s.studyGroupsHeaderSubtitle
                                      : zh
                                      ? s.communityChineseOnly
                                      : s.communityEnglishOnly,
                                  style: AppTypography.caption.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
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
                            child: Chip(
                              backgroundColor: zh
                                  ? AppColors.infoBackground
                                  : Theme.of(context)
                                        .colorScheme
                                        .primaryContainer,
                              label: Text(
                                zh
                                    ? 'ZH ${s.homeChinese}'
                                    : 'EN ${s.homeEnglish}',
                                style: AppTypography.caption.copyWith(
                                  color: zh
                                      ? AppColors.infoForeground
                                      : Theme.of(context)
                                            .colorScheme
                                            .onPrimaryContainer,
                                ),
                              ),
                            ),
                          ),
                          NotificationBell(
                            languageCode: languageCode,
                            onPressed: () =>
                                widget.onNotifications(languageCode),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Card(
                        child: Wrap(
                          alignment: WrapAlignment.spaceAround,
                          children: [
                            Semantics(
                              selected: tabIndex == 0,
                              child: TextButton(
                                onPressed: () => setState(() => tabIndex = 0),
                                style: TextButton.styleFrom(
                                  foregroundColor: tabIndex == 0
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                ),
                                child: Text(s.communityPosts),
                              ),
                            ),
                            Semantics(
                              selected: tabIndex == 1,
                              child: TextButton(
                                onPressed: () => setState(() => tabIndex = 1),
                                style: TextButton.styleFrom(
                                  foregroundColor: tabIndex == 1
                                      ? Theme.of(context).colorScheme.primary
                                      : Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant,
                                ),
                                child: Text(s.communityGroups),
                              ),
                            ),
                            TextButton(
                              onPressed: pending,
                              style: TextButton.styleFrom(
                                foregroundColor: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                              child: Text(s.communityLeagues),
                            ),
                          ],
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
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Wrap(
                              spacing: AppSpacing.xs,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                const CircleAvatar(
                                  child: Icon(Icons.person_outline),
                                ),
                                Text(
                                  s.communityCompose,
                                  style: AppTypography.caption,
                                ),
                                TextButton.icon(
                                  onPressed: () =>
                                      widget.onCreatePost(languageCode),
                                  icon: const Icon(Icons.post_add),
                                  label: Text(s.communityCreate),
                                ),
                              ],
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
            _CommunityNavigation(
              strings: s,
              onHome: () => widget.onHome(languageCode),
              onCamera: () => widget.onCamera(languageCode),
              onLearning: () => widget.onLearning(languageCode),
              onProfile: () => widget.onProfile(languageCode),
              onPending: pending,
            ),
          ],
        ),
      ),
    );
  }
}

class _CommunityNavigation extends StatelessWidget {
  const _CommunityNavigation({
    required this.strings,
    required this.onHome,
    required this.onCamera,
    required this.onLearning,
    required this.onProfile,
    required this.onPending,
  });
  final AppLocalizations strings;
  final VoidCallback onHome, onCamera, onLearning, onProfile, onPending;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final large = MediaQuery.textScalerOf(context).scale(12) >= 18;
      final labels = [
        strings.homeTabHome,
        strings.homeTabLearning,
        strings.homeCameraAction,
        strings.homeTabCommunity,
        strings.homeTabProfile,
      ];
      const icons = [
        Icons.home_outlined,
        Icons.menu_book_outlined,
        Icons.camera_alt_outlined,
        Icons.forum,
        Icons.person_outline,
      ];
      return ColoredBox(
        color: Theme.of(context).colorScheme.surface,
        child: Wrap(
          alignment: WrapAlignment.center,
          children: [
            for (var i = 0; i < labels.length; i++)
              SizedBox(
                width: constraints.maxWidth / (large ? 3 : 5),
                child: Semantics(
                  selected: i == 3,
                  child: InkWell(
                    onTap: i == 0
                        ? onHome
                        : i == 2
                        ? onCamera
                        : i == 1
                        ? onLearning
                        : i == 3
                        ? null
                        : i == 4
                        ? onProfile
                        : onPending,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.sm,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (i == 2)
                            Container(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                icons[i],
                                color: AppColors.onPrimary,
                                semanticLabel: labels[i],
                              ),
                            )
                          else
                            Icon(
                              icons[i],
                              color: i == 3
                                  ? Theme.of(context).colorScheme.primary
                                  : Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                            ),
                          if (i != 2)
                            Text(
                              labels[i],
                              style: AppTypography.caption.copyWith(
                                color: i == 3
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}
