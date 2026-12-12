import 'dart:math' as math;

import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    required this.onStartLearning,
    required this.onLogin,
    super.key,
  });

  final VoidCallback onStartLearning;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);

    return Scaffold(
      body: SafeArea(
        child: _WelcomeContent(
          strings: strings,
          onStartLearning: onStartLearning,
          onLogin: onLogin,
        ),
      ),
    );
  }
}

class _WelcomeContent extends StatelessWidget {
  const _WelcomeContent({
    required this.strings,
    required this.onStartLearning,
    required this.onLogin,
  });

  final AppLocalizations strings;
  final VoidCallback onStartLearning;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final horizontalPadding = constraints.maxWidth >= 600
            ? AppSpacing.pageWide
            : AppSpacing.pageCompact;
        final contentInset = constraints.maxWidth >= 600
            ? AppSpacing.md
            : AppSpacing.sm;
        final contentWidth = constraints.maxWidth >= 600 ? 480.0 : 320.0;
        final minContentHeight = math.max(
          0.0,
          constraints.maxHeight - AppSpacing.xxl,
        );

        return SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: horizontalPadding,
            vertical: AppSpacing.md,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: contentWidth,
                minHeight: minContentHeight,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: contentInset),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _WelcomeHeader(strings: strings),
                      const SizedBox(height: AppSpacing.huge),
                      _WelcomeIllustration(
                        label: strings.welcomeIllustrationSemantics,
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Text(
                        strings.welcomeTitle,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        strings.welcomeDescription,
                        textAlign: TextAlign.center,
                        style: AppTypography.body.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _LearningLanguageChips(strings: strings),
                      const Spacer(),
                      _WelcomeActions(
                        strings: strings,
                        onStartLearning: onStartLearning,
                        onLogin: onLogin,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _WelcomeHeader extends StatelessWidget {
  const _WelcomeHeader({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(AppRadius.small),
              ),
              child: const Icon(
                Icons.center_focus_strong_outlined,
                color: AppColors.onPrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: Text(
                strings.welcomeBrand,
                style: AppTypography.cardTitle.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.primarySoft,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            child: Text(
              strings.welcomeLanguageCount,
              style: AppTypography.label.copyWith(
                color: AppColors.onPrimarySoft,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        child: Image.asset(
          'assets/images/welcome_illustration_temporary.png',
          fit: BoxFit.cover,
          semanticLabel: label,
        ),
      ),
    );
  }
}

class _LearningLanguageChips extends StatelessWidget {
  const _LearningLanguageChips({required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final labels = [
      strings.welcomeLanguageEnglish,
      strings.welcomeLanguageChinese,
      strings.welcomeLanguageJapanese,
      strings.welcomeLanguageKorean,
    ];

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: labels.map((label) {
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            child: Text(
              label,
              style: AppTypography.label.copyWith(
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _WelcomeActions extends StatelessWidget {
  const _WelcomeActions({
    required this.strings,
    required this.onStartLearning,
    required this.onLogin,
  });

  final AppLocalizations strings;
  final VoidCallback onStartLearning;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: onStartLearning,
          child: Text(strings.welcomeStartLearning),
        ),
        const SizedBox(height: AppSpacing.xs),
        OutlinedButton(onPressed: onLogin, child: Text(strings.welcomeLogin)),
      ],
    );
  }
}
