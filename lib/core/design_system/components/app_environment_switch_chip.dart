import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:material_ui/material_ui.dart';

/// Shared header control surface. The caller owns the switch action.
class AppEnvironmentSwitchChip extends StatelessWidget {
  const AppEnvironmentSwitchChip({
    super.key,
    required this.label,
    required this.isChinese,
    this.onPressed,
    this.compact = false,
  });

  final String label;
  final bool isChinese;
  final VoidCallback? onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final foreground = isChinese
        ? AppColors.infoForeground
        : AppColors.onPrimarySoft;
    return Material(
      color: isChinese ? AppColors.infoBackground : AppColors.primarySoft,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSpacing.controlMinHeight,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? AppSpacing.xs : AppSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    label,
                    style: AppTypography.caption.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (!compact) const SizedBox(width: AppSpacing.xxs),
                Icon(
                  Icons.keyboard_arrow_down,
                  size: compact ? 12 : 16,
                  color: foreground,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
