import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class SwitchEnvironmentHeader extends StatelessWidget {
  const SwitchEnvironmentHeader({
    super.key,
    required this.strings,
    required this.onClose,
  });

  final AppLocalizations strings;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            SizedBox(
              width: 40,
              height: 40,
              child: IconButton(
                onPressed: onClose,
                tooltip: strings.switchEnvironmentClose,
                style: IconButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.surface,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                  side: const BorderSide(color: AppColors.border),
                ),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ),
            Expanded(
              child: Text(
                strings.switchEnvironmentTitle,
                textAlign: TextAlign.center,
                style: AppTypography.bodyStrong,
              ),
            ),
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }
}

class SwitchEnvironmentNotice extends StatelessWidget {
  const SwitchEnvironmentNotice({super.key, required this.strings});

  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.infoBackground,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: AppSpacing.xxs),
              child: Icon(
                Icons.shield_outlined,
                size: 16,
                color: AppColors.infoForeground,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Text(
                strings.switchEnvironmentDataNotice,
                style: AppTypography.caption.copyWith(
                  color: AppColors.infoForeground,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SwitchEnvironmentSectionLabel extends StatelessWidget {
  const SwitchEnvironmentSectionLabel({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: AppTypography.label.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class SwitchEnvironmentCard extends StatelessWidget {
  const SwitchEnvironmentCard({
    super.key,
    required this.environment,
    required this.languageName,
    required this.summary,
    required this.semanticsLabel,
    required this.selected,
    this.active = false,
    required this.actionLabel,
    this.onTap,
  });

  final HomePreviewData environment;
  final String languageName;
  final String summary;
  final String semanticsLabel;
  final bool selected;
  final bool active;
  final String actionLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isChinese = environment.variant == HomeLanguageVariant.chinese;
    final badgeBackground = isChinese
        ? AppColors.infoBackground
        : AppColors.primary;
    final badgeForeground = isChinese
        ? AppColors.infoForeground
        : AppColors.onPrimary;

    return Semantics(
      button: onTap != null,
      selected: selected,
      label: semanticsLabel,
      child: Material(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerLow
            : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(
                color: active ? AppColors.primary : AppColors.border,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                EnvironmentLanguageBadge(
                  code: environment.languageCode,
                  backgroundColor: badgeBackground,
                  foregroundColor: badgeForeground,
                  filled: active,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(languageName, style: AppTypography.bodyStrong),
                      Text(
                        summary,
                        style: AppTypography.caption.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                if (active)
                  Icon(
                    Icons.check_circle_rounded,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  )
                else
                  EnvironmentActionPill(label: actionLabel),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class UnstartedEnvironmentCard extends StatelessWidget {
  const UnstartedEnvironmentCard({
    super.key,
    required this.languageCode,
    required this.languageName,
    required this.strings,
    required this.onTap,
  });

  final String languageCode;
  final String languageName;
  final AppLocalizations strings;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: strings.switchEnvironmentAddSemantics(languageName),
      hint: strings.switchEnvironmentAddPending(languageCode),
      child: Material(
        color: Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.surfaceContainerLow
            : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.control),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.control),
          child: Container(
            constraints: const BoxConstraints(minHeight: 68),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.control),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                EnvironmentLanguageBadge(
                  code: languageCode,
                  backgroundColor: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHigh,
                  foregroundColor: Theme.of(context).colorScheme.onSurface,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(languageName, style: AppTypography.bodyStrong),
                      Text(
                        strings.switchEnvironmentNotStarted,
                        style: AppTypography.caption.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Icon(
                  Icons.add_circle_outline_rounded,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  size: 18,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class EnvironmentLanguageBadge extends StatelessWidget {
  const EnvironmentLanguageBadge({
    super.key,
    required this.code,
    required this.backgroundColor,
    required this.foregroundColor,
    this.filled = false,
  });

  final String code;
  final Color backgroundColor;
  final Color foregroundColor;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: filled ? backgroundColor : backgroundColor.withAlpha(255),
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: SizedBox(
        width: 40,
        height: 40,
        child: Center(
          child: Text(
            code,
            style: AppTypography.label.copyWith(color: foregroundColor),
          ),
        ),
      ),
    );
  }
}

class EnvironmentActionPill extends StatelessWidget {
  const EnvironmentActionPill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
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
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.onPrimarySoft,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
