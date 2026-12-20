import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/features/vocabulary/domain/vocabulary_draft_repository.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

final class VocabularyResultViewData {
  const VocabularyResultViewData({
    required this.languageCode,
    required this.word,
    required this.meaningVi,
    required this.example,
    required this.exampleTranslation,
    this.pronunciation,
    this.partOfSpeech,
    this.confidence,
    this.imageAlignment,
    this.imageScale,
  });

  final String languageCode, word, meaningVi, example, exampleTranslation;
  final String? pronunciation, partOfSpeech;
  final int? confidence;
  final Alignment? imageAlignment;
  final double? imageScale;

  factory VocabularyResultViewData.fromPreview(VocabularyPreviewData preview) =>
      VocabularyResultViewData(
        languageCode: preview.languageCode,
        word: preview.word,
        meaningVi: preview.meaningVi,
        example: preview.example,
        exampleTranslation: preview.exampleTranslation,
        pronunciation: preview.pronunciation,
        partOfSpeech: preview.partOfSpeech,
        confidence: preview.confidence,
        imageAlignment: preview.imageAlignment,
        imageScale: preview.imageScale,
      );

  factory VocabularyResultViewData.fromDraft(VocabularyDraftState draft) {
    final content = draft.content!;
    return VocabularyResultViewData(
      languageCode: draft.language,
      word: content.term,
      meaningVi: content.meaningVi,
      example: content.exampleTarget,
      exampleTranslation: content.exampleVi,
      pronunciation: content.readingText,
      partOfSpeech: content.partOfSpeech,
    );
  }
}

class VocabularyResultPage extends StatelessWidget {
  const VocabularyResultPage({
    super.key,
    required this.preview,
    required this.onBack,
    required this.onFlashcard,
    this.runtimeDraft,
    this.onEdit,
    this.onSave,
    this.onScanAnother,
    this.busy = false,
  });

  final VocabularyPreviewData? preview;
  final VoidCallback onBack;
  final VoidCallback onFlashcard;
  final VocabularyDraftState? runtimeDraft;
  final VoidCallback? onEdit, onSave, onScanAnother;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final runtimeContent = runtimeDraft?.content;
    final runtimeMode = runtimeDraft != null;
    final data = runtimeContent == null
        ? (preview == null
              ? null
              : VocabularyResultViewData.fromPreview(preview!))
        : VocabularyResultViewData.fromDraft(runtimeDraft!);

    return Scaffold(
      body: Semantics(
        container: true,
        namesRoute: data != null,
        label: data == null
            ? strings.vocabularyInvalidPreview
            : strings.vocabularyRouteSemantics(switch (data.languageCode) {
                'ZH' => strings.homeChinese,
                'JA' => strings.chooseLanguageJapanese,
                'KO' => strings.chooseLanguageKorean,
                _ => strings.homeEnglish,
              }),
        child: SafeArea(
          child: Column(
            children: [
              _VocabularyHeader(
                strings: strings,
                languageCode: data?.languageCode,
                onBack: onBack,
                onPendingAction: onEdit ?? () => _showPending(context, strings),
              ),
              Expanded(
                child: data == null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Text(
                            strings.vocabularyInvalidPreview,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: _VocabularyCard(
                          data: data,
                          strings: strings,
                          onPendingAction: () => _showPending(context, strings),
                          runtimeMode: runtimeMode,
                          onSave: busy ? null : onSave,
                        ),
                      ),
              ),
              if (data != null)
                _VocabularyFooter(
                  strings: strings,
                  onPendingAction: () => _showPending(context, strings),
                  onFlashcard: onFlashcard,
                  onScanAnother: onScanAnother,
                  runtimeMode: runtimeMode,
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPending(BuildContext context, AppLocalizations strings) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(strings.vocabularyIntegrationPending)),
      );
  }
}

class _VocabularyHeader extends StatelessWidget {
  const _VocabularyHeader({
    required this.strings,
    required this.languageCode,
    required this.onBack,
    required this.onPendingAction,
  });

  final AppLocalizations strings;
  final String? languageCode;
  final VoidCallback onBack;
  final VoidCallback onPendingAction;

  @override
  Widget build(BuildContext context) {
    final isChinese = languageCode == 'ZH';
    final back = IconButton(
      tooltip: strings.vocabularyBack,
      onPressed: onBack,
      icon: const Icon(Icons.arrow_back_rounded),
    );
    final edit = IconButton(
      tooltip: strings.vocabularyEdit,
      onPressed: languageCode == null ? null : onPendingAction,
      icon: const Icon(Icons.edit_outlined),
    );
    final badge = languageCode == null
        ? null
        : Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              color: isChinese
                  ? AppColors.infoBackground
                  : AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              strings.vocabularyLanguageTag(switch (languageCode) {
                'ZH' => strings.homeChinese,
                'JA' => strings.chooseLanguageJapanese,
                'KO' => strings.chooseLanguageKorean,
                _ => strings.homeEnglish,
              }, languageCode!),
              style: AppTypography.label.copyWith(
                color: isChinese
                    ? AppColors.infoForeground
                    : AppColors.onPrimarySoft,
              ),
            ),
          );

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.maxWidth < 350 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.4;
        if (compact) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [back, const Spacer(), edit]),
                ?badge,
              ],
            ),
          );
        }
        return SizedBox(
          height: 56,
          child: Row(
            children: [back, const Spacer(), ?badge, const Spacer(), edit],
          ),
        );
      },
    );
  }
}

class _VocabularyCard extends StatelessWidget {
  const _VocabularyCard({
    required this.data,
    required this.strings,
    required this.onPendingAction,
    this.runtimeMode = false,
    this.onSave,
  });

  final VocabularyResultViewData data;
  final AppLocalizations strings;
  final VoidCallback onPendingAction;
  final bool runtimeMode;
  final VoidCallback? onSave;

  @override
  Widget build(BuildContext context) {
    final meaningColor = data.languageCode == 'ZH'
        ? AppColors.infoForeground
        : AppColors.rank;
    final readableMeaningColor = Theme.of(context).brightness == Brightness.dark
        ? ColorScheme.fromSeed(
            seedColor: meaningColor,
            brightness: Brightness.dark,
          ).primary
        : meaningColor;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardCompact),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                  child: SizedBox(
                    width: 64,
                    height: 64,
                    child: runtimeMode
                        ? ColoredBox(
                            color: Theme.of(context)
                                .colorScheme
                                .surfaceContainerHigh,
                          )
                        : Transform.translate(
                            offset: Offset(
                              -data.imageAlignment!.x *
                                  64 *
                                  data.imageScale! /
                                  2,
                              -data.imageAlignment!.y *
                                  64 *
                                  data.imageScale! /
                                  2,
                            ),
                            child: Transform.scale(
                              scale: data.imageScale!,
                              child: Image.asset(
                                VocabularyPreviewFixtures.imageAsset,
                                width: 64,
                                height: 64,
                                fit: BoxFit.cover,
                                semanticLabel: strings.vocabularyImageSemantics(
                                  data.word,
                                ),
                              ),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: AppSpacing.xs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          if (data.confidence != null)
                            _InfoTag(
                              text: strings.vocabularyConfidence(
                                data.confidence!,
                              ),
                              background: AppColors.successBackground,
                              foreground: AppColors.successForeground,
                            ),
                          if (data.partOfSpeech?.isNotEmpty == true)
                            _InfoTag(
                              text: data.partOfSpeech!,
                              background: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHigh,
                              foreground: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                        ],
                      ),
                      Text(data.word, style: AppTypography.screenTitle),
                      if (data.pronunciation?.isNotEmpty == true || runtimeMode)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                data.pronunciation ?? '',
                                style: AppTypography.body.copyWith(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                            ),
                            IconButton(
                              tooltip: strings.vocabularyPronunciation,
                              onPressed: runtimeMode ? null : onPendingAction,
                              icon: const Icon(Icons.volume_up_rounded),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: AppSpacing.section),
            Text(
              strings.vocabularyMeaningHeading,
              style: AppTypography.label.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              data.meaningVi,
              style: AppTypography.cardTitle.copyWith(
                color: readableMeaningColor,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _ExampleCard(
              data: data,
              strings: strings,
              onPendingAction: onPendingAction,
              runtimeMode: runtimeMode,
            ),
            const SizedBox(height: AppSpacing.sm),
            LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 300 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.4) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      OutlinedButton.icon(
                        onPressed: runtimeMode ? onSave : onPendingAction,
                        icon: const Icon(Icons.bookmark_border_rounded),
                        label: Text(strings.vocabularySave),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      OutlinedButton.icon(
                        onPressed: runtimeMode ? null : onPendingAction,
                        icon: const Icon(Icons.folder_open_outlined),
                        label: Text(strings.vocabularyAddToCollection),
                      ),
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: runtimeMode ? onSave : onPendingAction,
                        icon: const Icon(Icons.bookmark_border_rounded),
                        label: Text(strings.vocabularySave),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: runtimeMode ? null : onPendingAction,
                        icon: const Icon(Icons.folder_open_outlined),
                        label: Text(strings.vocabularyAddToCollection),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard({
    required this.data,
    required this.strings,
    required this.onPendingAction,
    this.runtimeMode = false,
  });

  final VocabularyResultViewData data;
  final AppLocalizations strings;
  final VoidCallback onPendingAction;
  final bool runtimeMode;

  @override
  Widget build(BuildContext context) {
    final audioButton = TextButton.icon(
      onPressed: runtimeMode ? null : onPendingAction,
      icon: const Icon(Icons.volume_up_rounded, size: 16),
      label: Text(strings.vocabularyExampleAudio),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerHigh
            : AppColors.canvas,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final compact =
                  constraints.maxWidth < 280 ||
                  MediaQuery.textScalerOf(context).scale(1) > 1.4;
              final heading = Text(
                strings.vocabularyExampleHeading,
                style: AppTypography.label.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              );
              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    heading,
                    Align(alignment: Alignment.centerRight, child: audioButton),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: heading),
                  audioButton,
                ],
              );
            },
          ),
          Text(
            data.languageCode == 'ZH'
                ? '“${data.example}”'
                : '"${data.example}"',
            style: AppTypography.bodyStrong,
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            data.exampleTranslation,
            style: AppTypography.body.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class _VocabularyFooter extends StatelessWidget {
  const _VocabularyFooter({
    required this.strings,
    required this.onPendingAction,
    required this.onFlashcard,
    this.onScanAnother,
    this.runtimeMode = false,
  });

  final AppLocalizations strings;
  final VoidCallback onPendingAction;
  final VoidCallback onFlashcard;
  final VoidCallback? onScanAnother;
  final bool runtimeMode;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
          top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            onPressed: runtimeMode ? null : onFlashcard,
            icon: const Icon(Icons.style_outlined),
            label: Text(strings.vocabularyFlashcard),
          ),
          const SizedBox(height: AppSpacing.xs),
          OutlinedButton.icon(
            onPressed: runtimeMode ? onScanAnother : onPendingAction,
            icon: const Icon(Icons.camera_alt_outlined),
            label: Text(strings.vocabularyScanAnother),
          ),
        ],
      ),
    );
  }
}
