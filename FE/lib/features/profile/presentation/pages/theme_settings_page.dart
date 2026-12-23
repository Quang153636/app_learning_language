import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/core/design_system/theme/app_theme.dart';
import 'package:app_learning_language/app/theme/app_theme_mode.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class ThemeSettingsPage extends ConsumerStatefulWidget {
  const ThemeSettingsPage({
    super.key,
    required this.onBack,
    this.timezoneSection,
    this.notificationSection,
  });
  final VoidCallback onBack;
  final Widget? timezoneSection;
  final Widget? notificationSection;
  @override
  ConsumerState<ThemeSettingsPage> createState() => _ThemeSettingsPageState();
}

class _ThemeSettingsPageState extends ConsumerState<ThemeSettingsPage> {
  late ThemeMode draft;

  @override
  void initState() {
    super.initState();
    draft = ref.read(appThemeModeProvider);
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: widget.onBack,
          tooltip: s.themeBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(s.profileTheme),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final wide =
                            constraints.maxWidth >= 300 &&
                            MediaQuery.textScalerOf(context).scale(1) < 1.6;
                        final width = wide
                            ? (constraints.maxWidth - AppSpacing.xs) / 2
                            : constraints.maxWidth;
                        return Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: [
                            _PreviewCard(
                              width: width,
                              label: s.themeLightPreview,
                              dark: false,
                              selected: draft == ThemeMode.light,
                              onTap: () =>
                                  setState(() => draft = ThemeMode.light),
                            ),
                            _PreviewCard(
                              width: width,
                              label: s.themeDarkPreview,
                              dark: true,
                              selected: draft == ThemeMode.dark,
                              onTap: () =>
                                  setState(() => draft = ThemeMode.dark),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      child: Column(
                        children: [
                          _option(
                            s.themeAlwaysLight,
                            s.themeLightHint,
                            Icons.light_mode_outlined,
                            ThemeMode.light,
                          ),
                          const Divider(height: 1),
                          _option(
                            s.themeAlwaysDark,
                            s.themeDarkHint,
                            Icons.dark_mode_outlined,
                            ThemeMode.dark,
                          ),
                          const Divider(height: 1),
                          _option(
                            s.themeFollowSystem,
                            s.themeSystemHint,
                            Icons.settings_suggest_outlined,
                            ThemeMode.system,
                          ),
                        ],
                      ),
                    ),
                    if (widget.timezoneSection != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      widget.timezoneSection!,
                    ],
                    if (widget.notificationSection != null) ...[
                      const SizedBox(height: AppSpacing.md),
                      widget.notificationSection!,
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(appThemeModeProvider.notifier).apply(draft);
                    widget.onBack();
                  },
                  child: Text(s.themeApply),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _option(String title, String hint, IconData icon, ThemeMode value) {
    final selected = draft == value;
    return ListTile(
      key: ValueKey('theme-option-${value.name}'),
      onTap: () => setState(() => draft = value),
      leading: Icon(
        icon,
        color: switch (value) {
          ThemeMode.light => Theme.of(context).colorScheme.tertiary,
          ThemeMode.dark => Theme.of(context).colorScheme.primary,
          ThemeMode.system => Theme.of(context).colorScheme.secondary,
        },
      ),
      title: Text(title, style: AppTypography.bodyStrong),
      subtitle: Text(hint, style: AppTypography.caption),
      trailing: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
        key: selected ? ValueKey('theme-selected-${value.name}') : null,
        color: selected
            ? Theme.of(context).colorScheme.primary
            : Theme.of(context).colorScheme.outline,
      ),
      isThreeLine: MediaQuery.textScalerOf(context).scale(1) >= 1.6,
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.width,
    required this.label,
    required this.dark,
    required this.selected,
    required this.onTap,
  });
  final double width;
  final String label;
  final bool dark, selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final foreground = dark
        ? AppTheme.dark.colorScheme.onSurface
        : AppTheme.light.colorScheme.onSurface;
    final background = dark
        ? AppTheme.dark.colorScheme.surface
        : AppTheme.light.colorScheme.surface;
    return SizedBox(
      width: width,
      child: Material(
        color: background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.card),
          side: BorderSide(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outline,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.card),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  dark ? Icons.dark_mode : Icons.light_mode,
                  color: dark
                      ? AppTheme.dark.colorScheme.primary
                      : AppTheme.light.colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 7,
                  width: 40,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: AppSpacing.xs),
                Container(height: 7, width: 90, color: foreground),
                const SizedBox(height: AppSpacing.xs),
                Container(
                  height: 7,
                  width: 65,
                  color: foreground.withValues(alpha: 0.6),
                ),
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: AppTypography.label.copyWith(color: foreground),
                      ),
                    ),
                    Icon(
                      selected ? Icons.check_circle : Icons.circle_outlined,
                      size: 18,
                      color: selected ? theme.colorScheme.primary : foreground,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
