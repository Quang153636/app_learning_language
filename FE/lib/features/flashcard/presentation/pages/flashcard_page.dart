import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Display-only data. The local lane builds it exclusively from Study responses.
final class FlashcardDisplayData {
  const FlashcardDisplayData({
    required this.objectId,
    required this.languageCode,
    required this.word,
    required this.meaningVi,
    this.pronunciation,
    this.partOfSpeech,
    this.example,
    this.exampleTranslation,
  });
  factory FlashcardDisplayData.fromPreview(VocabularyPreviewData data) =>
      FlashcardDisplayData(
        objectId: data.objectId,
        languageCode: data.languageCode,
        word: data.word,
        meaningVi: data.meaningVi,
        pronunciation: data.pronunciation,
        partOfSpeech: data.partOfSpeech,
        example: data.example,
        exampleTranslation: data.exampleTranslation,
      );
  final String objectId, languageCode, word, meaningVi;
  final String? pronunciation, partOfSpeech, example, exampleTranslation;
}

final class FlashcardRuntimeView {
  const FlashcardRuntimeView({
    required this.cards,
    required this.index,
    required this.revealed,
    required this.busy,
    required this.onReveal,
    required this.onRate,
    required this.onPrevious,
    required this.onNext,
  });
  final List<FlashcardDisplayData> cards;
  final int index;
  final bool revealed, busy;
  final VoidCallback onReveal, onPrevious, onNext;
  final ValueChanged<bool> onRate;
}

class FlashcardPage extends StatefulWidget {
  const FlashcardPage({
    super.key,
    required this.languageCode,
    required this.cards,
    required this.initialObjectId,
    required this.onClose,
    this.runtime,
  });

  final String? languageCode;
  final List<VocabularyPreviewData> cards;
  final String initialObjectId;
  final VoidCallback onClose;
  final FlashcardRuntimeView? runtime;

  @override
  State<FlashcardPage> createState() => _FlashcardPageState();
}

class _FlashcardPageState extends State<FlashcardPage> {
  late int _currentIndex;
  bool _showBack = false;
  bool _runtimeShowFront = false;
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
    final runtime = widget.runtime;
    final cards =
        runtime?.cards ??
        widget.cards.map(FlashcardDisplayData.fromPreview).toList();
    final currentIndex = runtime?.index ?? _currentIndex;
    final hasCards =
        cards.isNotEmpty &&
        (runtime != null
            ? currentIndex >= 0 && currentIndex < cards.length
            : cards.any((card) => card.objectId == widget.initialObjectId));
    final card = hasCards ? cards[currentIndex] : null;
    final isChinese = widget.languageCode == 'ZH';
    final language = widget.languageCode == null
        ? strings.vocabularyInvalidPreview
        : isChinese
        ? strings.homeChinese
        : widget.languageCode == 'JA'
        ? strings.chooseLanguageJapanese
        : widget.languageCode == 'KO'
        ? strings.chooseLanguageKorean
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
                      current: hasCards ? currentIndex + 1 : 0,
                      total: cards.length,
                      stack: stackControls,
                      onClose: widget.onClose,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    if (hasCards)
                      Semantics(
                        label: strings.flashcardProgress,
                        value: '${currentIndex + 1} / ${cards.length}',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          child: LinearProgressIndicator(
                            value: (currentIndex + 1) / cards.length,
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
                                            showBack: runtime == null
                                                ? _showBack
                                                : runtime.revealed &&
                                                      !_runtimeShowFront,
                                            rating: runtime == null
                                                ? _ratings[card.objectId]
                                                : null,
                                            onFlip: runtime == null
                                                ? () => setState(() {
                                                    _showBack = !_showBack;
                                                  })
                                                : () {
                                                    if (runtime.busy) return;
                                                    if (!runtime.revealed) {
                                                      runtime.onReveal();
                                                    } else {
                                                      setState(
                                                        () => _runtimeShowFront =
                                                            !_runtimeShowFront,
                                                      );
                                                    }
                                                  },
                                            onRate: runtime == null
                                                ? (remembered) => setState(() {
                                                    _ratings[card.objectId] =
                                                        remembered;
                                                  })
                                                : (remembered) {
                                                    if (runtime.revealed &&
                                                        !runtime.busy) {
                                                      runtime.onRate(
                                                        remembered,
                                                      );
                                                    }
                                                  },
                                            onAudio: runtime == null
                                                ? () =>
                                                      _showAudioPending(strings)
                                                : null,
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
                              canGoPrevious: currentIndex > 0,
                              canGoNext: currentIndex < cards.length - 1,
                              onPrevious: runtime == null
                                  ? () => _move(-1)
                                  : () {
                                      _runtimeShowFront = false;
                                      runtime.onPrevious();
                                    },
                              onNext: runtime == null
                                  ? () => _move(1)
                                  : () {
                                      _runtimeShowFront = false;
                                      runtime.onNext();
                                    },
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
                        rating: runtime == null && card != null
                            ? _ratings[card.objectId]
                            : null,
                        onRate: runtime == null
                            ? (remembered) => setState(() {
                                _ratings[card!.objectId] = remembered;
                              })
                            : (remembered) {
                                if (runtime.revealed && !runtime.busy) {
                                  runtime.onRate(remembered);
                                }
                              },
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
                isChinese
                    ? strings.homeChinese
                    : code == 'JA'
                    ? strings.chooseLanguageJapanese
                    : code == 'KO'
                    ? strings.chooseLanguageKorean
                    : strings.homeEnglish,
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

  final FlashcardDisplayData data;
  final AppLocalizations strings;
  final bool showBack;
  final bool? rating;
  final VoidCallback onFlip;
  final ValueChanged<bool> onRate;
  final VoidCallback? onAudio;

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
  final VoidCallback? onAudio;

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

  final FlashcardDisplayData data;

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
      if (data.pronunciation != null || data.partOfSpeech != null)
        Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.xs,
          children: [
            if (data.pronunciation != null)
              Text(
                data.pronunciation!,
                textAlign: TextAlign.center,
                style: AppTypography.body.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            if (data.pronunciation != null && data.partOfSpeech != null)
              Text(
                '·',
                style: AppTypography.body.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            if (data.partOfSpeech != null)
              Text(
                data.partOfSpeech!,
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

  final FlashcardDisplayData data;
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
      if (data.example != null) ...[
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
        if (data.exampleTranslation != null)
          Text(
            data.exampleTranslation!,
            textAlign: TextAlign.center,
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
      ],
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
