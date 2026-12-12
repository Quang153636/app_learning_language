import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class FlashcardPage extends StatefulWidget {
  const FlashcardPage({
    super.key,
    required this.languageCode,
    required this.cards,
    required this.initialObjectId,
    required this.onClose,
  });

  final String? languageCode;
  final List<VocabularyPreviewData> cards;
  final String initialObjectId;
  final VoidCallback onClose;

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage> {
  late int _currentIndex;
  bool _showBack = false;
  final Map<String, bool> _ratings = {};

  @override
  void initState() {
    super.initState();
    final selectedIndex = widget.cards.indexWhere(
      (card) => card.objectId == widget.initialObjectId,
    );
    _currentIndex = selectedIndex < 0 ? 0 : selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final cards = widget.cards;
    final hasCards =
        cards.isNotEmpty &&
        cards.any((card) => card.objectId == widget.initialObjectId);
    final card = hasCards ? cards[_currentIndex] : null;
    final isChinese = widget.languageCode == 'ZH';
    final language = widget.languageCode == null
        ? strings.vocabularyInvalidPreview
        : isChinese
        ? strings.homeChinese
        : strings.homeEnglish;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Semantics(
        container: true,
        namesRoute: true,
        label: strings.flashcardRouteSemantics(language),
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(context).scale(14);
              final stackControls =
                  constraints.maxWidth < 360 || textScale >= 24;

              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                child: Column(
                  children: [
                    _FlashcardHeader(
                      strings: strings,
                      languageCode: widget.languageCode,
                      current: hasCards ? _currentIndex + 1 : 0,
                      total: cards.length,
                      stack: stackControls,
                      onClose: widget.onClose,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (hasCards)
                      Semantics(
                        label: strings.flashcardProgress,
                        value: '${_currentIndex + 1} / ${cards.length}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: LinearProgressIndicator(
                            value: (_currentIndex + 1) / cards.length,
                            minHeight: 6,
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHigh,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      flex: stackControls ? 1 : 3,
                      child: Column(
                        children: [
                          Expanded(
                            child: card == null
                                ? Center(
                                    child: Text(
                                      strings.vocabularyInvalidPreview,
                                    ),
                                  )
                                : LayoutBuilder(
                                    builder: (context, cardConstraints) {
                                      final minHeight =
                                          cardConstraints.maxHeight < 320
                                          ? cardConstraints.maxHeight
                                          : 320.0;
                                      return Center(
                                        child: ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: 560,
                                            maxHeight:
                                                cardConstraints.maxHeight,
                                            minHeight: minHeight,
                                          ),
                                          child: _FlashcardSurface(
                                            key: ValueKey(card.objectId),
                                            data: card,
                                            strings: strings,
                                            showBack: _showBack,
                                            rating: _ratings[card.objectId],
                                            onFlip: () => setState(() {
                                              _showBack = !_showBack;
                                            }),
                                            onRate: (remembered) =>
                                                setState(() {
                                                  _ratings[card.objectId] =
                                                      remembered;
                                                }),
                                            onAudio: () =>
                                                _showAudioPending(strings),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                          ),
                          if (hasCards) ...[
                            const SizedBox(height: AppSpacing.sm),
                            _FlashcardNavigation(
                              strings: strings,
                              stack: stackControls,
                              canGoPrevious: _currentIndex > 0,
                              canGoNext: _currentIndex < cards.length - 1,
                              onPrevious: () => _move(-1),
                              onNext: () => _move(1),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (hasCards && !stackControls) const Spacer(flex: 1),
                    if (hasCards) ...[
                      const SizedBox(height: AppSpacing.sm),
                      _FlashcardRatingActions(
                        strings: strings,
                        stack: stackControls,
                        rating: card == null ? null : _ratings[card.objectId],
                        onRate: (remembered) => setState(() {
                          _ratings[card!.objectId] = remembered;
                        }),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  void _move(int offset) {
    final nextIndex = _currentIndex + offset;
    if (nextIndex < 0 || nextIndex >= widget.cards.length) return;
    setState(() {
      _currentIndex = nextIndex;
      _showBack = false;
    });
  }

  void _showAudioPending(AppLocalizations strings) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.flashcardAudioPending)));
  }
}

class _FlashcardHeader extends StatelessWidget {
  const _FlashcardHeader({
    required this.strings,
    required this.languageCode,
    required this.current,
    required this.total,
    required this.stack,
    required this.onClose,
  });

  final AppLocalizations strings;
  final String? languageCode;
  final int current;
  final int total;
  final bool stack;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final code = languageCode;
    final isChinese = code == 'ZH';
    final close = IconButton(
      tooltip: strings.flashcardClose,
      onPressed: onClose,
      icon: const Icon(Icons.close_rounded),
      style: IconButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        side: const BorderSide(color: AppColors.border),
        shape: const CircleBorder(),
      ),
    );
    final badge = code == null
        ? const SizedBox.shrink()
        : Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: isChinese
                  ? AppColors.infoBackground
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              strings.vocabularyLanguageTag(
                isChinese ? strings.homeChinese : strings.homeEnglish,
                code,
              ),
              style: AppTypography.label.copyWith(
                color: isChinese
                    ? AppColors.infoForeground
                    : AppColors.onPrimarySoft,
              ),
              textAlign: TextAlign.center,
            ),
          );
    final counter = SizedBox(
      width: stack ? 88 : 64,
      child: Text(
        '$current / $total',
        textAlign: TextAlign.end,
        style: AppTypography.bodyStrong,
      ),
    );

    if (stack) {
      return Column(
        children: [
          Row(children: [close, const Spacer(), counter]),
          Center(child: badge),
        ],
      );
    }
    return Row(
      children: [
        close,
        Expanded(child: Center(child: badge)),
        counter,
      ],
    );
  }
}

class _FlashcardSurface extends StatelessWidget {
  const _FlashcardSurface({
    super.key,
    required this.data,
    required this.strings,
    required this.showBack,
    required this.rating,
    required this.onFlip,
    required this.onRate,
    required this.onAudio,
  });

  final VocabularyPreviewData data;
  final AppLocalizations strings;
  final bool showBack;
  final bool? rating;
  final VoidCallback onFlip;
  final ValueChanged<bool> onRate;
  final VoidCallback onAudio;

  @override
  Widget build(BuildContext context) {
    final label = showBack ? strings.flashcardBack : strings.flashcardFront;
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.card),
          onTap: onFlip,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final minHeight = constraints.maxHeight < 320
                  ? constraints.maxHeight
                  : 320.0;
              return ConstrainedBox(
                constraints: BoxConstraints(minHeight: minHeight),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: minHeight),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _FlashcardCardHeader(
                            label: label,
                            strings: strings,
                            onAudio: onAudio,
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xl,
                            ),
                            child: showBack
                                ? _FlashcardBack(data: data, strings: strings)
                                : _FlashcardFront(data: data),
                          ),
                          Semantics(
                            button: true,
                            label: strings.flashcardFlip,
                            hint: strings.flashcardFlipHint,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.touch_app_outlined,
                                  size: 16,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                                const SizedBox(width: AppSpacing.xxs),
                                Flexible(
                                  child: Text(
                                    strings.flashcardFlipHint,
                                    style: AppTypography.caption.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _FlashcardCardHeader extends StatelessWidget {
  const _FlashcardCardHeader({
    required this.label,
    required this.strings,
    required this.onAudio,
  });

  final String label;
  final AppLocalizations strings;
  final VoidCallback onAudio;

  @override
  Widget build(BuildContext context) {
    final faceLabel = Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(label, style: AppTypography.caption),
    );
    final audio = IconButton.filledTonal(
      tooltip: strings.vocabularyPronunciation,
      onPressed: onAudio,
      icon: const Icon(Icons.volume_up_outlined),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.primarySoft,
        foregroundColor: AppColors.onPrimarySoft,
        shape: const CircleBorder(),
      ),
    );
    if (MediaQuery.textScalerOf(context).scale(14) >= 24) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(alignment: Alignment.centerLeft, child: faceLabel),
          Align(alignment: Alignment.centerRight, child: audio),
        ],
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [faceLabel, audio],
    );
  }
}

class _FlashcardFront extends StatelessWidget {
  const _FlashcardFront({required this.data});

  final VocabularyPreviewData data;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        data.word,
        textAlign: TextAlign.center,
        style: AppTypography.display.copyWith(
          color: Theme.of(context).colorScheme.onSurface,
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Wrap(
        alignment: WrapAlignment.center,
        spacing: AppSpacing.xs,
        children: [
          Text(
            data.pronunciation,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            '·',
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          Text(
            data.partOfSpeech,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
        ],
      ),
    ],
  );
}

class _FlashcardBack extends StatelessWidget {
  const _FlashcardBack({required this.data, required this.strings});

  final VocabularyPreviewData data;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        data.meaningVi,
        textAlign: TextAlign.center,
        style: AppTypography.display.copyWith(
          color: data.languageCode == 'ZH'
              ? Theme.of(context).brightness == Brightness.dark
                    ? Theme.of(context).colorScheme.secondary
                    : AppColors.infoForeground
              : Theme.of(context).colorScheme.onSurface,
        ),
      ),
      const SizedBox(height: AppSpacing.md),
      Text(
        strings.vocabularyExampleHeading,
        textAlign: TextAlign.center,
        style: AppTypography.label.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        data.languageCode == 'ZH' ? '“${data.example}”' : '"${data.example}"',
        textAlign: TextAlign.center,
        style: AppTypography.bodyStrong,
      ),
      const SizedBox(height: AppSpacing.xs),
      Text(
        data.exampleTranslation,
        textAlign: TextAlign.center,
        style: AppTypography.body.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    ],
  );
}

class _FlashcardNavigation extends StatelessWidget {
  const _FlashcardNavigation({
    required this.strings,
    required this.stack,
    required this.canGoPrevious,
    required this.canGoNext,
    required this.onPrevious,
    required this.onNext,
  });

  final AppLocalizations strings;
  final bool stack;
  final bool canGoPrevious;
  final bool canGoNext;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final previous = OutlinedButton.icon(
      onPressed: canGoPrevious ? onPrevious : null,
      icon: const Icon(Icons.chevron_left_rounded),
      label: Text(strings.flashcardPrevious, textAlign: TextAlign.center),
    );
    final next = OutlinedButton.icon(
      onPressed: canGoNext ? onNext : null,
      icon: const Icon(Icons.chevron_right_rounded),
      label: Text(strings.flashcardNext, textAlign: TextAlign.center),
      iconAlignment: IconAlignment.end,
    );

    if (stack) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          previous,
          const SizedBox(height: AppSpacing.xs),
          next,
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Align(alignment: Alignment.centerLeft, child: previous),
        ),
        Expanded(
          child: Align(alignment: Alignment.centerRight, child: next),
        ),
      ],
    );
  }
}

class _FlashcardRatingActions extends StatelessWidget {
  const _FlashcardRatingActions({
    required this.strings,
    required this.stack,
    required this.rating,
    required this.onRate,
  });

  final AppLocalizations strings;
  final bool stack;
  final bool? rating;
  final ValueChanged<bool> onRate;

  @override
  Widget build(BuildContext context) {
    final forgot = _RatingButton(
      key: const ValueKey('flashcard-rating-forgot'),
      label: strings.flashcardForgot,
      icon: Icons.replay_rounded,
      background: AppColors.errorBackground,
      foreground: AppColors.errorForeground,
      selected: rating == false,
      onPressed: () => onRate(false),
    );
    final remembered = _RatingButton(
      key: const ValueKey('flashcard-rating-remembered'),
      label: strings.flashcardRemembered,
      icon: Icons.check_circle_outline_rounded,
      background: AppColors.successBackground,
      foreground: AppColors.successForeground,
      selected: rating == true,
      onPressed: () => onRate(true),
    );

    if (stack) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          forgot,
          const SizedBox(height: AppSpacing.xs),
          remembered,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: forgot),
        const SizedBox(width: AppSpacing.xs),
        Expanded(child: remembered),
      ],
    );
  }
}

class _RatingButton extends StatelessWidget {
  const _RatingButton({
    super.key,
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.selected,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label, textAlign: TextAlign.center),
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          minimumSize: const Size.fromHeight(AppSpacing.controlMinHeight),
          side: selected
              ? BorderSide(color: foreground, width: 2)
              : BorderSide.none,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
        ),
      ),
    ),
  );
}
