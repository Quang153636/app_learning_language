import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/profile/presentation/preview/profile_preview_fixture.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.languageCode,
    required this.english,
    required this.chinese,
    required this.onSwitchEnvironment,
    required this.onHome,
    required this.onLearning,
    required this.onCommunity,
    required this.onCamera,
    required this.onThemeSettings,
    required this.onNotifications,
  });
  final String languageCode;
  final HomePreviewData english, chinese;
  final ValueChanged<String> onSwitchEnvironment;
  final VoidCallback onHome, onLearning, onCommunity, onCamera;
  final VoidCallback onThemeSettings;
  final VoidCallback onNotifications;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final p = ProfilePreviewFixtures.global;
    final zh = languageCode == 'ZH';
    void pending() => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s.communityPending)));
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xxs,
                      runSpacing: AppSpacing.xs,
                      children: [
                        const CircleAvatar(
                          radius: 14,
                          child: Icon(Icons.person_outline, size: 18),
                        ),
                        SizedBox(
                          width: 72,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.profileTitle,
                                style: AppTypography.bodyStrong,
                              ),
                              Text(
                                s.profileGlobal,
                                style: AppTypography.caption,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: onThemeSettings,
                          tooltip: s.profileTheme,
                          icon: const Icon(Icons.dark_mode_outlined),
                        ),
                        PopupMenuButton<String>(
                          tooltip: s.librarySelectLanguage,
                          onSelected: onSwitchEnvironment,
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'EN',
                              child: Text('EN ${s.homeEnglish}'),
                            ),
                            PopupMenuItem(
                              value: 'ZH',
                              child: Text('ZH ${s.homeChinese}'),
                            ),
                          ],
                          child: Chip(
                            backgroundColor: zh
                                ? AppColors.infoBackground
                                : Theme.of(context)
                                      .colorScheme
                                      .primaryContainer,
                            label: Text(
                              '$languageCode ${zh ? s.homeChinese : s.homeEnglish}',
                              style: TextStyle(
                                color: zh
                                    ? AppColors.infoForeground
                                    : Theme.of(context)
                                          .colorScheme
                                          .onPrimaryContainer,
                              ),
                            ),
                          ),
                        ),
                        NotificationBell(
                          languageCode: languageCode,
                          onPressed: onNotifications,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                const CircleAvatar(
                                  radius: 28,
                                  child: Icon(Icons.person_outline),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.name,
                                        style: AppTypography.cardTitle,
                                      ),
                                      Text(
                                        '${p.handle} · ${p.joined}',
                                        style: AppTypography.caption,
                                      ),
                                      Text(p.bio, style: AppTypography.caption),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(),
                            Wrap(
                              alignment: WrapAlignment.spaceAround,
                              spacing: AppSpacing.sm,
                              runSpacing: AppSpacing.sm,
                              children: [
                                _Metric(
                                  value: '${p.totalWords}',
                                  label: s.profileTotalWords,
                                ),
                                _Metric(
                                  value: p.totalXp,
                                  label: s.profileTotalXp,
                                ),
                                _Metric(
                                  value: '${p.achievements}',
                                  label: s.profileAchievements,
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: pending,
                              icon: const Icon(Icons.edit_outlined),
                              label: Text(s.profileEdit),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.xs,
                      children: [
                        Text(
                          s.profileLanguages,
                          style: AppTypography.cardTitle,
                        ),
                        TextButton(
                          onPressed: pending,
                          child: Text(s.profileAddLanguage),
                        ),
                      ],
                    ),
                    for (final data in [english, chinese])
                      Card(
                        child: InkWell(
                          key: ValueKey(
                            'profile-environment-${data.languageCode.toLowerCase()}',
                          ),
                          onTap: () => onSwitchEnvironment(data.languageCode),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: data.languageCode == 'ZH'
                                        ? AppColors.infoBackground
                                        : AppColors.primary,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                  child: Text(
                                    data.languageCode,
                                    style: AppTypography.label.copyWith(
                                      color: data.languageCode == 'ZH'
                                          ? AppColors.infoForeground
                                          : AppColors.onPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Wrap(
                                        spacing: AppSpacing.xs,
                                        children: [
                                          Text(
                                            data.languageCode == 'ZH'
                                                ? s.homeChinese
                                                : s.homeEnglish,
                                            style: AppTypography.bodyStrong,
                                          ),
                                          if (data.languageCode == languageCode)
                                            Text(
                                              s.profileSelected,
                                              style: AppTypography.caption
                                                  .copyWith(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .primary,
                                                  ),
                                            ),
                                        ],
                                      ),
                                      Text(
                                        s.profileEnvironmentSummary(
                                          data.wordsLearnedTotal,
                                          data.xpText,
                                          data.streakDays,
                                        ),
                                        style: AppTypography.caption,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Card(
                      child: Column(
                        children: [
                          _MenuItem(
                            icon: Icons.dark_mode_outlined,
                            label: s.profileTheme,
                            onTap: onThemeSettings,
                          ),
                          _MenuItem(
                            icon: Icons.article_outlined,
                            label: s.profilePosts,
                            onTap: pending,
                          ),
                          _MenuItem(
                            icon: Icons.groups_outlined,
                            label: s.profileGroups,
                            onTap: pending,
                          ),
                          _MenuItem(
                            icon: Icons.settings_outlined,
                            label: s.profileSecurity,
                            onTap: pending,
                          ),
                          _MenuItem(
                            icon: Icons.logout,
                            label: s.profileLogout,
                            onTap: pending,
                            danger: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              top: false,
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: SizedBox(
                  height: MediaQuery.textScalerOf(context).scale(12) >= 18
                      ? MediaQuery.textScalerOf(context).scale(12) * 8 + 32
                      : 68,
                  child: Row(
                    children: [
                      _Nav(
                        icon: Icons.home_outlined,
                        label: s.homeTabHome,
                        onTap: onHome,
                      ),
                      _Nav(
                        icon: Icons.menu_book_outlined,
                        label: s.homeTabLearning,
                        onTap: onLearning,
                      ),
                      SizedBox(
                        width: 56,
                        child: IconButton.filled(
                          style: IconButton.styleFrom(
                            backgroundColor: Theme.of(context)
                                .colorScheme
                                .primary,
                            foregroundColor: Theme.of(context)
                                .colorScheme
                                .onPrimary,
                          ),
                          onPressed: onCamera,
                          tooltip: s.homeCameraAction,
                          icon: const Icon(Icons.camera_alt_outlined),
                        ),
                      ),
                      _Nav(
                        icon: Icons.forum_outlined,
                        label: s.homeTabCommunity,
                        onTap: onCommunity,
                      ),
                      _Nav(
                        icon: Icons.person_outline,
                        label: s.homeTabProfile,
                        selected: true,
                      ),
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
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});
  final String value, label;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: AppTypography.bodyStrong.copyWith(
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
      Text(label, style: AppTypography.caption),
    ],
  );
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Row(
        children: [
          Icon(
            icon,
            size: 18,
            color: danger
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              label,
              style: AppTypography.label.copyWith(
                color: danger
                    ? Theme.of(context).colorScheme.error
                    : Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          Icon(
            Icons.chevron_right,
            color: danger
                ? Theme.of(context).colorScheme.error
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    ),
  );
}

class _Nav extends StatelessWidget {
  const _Nav({
    required this.icon,
    required this.label,
    this.onTap,
    this.selected = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool selected;
  @override
  Widget build(BuildContext context) => Expanded(
    child: InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            color: selected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.caption.copyWith(
              color: selected
                  ? Theme.of(context).colorScheme.primary
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    ),
  );
}
