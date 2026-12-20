import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ChooseLanguagePage extends StatefulWidget {
  const ChooseLanguagePage({
    super.key,
    required this.onBack,
    required this.onContinue,
    this.allowAllLanguages = false,
    this.initialLanguageCode,
    this.submitting = false,
    this.errorText,
  });

  final VoidCallback onBack;
  final void Function(String languageCode, int dailyGoalWords) onContinue;
  final bool allowAllLanguages;
  final String? initialLanguageCode;
  final bool submitting;
  final String? errorText;

  @override
  State<ChooseLanguagePage> createState() => _ChooseLanguagePageState();
}

enum _LearningLanguage { english, chinese, japanese, korean }

class _ChooseLanguagePageState extends State<ChooseLanguagePage> {
  _LearningLanguage _selectedLanguage = _LearningLanguage.english;
  int _selectedDailyGoal = 10;

  @override
  void initState() {
    super.initState();
    _selectedLanguage = switch (widget.initialLanguageCode) {
      'ZH' => _LearningLanguage.chinese,
      'JA' => _LearningLanguage.japanese,
      'KO' => _LearningLanguage.korean,
      _ => _LearningLanguage.english,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final verticalPadding = AppSpacing.sm + AppSpacing.md;
                  final minContentHeight =
                      constraints.maxHeight > verticalPadding
                      ? constraints.maxHeight - verticalPadding
                      : 0.0;
                  return SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.md,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: minContentHeight),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Header(onBack: widget.onBack, strings: strings),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            strings.chooseLanguageTitle,
                            style: AppTypography.screenTitle,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            strings.chooseLanguageDescription,
                            style: AppTypography.body.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xxxl),
                          ..._LearningLanguage.values.map(
                            (language) => Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.xs,
                              ),
                              child: _LanguageOption(
                                language: language,
                                selected: _selectedLanguage == language,
                                strings: strings,
                                onTap: () => setState(() {
                                  _selectedLanguage = language;
                                }),
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          _DailyGoalSelector(
                            selectedGoal: _selectedDailyGoal,
                            strings: strings,
                            onSelected: (goal) => setState(() {
                              _selectedDailyGoal = goal;
                            }),
                          ),
                          if (widget.errorText != null) ...[
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              widget.errorText!,
                              style: AppTypography.caption.copyWith(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.xs,
                AppSpacing.md,
                AppSpacing.sm,
              ),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: widget.submitting
                      ? null
                      : () => _continuePreview(context, strings),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.max,
                    children: [
                      Flexible(
                        child: Text(
                          strings.chooseLanguageContinue,
                          textAlign: TextAlign.center,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      const Icon(Icons.arrow_forward_rounded, size: 20),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _continuePreview(BuildContext context, AppLocalizations strings) {
    final languageCode = switch (_selectedLanguage) {
      _LearningLanguage.english => 'EN',
      _LearningLanguage.chinese => 'ZH',
      _LearningLanguage.japanese => 'JA',
      _LearningLanguage.korean => 'KO',
    };

    if (widget.allowAllLanguages ||
        languageCode == 'EN' ||
        languageCode == 'ZH') {
      widget.onContinue(languageCode, _selectedDailyGoal);
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.chooseLanguageHomeUnavailable(languageCode)),
        ),
      );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack, required this.strings});

  final VoidCallback onBack;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: AppSpacing.xs,
      children: [
        SizedBox(
          width: 48,
          height: 48,
          child: IconButton(
            onPressed: onBack,
            tooltip: strings.chooseLanguageBack,
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.surface,
              foregroundColor: Theme.of(context).colorScheme.onSurface,
              side: const BorderSide(color: AppColors.border),
            ),
            icon: const Icon(Icons.arrow_back_rounded, size: 20),
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.infoBackground,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              strings.chooseLanguageStep,
              style: AppTypography.label.copyWith(
                color: AppColors.infoForeground,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LanguageOption extends StatelessWidget {
  const _LanguageOption({
    required this.language,
    required this.selected,
    required this.strings,
    required this.onTap,
  });

  final _LearningLanguage language;
  final bool selected;
  final AppLocalizations strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (code, name, description) = switch (language) {
      _LearningLanguage.english => (
        'EN',
        strings.chooseLanguageEnglish,
        strings.chooseLanguageEnglishDescription,
      ),
      _LearningLanguage.chinese => (
        'ZH',
        strings.chooseLanguageChinese,
        strings.chooseLanguageChineseDescription,
      ),
      _LearningLanguage.japanese => (
        'JA',
        strings.chooseLanguageJapanese,
        strings.chooseLanguageJapaneseDescription,
      ),
      _LearningLanguage.korean => (
        'KO',
        strings.chooseLanguageKorean,
        strings.chooseLanguageKoreanDescription,
      ),
    };

    return Semantics(
      key: ValueKey('language-option-$code'),
      container: true,
      label: '$name, $description, $code',
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: Material(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerLow
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('language-$code'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primarySoft
                        : Theme.of(context).colorScheme.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                  child: Text(
                    code,
                    style: AppTypography.label.copyWith(
                      color: selected
                          ? AppColors.onPrimarySoft
                          : Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: AppTypography.cardTitle),
                      Text(
                        description,
                        style: AppTypography.caption.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  color: selected ? AppColors.primary : AppColors.controlBorder,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DailyGoalSelector extends StatelessWidget {
  const _DailyGoalSelector({
    required this.selectedGoal,
    required this.strings,
    required this.onSelected,
  });

  final int selectedGoal;
  final AppLocalizations strings;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              runSpacing: AppSpacing.xxs,
              children: [
                Text(
                  strings.chooseLanguageDailyGoal,
                  style: AppTypography.label.copyWith(
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                Text(
                  strings.chooseLanguageRecommended,
                  style: AppTypography.caption.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Theme.of(context).colorScheme.secondary
                        : AppColors.infoForeground,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (final goal in const [5, 10, 20]) ...[
                  if (goal != 5) const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: _GoalOption(
                      goal: goal,
                      selected: selectedGoal == goal,
                      label: strings.chooseLanguageGoalLabel(goal),
                      onTap: () => onSelected(goal),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _GoalOption extends StatelessWidget {
  const _GoalOption({
    required this.goal,
    required this.selected,
    required this.label,
    required this.onTap,
  });

  final int goal;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: ValueKey('goal-option-$goal'),
      button: true,
      label: label,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      child: OutlinedButton(
        key: ValueKey('goal-$goal'),
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AppSpacing.controlMinHeight),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
          foregroundColor: selected
              ? AppColors.onPrimarySoft
              : Theme.of(context).colorScheme.onSurface,
          backgroundColor: selected
              ? AppColors.primarySoft
              : Theme.of(context).colorScheme.surface,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.control),
          ),
          textStyle: AppTypography.label,
        ),
        child: Text(label, textAlign: TextAlign.center),
      ),
    );
  }
}
