import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/learning_environment/presentation/widgets/switch_environment_widgets.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class SwitchEnvironmentPage extends StatefulWidget {
  const SwitchEnvironmentPage({
    super.key,
    required this.activeEnvironment,
    required this.otherEnvironment,
    required this.onClose,
    required this.onConfirm,
  });

  final HomePreviewData activeEnvironment;
  final HomePreviewData otherEnvironment;
  final VoidCallback onClose;
  final ValueChanged<String> onConfirm;

  @override
  State<SwitchEnvironmentPage> createState() => _SwitchEnvironmentPageState();
}

class _SwitchEnvironmentPageState extends State<SwitchEnvironmentPage> {
  late String _selectedLanguageCode;

  @override
  void initState() {
    super.initState();
    _selectedLanguageCode = widget.otherEnvironment.languageCode;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final active = widget.activeEnvironment;
    final other = widget.otherEnvironment;
    final activeName = _languageName(active, strings);
    final otherName = _languageName(other, strings);
    final activeSummary = strings.switchEnvironmentSummary(
      active.wordsLearnedTotal,
      active.xpText,
      active.streakDays,
    );
    final otherSummary = strings.switchEnvironmentSummary(
      other.wordsLearnedTotal,
      other.xpText,
      other.streakDays,
    );
    final isOtherSelected = _selectedLanguageCode == other.languageCode;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            SwitchEnvironmentHeader(strings: strings, onClose: widget.onClose),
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
                          SwitchEnvironmentNotice(strings: strings),
                          const SizedBox(height: AppSpacing.sm),
                          SwitchEnvironmentSectionLabel(
                            label: strings.switchEnvironmentActiveLabel,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          SwitchEnvironmentCard(
                            key: const ValueKey('active-environment'),
                            environment: active,
                            languageName: active.languageName,
                            summary: activeSummary,
                            semanticsLabel: strings
                                .switchEnvironmentActiveSemantics(
                                  activeName,
                                  activeSummary,
                                ),
                            selected: true,
                            active: true,
                            actionLabel: strings.switchEnvironmentCurrent,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SwitchEnvironmentSectionLabel(
                            label: strings.switchEnvironmentOtherLabel,
                          ),
                          const SizedBox(height: AppSpacing.xxs),
                          SwitchEnvironmentCard(
                            key: ValueKey('environment-${other.languageCode}'),
                            environment: other,
                            languageName: otherName,
                            summary: otherSummary,
                            semanticsLabel: strings
                                .switchEnvironmentOtherSemantics(
                                  otherName,
                                  otherSummary,
                                ),
                            selected: isOtherSelected,
                            actionLabel: strings.switchEnvironmentSelectAction,
                            onTap: () => setState(() {
                              _selectedLanguageCode = other.languageCode;
                            }),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          UnstartedEnvironmentCard(
                            languageCode: 'JA',
                            languageName: strings.switchEnvironmentJapaneseName,
                            strings: strings,
                            onTap: () =>
                                _showAddPending(context, strings, 'JA'),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          UnstartedEnvironmentCard(
                            languageCode: 'KO',
                            languageName: strings.switchEnvironmentKoreanName,
                            strings: strings,
                            onTap: () =>
                                _showAddPending(context, strings, 'KO'),
                          ),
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
                  key: const ValueKey('confirm-environment-switch'),
                  onPressed: isOtherSelected
                      ? () => widget.onConfirm(_selectedLanguageCode)
                      : null,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, AppSpacing.controlMinHeight),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  child: Text(
                    strings.switchEnvironmentConfirm(other.languageName),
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

  String _languageName(HomePreviewData environment, AppLocalizations strings) {
    return switch (environment.languageCode) {
      'EN' => strings.switchEnvironmentEnglishName,
      'ZH' => strings.switchEnvironmentChineseName,
      _ => environment.languageName,
    };
  }

  void _showAddPending(
    BuildContext context,
    AppLocalizations strings,
    String languageCode,
  ) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.switchEnvironmentAddPending(languageCode)),
        ),
      );
  }
}
