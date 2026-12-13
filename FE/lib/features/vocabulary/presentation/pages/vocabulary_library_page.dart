import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_library_preview_data.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_library_preview_fixtures.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class VocabularyLibraryPage extends StatefulWidget {
  const VocabularyLibraryPage({
    super.key,
    required this.languageCode,
    required this.onFlashcard,
    required this.onHome,
    required this.onCommunity,
    required this.onCamera,
    required this.onLanguageSelect,
    required this.onProfile,
    required this.onNotifications,
  });
  final String languageCode;
  final VoidCallback onFlashcard, onHome, onCommunity, onCamera;
  final ValueChanged<String> onLanguageSelect;
  final VoidCallback onProfile;
  final VoidCallback onNotifications;
  @override
  State<VocabularyLibraryPage> createState() => _VocabularyLibraryPageState();
}

class _VocabularyLibraryPageState extends State<VocabularyLibraryPage> {
  String query = '';
  int filter = 0;
  void pending() => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
    );

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final zh = widget.languageCode == 'ZH';
    final data = zh
        ? LibraryPreviewFixtures.chinese
        : LibraryPreviewFixtures.english;
    final words = VocabularyPreviewFixtures.forLanguage(widget.languageCode)
        .where((word) {
          final matches =
              word.word.toLowerCase().contains(query.toLowerCase()) ||
              word.meaningVi.toLowerCase().contains(query.toLowerCase());
          final status = VocabularyLibraryPreviewFixtures.statusFor(
            word.objectId,
          );
          return matches &&
              (filter == 0 ||
                  filter == 1 && status == LibraryPreviewStatus.review ||
                  filter == 2 && status == LibraryPreviewStatus.learned);
        })
        .toList();
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final availableTitleWidth =
                            (constraints.maxWidth - 28 - AppSpacing.xxs * 2)
                                .clamp(96.0, 220.0)
                                .toDouble();
                        final titleWidth =
                            MediaQuery.textScalerOf(context).scale(1) >= 1.5
                            ? availableTitleWidth
                            : 96.0;
                        final singleRow =
                            constraints.maxWidth >= 280 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 18;
                        final compactHeader =
                            singleRow && constraints.maxWidth < 340;
                        final headerGap = compactHeader
                            ? AppSpacing.xxs
                            : AppSpacing.xs;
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
                                      s.libraryTitle,
                                      style: AppTypography.cardTitle,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  )
                                else
                                  Text(
                                    s.libraryTitle,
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
                            tooltip: s.librarySelectLanguage,
                            onSelected: widget.onLanguageSelect,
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
                                label:
                                    '${widget.languageCode} ${zh ? s.homeChinese : s.homeEnglish}',
                                isChinese: zh,
                                compact: compactHeader,
                              ),
                            ),
                          ),
                          NotificationBell(
                            languageCode: widget.languageCode,
                            onPressed: widget.onNotifications,
                          ),
                        ];
                        if (singleRow) {
                          return Row(
                            children: [
                              Expanded(child: headerItems[0]),
                              SizedBox(width: headerGap),
                              headerItems[1],
                              headerItems[2],
                            ],
                          );
                        }
                        return Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: AppSpacing.xxs,
                          runSpacing: AppSpacing.xxs,
                          children: headerItems,
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: _Shortcut(
                            title: 'Flashcard',
                            detail: s.libraryFlashcardDetail,
                            badge: '${data.review} ${s.libraryWords}',
                            color: AppColors.primary,
                            icon: Icons.style_outlined,
                            onTap: widget.onFlashcard,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Expanded(
                          child: _Shortcut(
                            title: s.libraryQuiz,
                            detail: s.libraryQuizDetail,
                            badge: '10 ${s.libraryQuestions}',
                            color: AppColors.progressFill,
                            icon: Icons.quiz_outlined,
                            onTap: pending,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      key: const ValueKey('library-search'),
                      onChanged: (value) =>
                          setState(() => query = value.trim()),
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: s.librarySearch(
                          zh ? s.homeChinese : s.homeEnglish,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (index, label) in [
                            s.libraryAll,
                            s.libraryReview,
                            s.libraryLearned,
                          ].indexed)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: AppSpacing.xs,
                              ),
                              child: ChoiceChip(
                                label: Text(
                                  '$label (${[data.total, data.review, data.learned][index]})',
                                ),
                                selected: filter == index,
                                onSelected: (_) =>
                                    setState(() => filter = index),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xxs,
                      children: [
                        Text(
                          s.libraryCollections,
                          style: AppTypography.cardTitle,
                        ),
                        Text(
                          s.librarySetCount(data.collectionCount),
                          style: AppTypography.caption.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        for (final collection in data.collections)
                          Expanded(
                            child: Card(
                              child: InkWell(
                                onTap: pending,
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        collection.icon,
                                        color: zh
                                            ? (Theme.of(context).brightness ==
                                                      Brightness.dark
                                                  ? Theme.of(context)
                                                        .colorScheme
                                                        .secondary
                                                  : AppColors.progressFill)
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .primary,
                                      ),
                                      Text(
                                        collection.name,
                                        style: AppTypography.label,
                                      ),
                                      Text(
                                        '${collection.count} ${s.libraryWords} · ${widget.languageCode}',
                                        style: AppTypography.caption,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(s.libraryRecent, style: AppTypography.cardTitle),
                    if (words.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Text(s.libraryEmpty),
                        ),
                      ),
                    for (final word in words)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.sm),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.small,
                                ),
                                child: Image.asset(
                                  VocabularyPreviewFixtures.imageAsset,
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  alignment: word.imageAlignment,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: AppSpacing.xs,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        Text(
                                          word.word,
                                          style: AppTypography.bodyStrong,
                                        ),
                                        Text(
                                          switch (VocabularyLibraryPreviewFixtures.statusFor(
                                            word.objectId,
                                          )) {
                                            LibraryPreviewStatus.review =>
                                              s.libraryReview,
                                            LibraryPreviewStatus.learned =>
                                              s.libraryLearned,
                                            LibraryPreviewStatus.learning =>
                                              s.libraryLearning,
                                          },
                                          style: AppTypography.caption.copyWith(
                                            color:
                                                switch (VocabularyLibraryPreviewFixtures.statusFor(
                                                  word.objectId,
                                                )) {
                                                  LibraryPreviewStatus.review =>
                                                    Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Theme.of(context)
                                                              .colorScheme
                                                              .tertiary
                                                        : AppColors
                                                              .warningForeground,
                                                  LibraryPreviewStatus
                                                      .learned =>
                                                    Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Theme.of(context)
                                                              .colorScheme
                                                              .secondary
                                                        : AppColors
                                                              .successForeground,
                                                  LibraryPreviewStatus
                                                      .learning =>
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                                },
                                          ),
                                        ),
                                      ],
                                    ),
                                    Text(
                                      '${word.pronunciation} · ${word.partOfSpeech}',
                                      style: AppTypography.caption,
                                    ),
                                    Text(
                                      word.meaningVi,
                                      style: AppTypography.caption.copyWith(
                                        color:
                                            Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? Theme.of(context)
                                                  .colorScheme
                                                  .secondary
                                            : AppColors.progressFill,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: pending,
                                tooltip: s.libraryPronunciation,
                                icon: const Icon(Icons.volume_up_outlined),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            AppBottomNavigation(
              selectedTab: AppBottomTab.learning,
              onHome: widget.onHome,
              onLearning: () {},
              onCamera: widget.onCamera,
              onCommunity: widget.onCommunity,
              onProfile: widget.onProfile,
            ),
          ],
        ),
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.title,
    required this.detail,
    required this.badge,
    required this.color,
    required this.icon,
    required this.onTap,
  });
  final String title, detail, badge;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    borderRadius: BorderRadius.circular(AppRadius.card),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                Icon(icon, color: AppColors.onPrimary),
                Text(
                  badge,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.onPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              title,
              style: AppTypography.bodyStrong.copyWith(
                color: AppColors.onPrimary,
              ),
            ),
            Text(
              detail,
              style: AppTypography.caption.copyWith(color: AppColors.onPrimary),
            ),
          ],
        ),
      ),
    ),
  );
}
