import 'package:app_learning_language/core/design_system/components/app_bottom_navigation.dart';
import 'package:app_learning_language/core/design_system/components/app_environment_switch_chip.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/features/profile/presentation/preview/profile_preview_fixture.dart';
import 'package:app_learning_language/features/profile/domain/profile_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.languageCode,
    this.english,
    this.chinese,
    required this.onSwitchEnvironment,
    required this.onHome,
    required this.onLearning,
    required this.onCommunity,
    required this.onCamera,
    required this.onThemeSettings,
    this.onAccountSettings,
    required this.onNotifications,
    this.runtimeProfile,
    this.onAgeDeclaration,
    this.onLogout,
  }) : assert(runtimeProfile != null || (english != null && chinese != null));
  final String languageCode;
  final HomePreviewData? english, chinese;
  final ValueChanged<String> onSwitchEnvironment;
  final VoidCallback onHome, onLearning, onCommunity, onCamera;
  final VoidCallback onThemeSettings;
  final VoidCallback? onAccountSettings;
  final VoidCallback onNotifications;
  final PrivateProfile? runtimeProfile;
  final VoidCallback? onAgeDeclaration, onLogout;

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final p = ProfilePreviewFixtures.global;
    final runtime = runtimeProfile;
    final zh = languageCode == 'ZH';
    String languageName(String code) => switch (code) {
      'ZH' => s.homeChinese,
      'JA' => s.chooseLanguageJapanese,
      'KO' => s.chooseLanguageKorean,
      _ => s.homeEnglish,
    };
    final cards = runtime == null
        ? [
            (
              code: english!.languageCode,
              words: english!.wordsLearnedTotal,
              xp: english!.xpText,
              streak: english!.streakDays,
            ),
            (
              code: chinese!.languageCode,
              words: chinese!.wordsLearnedTotal,
              xp: chinese!.xpText,
              streak: chinese!.streakDays,
            ),
          ]
        : runtime.environments
              .map(
                (e) => (
                  code: e.language,
                  words: e.savedWords,
                  xp: '${e.xp}',
                  streak: null as int?,
                ),
              )
              .toList();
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
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final availableTitleWidth =
                            (constraints.maxWidth - 48 - AppSpacing.xxs)
                                .clamp(72.0, 240.0)
                                .toDouble();
                        final titleWidth =
                            MediaQuery.textScalerOf(context).scale(1) >= 1.5
                            ? availableTitleWidth
                            : 72.0;
                        final singleRow =
                            constraints.maxWidth >= 288 &&
                            MediaQuery.textScalerOf(context).scale(14) <= 18;
                        final compactHeader =
                            singleRow && constraints.maxWidth < 340;
                        final headerItems = <Widget>[
                          SizedBox(
                            width: singleRow ? null : titleWidth,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.profileTitle,
                                  style: AppTypography.cardTitle,
                                ),
                                Text(
                                  s.homeEnvironment(languageName(languageCode)),
                                  style: AppTypography.caption.copyWith(
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant,
                                  ),
                                  maxLines: singleRow ? 1 : null,
                                  overflow: singleRow
                                      ? TextOverflow.ellipsis
                                      : null,
                                ),
                              ],
                            ),
                          ),
                          PopupMenuButton<String>(
                            tooltip: s.librarySelectLanguage,
                            onSelected: onSwitchEnvironment,
                            itemBuilder: (_) => [
                              for (final code
                                  in runtime == null
                                      ? const ['EN', 'ZH']
                                      : runtime.environments.map(
                                          (e) => e.language,
                                        ))
                                PopupMenuItem(
                                  value: code,
                                  child: Text('$code ${languageName(code)}'),
                                ),
                            ],
                            child: SizedBox(
                              width: compactHeader ? 108 : null,
                              child: AppEnvironmentSwitchChip(
                                label:
                                    '$languageCode ${languageName(languageCode)}',
                                isChinese: zh,
                                compact: compactHeader,
                              ),
                            ),
                          ),
                        ];
                        final bell = NotificationBell(
                          languageCode: languageCode,
                          onPressed: onNotifications,
                        );
                        if (singleRow) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Expanded(child: headerItems[0]),
                              const SizedBox(width: AppSpacing.xs),
                              headerItems[1],
                              bell,
                            ],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpacing.xxs,
                                runSpacing: AppSpacing.xs,
                                children: headerItems,
                              ),
                            ),
                            bell,
                          ],
                        );
                      },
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
                                        runtime?.displayName ?? p.name,
                                        style: AppTypography.cardTitle,
                                      ),
                                      if (runtime == null) ...[
                                        Text(
                                          '${p.handle} · ${p.joined}',
                                          style: AppTypography.caption,
                                        ),
                                        Text(
                                          p.bio,
                                          style: AppTypography.caption,
                                        ),
                                      ] else
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              runtime.contactEmail,
                                              style: AppTypography.caption,
                                            ),
                                            if (runtime.pendingName != null)
                                              Text(
                                                'Tên chờ duyệt: ${runtime.pendingName!.proposedName}',
                                                style: AppTypography.caption,
                                              ),
                                          ],
                                        ),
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
                                  value:
                                      '${runtime?.totalSavedWords ?? p.totalWords}',
                                  label: s.profileTotalWords,
                                ),
                                _Metric(
                                  value: '${runtime?.totalXp ?? p.totalXp}',
                                  label: s.profileTotalXp,
                                ),
                                if (runtime == null)
                                  _Metric(
                                    value: '${p.achievements}',
                                    label: s.profileAchievements,
                                  ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            OutlinedButton.icon(
                              onPressed: runtime == null
                                  ? pending
                                  : (onAgeDeclaration ?? pending),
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
                    for (final data in cards)
                      Card(
                        child: InkWell(
                          key: ValueKey(
                            'profile-environment-${data.code.toLowerCase()}',
                          ),
                          onTap: () => onSwitchEnvironment(data.code),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Row(
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: data.code == 'ZH'
                                        ? AppColors.infoBackground
                                        : AppColors.primary,
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.control,
                                    ),
                                  ),
                                  child: Text(
                                    data.code,
                                    style: AppTypography.label.copyWith(
                                      color: data.code == 'ZH'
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
                                            languageName(data.code),
                                            style: AppTypography.bodyStrong,
                                          ),
                                          if (data.code == languageCode)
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
                                        data.streak == null
                                            ? '${data.words} ${s.profileTotalWords} · ${data.xp} ${s.profileTotalXp}'
                                            : s.profileEnvironmentSummary(
                                                data.words,
                                                data.xp,
                                                data.streak!,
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
                            onTap: onAccountSettings ?? pending,
                          ),
                          _MenuItem(
                            icon: Icons.logout,
                            label: s.profileLogout,
                            onTap: runtime == null
                                ? pending
                                : (onLogout ?? pending),
                            danger: true,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AppBottomNavigation(
              selectedTab: AppBottomTab.profile,
              onHome: onHome,
              onLearning: onLearning,
              onCamera: onCamera,
              onCommunity: onCommunity,
              onProfile: () {},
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
