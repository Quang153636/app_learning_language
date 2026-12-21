import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_library_preview_data.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_library_preview_fixtures.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/features/vocabulary/domain/pronunciation_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum LibraryWordStatus { review, learned, learning }

final class LibraryDisplayWord {
  const LibraryDisplayWord(
    this.id,
    this.word,
    this.meaningVi,
    this.pronunciation,
    this.partOfSpeech,
    this.status, {
    this.audioStatus,
  });
  final String id, word, meaningVi;
  final String? pronunciation, partOfSpeech;
  final LibraryWordStatus status;
  final AudioStatus? audioStatus;
}

final class LibraryDisplayCollection {
  const LibraryDisplayCollection(this.id, this.name, this.count);
  final String id, name;
  final int count;
}

/// Runtime values are supplied only by the scoped local API route.
final class LibraryRuntimeView {
  const LibraryRuntimeView({
    required this.total,
    required this.review,
    required this.learned,
    required this.collections,
    required this.words,
    required this.onSearch,
    required this.onFilter,
    required this.onSort,
    required this.onWord,
    required this.onCollection,
    required this.onCreateCollection,
    required this.onRetry,
    required this.onNextPage,
    this.onRenameCollection,
    this.onDeleteCollection,
    this.onAudio,
    this.loading = false,
    this.error = false,
    this.hasMore = false,
    this.selectedCollectionId,
    this.sortOldest = false,
    this.errorMessage,
  });
  final int total, review, learned;
  final List<LibraryDisplayCollection> collections;
  final List<LibraryDisplayWord> words;
  final ValueChanged<String> onSearch;
  final ValueChanged<int> onFilter;
  final ValueChanged<bool> onSort;
  final ValueChanged<String> onWord, onCollection;
  final ValueChanged<String>? onRenameCollection;
  final ValueChanged<String>? onDeleteCollection;
  final ValueChanged<String>? onAudio;
  final VoidCallback onCreateCollection, onRetry, onNextPage;
  final bool loading, error, hasMore, sortOldest;
  final String? selectedCollectionId;
  final String? errorMessage;
}

class VocabularyLibraryPage extends StatefulWidget {
  const VocabularyLibraryPage({
    super.key,
    required this.languageCode,
    required this.onFlashcard,
    this.onQuiz,
    required this.onHome,
    required this.onCommunity,
    required this.onCamera,
    required this.onLanguageSelect,
    required this.onProfile,
    required this.onNotifications,
    this.runtime,
  });
  final String languageCode;
  final VoidCallback onFlashcard, onHome, onCommunity, onCamera;
  final VoidCallback? onQuiz;
  final ValueChanged<String> onLanguageSelect;
  final VoidCallback onProfile;
  final VoidCallback onNotifications;
  final LibraryRuntimeView? runtime;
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
    final languageName = switch (widget.languageCode) {
      'ZH' => s.homeChinese,
      'JA' => s.chooseLanguageJapanese,
      'KO' => s.chooseLanguageKorean,
      _ => s.homeEnglish,
    };
    final data = zh
        ? LibraryPreviewFixtures.chinese
        : LibraryPreviewFixtures.english;
    final previewWords =
        VocabularyPreviewFixtures.forLanguage(widget.languageCode)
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
    final runtime = widget.runtime;
    final words =
        runtime?.words ??
        previewWords
            .map(
              (word) => LibraryDisplayWord(
                word.objectId,
                word.word,
                word.meaningVi,
                word.pronunciation,
                word.partOfSpeech,
                switch (VocabularyLibraryPreviewFixtures.statusFor(
                  word.objectId,
                )) {
                  LibraryPreviewStatus.review => LibraryWordStatus.review,
                  LibraryPreviewStatus.learned => LibraryWordStatus.learned,
                  LibraryPreviewStatus.learning => LibraryWordStatus.learning,
                },
              ),
            )
            .toList();
    final collections =
        runtime?.collections ??
        data.collections.indexed
            .map(
              (entry) => LibraryDisplayCollection(
                '${entry.$1}',
                entry.$2.name,
                entry.$2.count,
              ),
            )
            .toList();
    final totals = runtime == null
        ? [data.total, data.review, data.learned]
        : [runtime.total, runtime.review, runtime.learned];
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
                                  s.homeEnvironment(languageName),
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
                              if (runtime != null)
                                PopupMenuItem(
                                  value: 'JA',
                                  child: Text('JA ${s.chooseLanguageJapanese}'),
                                ),
                              if (runtime != null)
                                PopupMenuItem(
                                  value: 'KO',
                                  child: Text('KO ${s.chooseLanguageKorean}'),
                                ),
                            ],
                            child: SizedBox(
                              width: compactHeader ? 108 : null,
                              child: AppEnvironmentSwitchChip(
                                label: '${widget.languageCode} $languageName',
                                isChinese: zh,
                                compact: compactHeader,
                              ),
                            ),
                          ),
                          runtime == null
                              ? NotificationBell(
                                  languageCode: widget.languageCode,
                                  onPressed: widget.onNotifications,
                                )
                              : SizedBox(
                                  width: 48,
                                  height: 48,
                                  child: IconButton(
                                    onPressed: widget.onNotifications,
                                    tooltip: s.homeNotifications,
                                    icon: const Icon(
                                      Icons.notifications_none_rounded,
                                      size: 23,
                                    ),
                                  ),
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
                            badge:
                                '${runtime?.review ?? data.review} ${s.libraryWords}',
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
                            badge: runtime == null
                                ? '10 ${s.libraryQuestions}'
                                : widget.onQuiz == null
                                ? s.localHomeUnavailableAction
                                : s.localQuizReady,
                            color: AppColors.progressFill,
                            icon: Icons.quiz_outlined,
                            onTap: runtime == null
                                ? pending
                                : widget.onQuiz ??
                                      () => ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                s.localHomeFeaturePending,
                                              ),
                                            ),
                                          ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextField(
                      key: const ValueKey('library-search'),
                      onChanged: (value) {
                        setState(() => query = value.trim());
                        runtime?.onSearch(query);
                      },
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: s.librarySearch(languageName),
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
                                label: Text('$label (${totals[index]})'),
                                selected: filter == index,
                                onSelected: (_) {
                                  setState(() => filter = index);
                                  runtime?.onFilter(index);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (runtime != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: PopupMenuButton<bool>(
                          tooltip: s.localLibrarySort,
                          onSelected: runtime.onSort,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: false,
                              child: Text(s.localLibraryNewest),
                            ),
                            PopupMenuItem(
                              value: true,
                              child: Text(s.localLibraryOldest),
                            ),
                          ],
                          child: Text(
                            '${runtime.sortOldest ? s.localLibraryOldest : s.localLibraryNewest} ▾',
                            style: AppTypography.caption,
                          ),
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
                          s.librarySetCount(
                            runtime?.collections.length ?? data.collectionCount,
                          ),
                          style: AppTypography.caption.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    if (runtime != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: runtime.onCreateCollection,
                          icon: const Icon(Icons.add),
                          label: Text(s.localLibraryCreateCollection),
                        ),
                      ),
                    Row(
                      children: [
                        for (final collection in collections.take(2))
                          Expanded(
                            child: Card(
                              child: InkWell(
                                onTap: runtime == null
                                    ? pending
                                    : () => runtime.onCollection(collection.id),
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.sm),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        runtime == null
                                            ? data
                                                  .collections[int.parse(
                                                    collection.id,
                                                  )]
                                                  .icon
                                            : Icons.folder_outlined,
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
                                      if (runtime != null)
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            if (runtime.onRenameCollection !=
                                                null)
                                              IconButton(
                                                onPressed: () =>
                                                    runtime.onRenameCollection!(
                                                      collection.id,
                                                    ),
                                                tooltip:
                                                    '${s.localLibraryRenameCollection}: ${collection.name}',
                                                icon: const Icon(
                                                  Icons.edit_outlined,
                                                  size: 18,
                                                ),
                                              ),
                                            if (runtime.onDeleteCollection !=
                                                null)
                                              IconButton(
                                                onPressed: () =>
                                                    runtime.onDeleteCollection!(
                                                      collection.id,
                                                    ),
                                                tooltip:
                                                    '${s.localDeleteCollection}: ${collection.name}',
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  size: 18,
                                                ),
                                              ),
                                          ],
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
                    if (runtime != null && collections.length > 2)
                      for (final collection in collections.skip(2))
                        ListTile(
                          title: Text(collection.name),
                          subtitle: Text(
                            '${collection.count} ${s.libraryWords}',
                          ),
                          onTap: () => runtime.onCollection(collection.id),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => runtime.onRenameCollection
                                    ?.call(collection.id),
                                icon: const Icon(Icons.edit_outlined),
                              ),
                              if (runtime.onDeleteCollection != null)
                                IconButton(
                                  onPressed: () => runtime.onDeleteCollection!(
                                    collection.id,
                                  ),
                                  tooltip:
                                      '${s.localDeleteCollection}: ${collection.name}',
                                  icon: const Icon(Icons.delete_outline),
                                ),
                            ],
                          ),
                        ),
                    if (runtime?.selectedCollectionId != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: InputChip(
                          label: Text(
                            collections
                                    .where(
                                      (group) =>
                                          group.id ==
                                          runtime!.selectedCollectionId,
                                    )
                                    .firstOrNull
                                    ?.name ??
                                s.libraryCollections,
                          ),
                          onDeleted: () => runtime!.onCollection(
                            runtime.selectedCollectionId!,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(s.libraryRecent, style: AppTypography.cardTitle),
                    if (runtime?.loading == true)
                      const Center(child: CircularProgressIndicator()),
                    if (runtime?.error == true)
                      Card(
                        child: ListTile(
                          title: Text(
                            runtime?.errorMessage ?? s.localLibraryLoadError,
                          ),
                          trailing: TextButton(
                            onPressed: runtime!.onRetry,
                            child: Text(s.localLearningRetry),
                          ),
                        ),
                      ),
                    if (words.isEmpty &&
                        runtime?.loading != true &&
                        runtime?.error != true)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Text(s.libraryEmpty),
                        ),
                      ),
                    if (runtime?.loading != true && runtime?.error != true)
                      for (final word in words)
                        Card(
                          child: InkWell(
                            onTap: runtime == null
                                ? null
                                : () => runtime.onWord(word.id),
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.small,
                                    ),
                                    child: runtime == null
                                        ? Image.asset(
                                            VocabularyPreviewFixtures
                                                .imageAsset,
                                            width: 48,
                                            height: 48,
                                            fit: BoxFit.cover,
                                            alignment: previewWords
                                                .firstWhere(
                                                  (item) =>
                                                      item.objectId == word.id,
                                                )
                                                .imageAlignment,
                                          )
                                        : Container(
                                            width: 48,
                                            height: 48,
                                            color: Theme.of(context)
                                                .colorScheme
                                                .surfaceContainerHigh,
                                            child: const Icon(
                                              Icons.image_outlined,
                                            ),
                                          ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                              switch (word.status) {
                                                LibraryWordStatus.review =>
                                                  s.libraryReview,
                                                LibraryWordStatus.learned =>
                                                  s.libraryLearned,
                                                LibraryWordStatus.learning =>
                                                  s.libraryLearning,
                                              },
                                              style: AppTypography.caption.copyWith(
                                                color: switch (word.status) {
                                                  LibraryWordStatus.review =>
                                                    Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Theme.of(context)
                                                              .colorScheme
                                                              .tertiary
                                                        : AppColors
                                                              .warningForeground,
                                                  LibraryWordStatus.learned =>
                                                    Theme.of(context)
                                                                .brightness ==
                                                            Brightness.dark
                                                        ? Theme.of(context)
                                                              .colorScheme
                                                              .secondary
                                                        : AppColors
                                                              .successForeground,
                                                  LibraryWordStatus.learning =>
                                                    Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          [
                                                word.pronunciation,
                                                word.partOfSpeech,
                                              ]
                                              .whereType<String>()
                                              .where((part) => part.isNotEmpty)
                                              .join(' · '),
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
                                    onPressed: runtime == null
                                        ? pending
                                        : runtime.onAudio != null &&
                                              const {
                                                AudioStatus.unavailable,
                                                AudioStatus.available,
                                              }.contains(word.audioStatus)
                                        ? () => runtime.onAudio!(word.id)
                                        : null,
                                    tooltip: s.libraryPronunciation,
                                    icon: const Icon(Icons.volume_up_outlined),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    if (runtime?.hasMore == true)
                      TextButton(
                        onPressed: runtime!.onNextPage,
                        child: Text(s.localLibraryLoadMore),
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
