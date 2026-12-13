import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/create_study_group_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class CreateStudyGroupPage extends StatefulWidget {
  const CreateStudyGroupPage({
    super.key,
    required this.languageCode,
    required this.onBack,
  });

  final String languageCode;
  final VoidCallback onBack;

  @override
  State<CreateStudyGroupPage> createState() => _CreateStudyGroupPageState();
}

class _CreateStudyGroupPageState extends State<CreateStudyGroupPage> {
  int topic = 0;
  late final TextEditingController name;
  late final TextEditingController goal;

  void submitPreview() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
      );
  }

  @override
  void initState() {
    super.initState();
    final fixture = widget.languageCode == 'ZH'
        ? CreateStudyGroupPreviewFixtures.chinese
        : CreateStudyGroupPreviewFixtures.english;
    name = TextEditingController(text: fixture.name);
    goal = TextEditingController(text: fixture.goal);
  }

  @override
  void dispose() {
    name.dispose();
    goal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final zh = widget.languageCode == 'ZH';
    final fixture = zh
        ? CreateStudyGroupPreviewFixtures.chinese
        : CreateStudyGroupPreviewFixtures.english;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: s.createStudyGroupBack,
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s.createStudyGroupTitle,
                      textAlign: TextAlign.center,
                      style: AppTypography.cardTitle,
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: zh
                            ? AppColors.infoBackground
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(AppRadius.card),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.language,
                            size: 18,
                            color: zh
                                ? AppColors.infoForeground
                                : AppColors.onPrimarySoft,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: Text(
                              s.createStudyGroupLanguage(
                                zh ? s.homeChinese : s.homeEnglish,
                              ),
                              style: AppTypography.label.copyWith(
                                color: zh
                                    ? AppColors.infoForeground
                                    : AppColors.onPrimarySoft,
                              ),
                            ),
                          ),
                          Text(
                            widget.languageCode,
                            style: AppTypography.label.copyWith(
                              color: zh
                                  ? AppColors.infoForeground
                                  : AppColors.onPrimarySoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              s.createStudyGroupName,
                              style: AppTypography.label,
                            ),
                            TextFormField(
                              key: const ValueKey('group-name'),
                              controller: name,
                              decoration: InputDecoration(
                                hintText: s.createStudyGroupName,
                              ),
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              s.createStudyGroupGoal,
                              style: AppTypography.label,
                            ),
                            TextFormField(
                              key: const ValueKey('group-goal'),
                              controller: goal,
                              minLines: 3,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                              decoration: InputDecoration(
                                hintText: s.createStudyGroupGoal,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              s.createStudyGroupTopic,
                              style: AppTypography.label,
                            ),
                            Wrap(
                              spacing: AppSpacing.xs,
                              runSpacing: AppSpacing.xs,
                              children: [
                                for (final entry in [
                                  s.createStudyGroupTopicDaily,
                                  zh
                                      ? s.createStudyGroupTopicHsk
                                      : s.createStudyGroupTopicIelts,
                                  s.createStudyGroupTopicPronunciation,
                                ].indexed)
                                  ChoiceChip(
                                    label: Text(entry.$2),
                                    selected: topic == entry.$1,
                                    selectedColor: AppColors.primary,
                                    showCheckmark: false,
                                    labelStyle: AppTypography.label.copyWith(
                                      color: topic == entry.$1
                                          ? AppColors.onPrimary
                                          : Theme.of(context)
                                                .colorScheme
                                                .onSurface,
                                    ),
                                    onSelected: (_) =>
                                        setState(() => topic = entry.$1),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Row(
                          children: [
                            Semantics(
                              label: s.createStudyGroupQrPreview,
                              child: Container(
                                width: 70,
                                height: 70,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerHigh,
                                  border: Border.all(color: AppColors.border),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.qr_code_2,
                                  size: 48,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurface,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.createStudyGroupQrTitle,
                                    style: AppTypography.label,
                                  ),
                                  Text(
                                    fixture.inviteCode,
                                    style: AppTypography.caption.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  ),
                                  Text(
                                    s.createStudyGroupQrHint,
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: submitPreview,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      AppSpacing.controlMinHeight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  icon: const Icon(Icons.group_add_outlined),
                  label: Text(
                    s.createStudyGroupSubmit,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
