import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

enum AppBottomTab { home, learning, community, profile }

/// Shared visual navigation. The caller owns all route and preview decisions.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    super.key,
    required this.selectedTab,
    required this.onHome,
    required this.onLearning,
    required this.onCamera,
    required this.onCommunity,
    required this.onProfile,
  });

  final AppBottomTab selectedTab;
  final VoidCallback onHome;
  final VoidCallback onLearning;
  final VoidCallback onCamera;
  final VoidCallback onCommunity;
  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final tabs = <(AppBottomTab, IconData, IconData, String, VoidCallback)>[
      (
        AppBottomTab.home,
        Icons.home_outlined,
        Icons.home_rounded,
        strings.homeTabHome,
        onHome,
      ),
      (
        AppBottomTab.learning,
        Icons.menu_book_outlined,
        Icons.menu_book_rounded,
        strings.homeTabLearning,
        onLearning,
      ),
      (
        AppBottomTab.community,
        Icons.forum_outlined,
        Icons.forum_rounded,
        strings.homeTabCommunity,
        onCommunity,
      ),
      (
        AppBottomTab.profile,
        Icons.person_outline_rounded,
        Icons.person_rounded,
        strings.homeTabProfile,
        onProfile,
      ),
    ];
    final caption = MediaQuery.textScalerOf(context).scale(12);
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stacked = constraints.maxWidth < 420 && caption >= 18;
          final itemHeight =
              (caption * (stacked ? 5.8 : 4) + (stacked ? 32 : 20)).clamp(
                64.0,
                200.0,
              );
          final items = [
            for (final tab in tabs)
              Expanded(
                child: _TabItem(
                  icon: selectedTab == tab.$1 ? tab.$3 : tab.$2,
                  label: tab.$4,
                  selected: selectedTab == tab.$1,
                  onTap: selectedTab == tab.$1 ? null : tab.$5,
                ),
              ),
          ];
          final camera = SizedBox(
            width: 56,
            height: 56,
            child: FloatingActionButton(
              heroTag: null,
              onPressed: onCamera,
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: const CircleBorder(),
              tooltip: strings.homeCameraAction,
              child: const Icon(Icons.camera_alt_outlined, size: 24),
            ),
          );
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            child: stacked
                ? Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xxs,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: itemHeight,
                          child: Row(children: items),
                        ),
                        const SizedBox(height: AppSpacing.xxs),
                        camera,
                      ],
                    ),
                  )
                : SizedBox(
                    height: itemHeight,
                    child: Row(
                      children: [
                        items[0],
                        items[1],
                        SizedBox(width: 56, child: Center(child: camera)),
                        items[2],
                        items[3],
                      ],
                    ),
                  ),
          );
        },
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected
        ? Theme.of(context).colorScheme.primary
        : Theme.of(context).colorScheme.onSurfaceVariant;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: onTap,
          child: SizedBox.expand(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: color, size: 24),
                const SizedBox(height: AppSpacing.xxs),
                Flexible(
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    style: AppTypography.caption.copyWith(
                      color: color,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
