import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/join_study_group_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class JoinStudyGroupPage extends StatefulWidget {
  const JoinStudyGroupPage({
    super.key,
    required this.languageCode,
    required this.onClose,
  });
  final String languageCode;
  final VoidCallback onClose;
  @override
  State<JoinStudyGroupPage> createState() => _JoinStudyGroupPageState();
}

class _JoinStudyGroupPageState extends State<JoinStudyGroupPage> {
  late final TextEditingController code;
  bool found = true;
  String? searchError;
  JoinStudyGroupPreviewData get fixture => widget.languageCode == 'ZH'
      ? JoinStudyGroupPreviewFixtures.chinese
      : JoinStudyGroupPreviewFixtures.english;

  @override
  void initState() {
    super.initState();
    code = TextEditingController(text: fixture.code);
  }

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  void search() {
    FocusScope.of(context).unfocus();
    final input = code.text.trim();
    setState(() {
      found = input.toUpperCase() == fixture.code;
      searchError = input.isEmpty
          ? 'empty'
          : found
          ? null
          : 'notFound';
    });
  }

  void pendingPreview() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final zh = widget.languageCode == 'ZH';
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
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: s.joinStudyGroupClose,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: zh
                              ? AppColors.infoBackground
                              : AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xxs,
                          ),
                          child: Text(
                            '${widget.languageCode} ${zh ? s.homeChinese : s.homeEnglish}',
                            style: AppTypography.label.copyWith(
                              color: zh
                                  ? AppColors.infoForeground
                                  : AppColors.onPrimarySoft,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Theme.of(context).colorScheme.surface,
                      border: Border.all(color: AppColors.border),
                    ),
                    child: IconButton(
                      tooltip: s.joinStudyGroupGallery,
                      onPressed: pendingPreview,
                      icon: const Icon(Icons.photo_library_outlined),
                    ),
                  ),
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
                      decoration: BoxDecoration(
                        color: AppColors.textPrimary,
                        borderRadius: BorderRadius.circular(AppRadius.hero),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          children: [
                            Semantics(
                              label: s.joinStudyGroupQrPreview,
                              child: Container(
                                width: 152,
                                height: 152,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: AppColors.textSecondary,
                                  border: Border.all(color: AppColors.primary),
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.card,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.qr_code_2,
                                  color: AppColors.surface,
                                  size: 100,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            Text(
                              s.joinStudyGroupQrInstruction,
                              textAlign: TextAlign.center,
                              style: AppTypography.caption.copyWith(
                                color: AppColors.surface,
                              ),
                            ),
                          ],
                        ),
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
                              s.joinStudyGroupCodeLabel,
                              style: AppTypography.label,
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Row(
                              children: [
                                Expanded(
                                  child: Semantics(
                                    label: s.joinStudyGroupCodeLabel,
                                    child: TextFormField(
                                      key: const ValueKey('group-invite-code'),
                                      controller: code,
                                      decoration: const InputDecoration(),
                                      onChanged: (_) => setState(() {
                                        found = false;
                                        searchError = null;
                                      }),
                                      textInputAction: TextInputAction.search,
                                      onFieldSubmitted: (_) => search(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                FilledButton(
                                  onPressed: search,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: AppColors.progressFill,
                                    foregroundColor: AppColors.onPrimary,
                                  ),
                                  child: Text(s.joinStudyGroupFind),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (found)
                      Container(
                        margin: const EdgeInsets.only(top: AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerLow
                              : AppColors.surface,
                          border: Border.all(color: AppColors.primary),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: AppColors.successBackground,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs,
                                        vertical: AppSpacing.xxs,
                                      ),
                                      child: Text(
                                        s.joinStudyGroupFound,
                                        style: AppTypography.label.copyWith(
                                          color: AppColors.successForeground,
                                        ),
                                      ),
                                    ),
                                  ),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: zh
                                          ? AppColors.infoBackground
                                          : AppColors.primarySoft,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.pill,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.xs,
                                        vertical: AppSpacing.xxs,
                                      ),
                                      child: Text(
                                        widget.languageCode,
                                        style: AppTypography.label.copyWith(
                                          color: zh
                                              ? AppColors.infoForeground
                                              : AppColors.onPrimarySoft,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppSpacing.xs),
                              Row(
                                children: [
                                  Container(
                                    width: AppSpacing.controlMinHeight,
                                    height: AppSpacing.controlMinHeight,
                                    decoration: BoxDecoration(
                                      color: AppColors.infoBackground,
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.control,
                                      ),
                                    ),
                                    child: Icon(
                                      Icons.menu_book_outlined,
                                      color: AppColors.infoForeground,
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.xs),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          fixture.name,
                                          style: AppTypography.cardTitle,
                                        ),
                                        Text(
                                          s.joinStudyGroupMembers(
                                            fixture.members,
                                            zh ? s.homeChinese : s.homeEnglish,
                                          ),
                                          style: AppTypography.caption,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (searchError != null)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: Text(
                          searchError == 'empty'
                              ? s.joinStudyGroupEmptyCode
                              : s.joinStudyGroupNotFound,
                          style: AppTypography.body.copyWith(
                            color: Theme.of(context).colorScheme.error,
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
                  onPressed: found ? pendingPreview : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(
                      AppSpacing.controlMinHeight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(s.joinStudyGroupSubmit),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
