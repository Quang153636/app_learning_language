import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/home/presentation/preview/home_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class HomeHeader extends StatelessWidget {
  const HomeHeader({
    super.key,
    required this.data,
    required this.strings,
    required this.isChinese,
    required this.onLanguageTap,
    required this.onNotificationsTap,
  });

  final HomePreviewData data;
  final AppLocalizations strings;
  final bool isChinese;
  final VoidCallback onLanguageTap;
  final VoidCallback onNotificationsTap;

  @override
  Widget build(BuildContext context) {
    final chipColor = isChinese
        ? AppColors.infoBackground
        : AppColors.primarySoft;
    final chipText = isChinese
        ? AppColors.infoForeground
        : AppColors.onPrimarySoft;

    final avatar = Semantics(
      image: true,
      label: strings.homeAvatarSemantics(data.displayName),
      child: CircleAvatar(
        radius: 17,
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHigh,
        child: Icon(
          Icons.person_rounded,
          size: 22,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
    final greeting = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          strings.homeGreeting(data.displayName),
          style: AppTypography.bodyStrong.copyWith(height: 1.2),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          strings.homeEnvironment(data.languageName),
          style: AppTypography.caption.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
    final languageChip = Semantics(
      button: true,
      label: strings.homeEnvironment(data.languageName),
      hint: strings.homeSwitchLanguageHint,
      child: Material(
        color: chipColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: InkWell(
          onTap: onLanguageTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    '${data.languageCode} ${data.languageName}',
                    style: AppTypography.caption.copyWith(
                      color: chipText,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: AppSpacing.xxs),
                Icon(Icons.keyboard_arrow_down, size: 16, color: chipText),
              ],
            ),
          ),
        ),
      ),
    );
    final notifications = Semantics(
      button: true,
      label: strings.homeNotificationsUnread,
      child: SizedBox(
        width: 40,
        height: 48,
        child: IconButton(
          onPressed: onNotificationsTap,
          tooltip: strings.homeNotifications,
          icon: const Stack(
            clipBehavior: Clip.none,
            children: [
              Icon(Icons.notifications_none_rounded, size: 23),
              Positioned(
                right: -1,
                top: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.errorForeground,
                    shape: BoxShape.circle,
                  ),
                  child: SizedBox(width: 8, height: 8),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 300 ||
            MediaQuery.textScalerOf(context).scale(14) > 18) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  avatar,
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(child: greeting),
                  notifications,
                ],
              ),
              Align(alignment: Alignment.centerRight, child: languageChip),
            ],
          );
        }

        return Row(
          children: [
            avatar,
            const SizedBox(width: AppSpacing.xs),
            Expanded(child: greeting),
            const SizedBox(width: AppSpacing.xxs),
            languageChip,
            const SizedBox(width: AppSpacing.xxs),
            notifications,
          ],
        );
      },
    );
  }
}

class LearningMetrics extends StatelessWidget {
  const LearningMetrics({super.key, required this.data, required this.strings});

  final HomePreviewData data;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.xs;
        final width = (constraints.maxWidth - gap * 2) / 3;
        return Wrap(
          spacing: gap,
          children: [
            SizedBox(
              width: width,
              child: MetricCard(
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.streak,
                value: strings.homeStreakDays(data.streakDays),
                label: strings.homeStreakLabel,
              ),
            ),
            SizedBox(
              width: width,
              child: MetricCard(
                icon: Icons.bolt_rounded,
                iconColor: AppColors.xp,
                value: data.xpText,
                label: strings.homeXpLabel(data.languageName),
              ),
            ),
            SizedBox(
              width: width,
              child: MetricCard(
                icon: Icons.emoji_events_rounded,
                iconColor: AppColors.rank,
                value: strings.homeRankName(data.rankName),
                label: strings.homeLeagueLabel(data.languageCode),
              ),
            ),
          ],
        );
      },
    );
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xxs,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor, size: 16),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              value,
              textAlign: TextAlign.center,
              style: AppTypography.bodyStrong,
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.caption.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CameraHero extends StatelessWidget {
  const CameraHero({
    super.key,
    required this.data,
    required this.strings,
    required this.isChinese,
    required this.onTap,
  });

  final HomePreviewData data;
  final AppLocalizations strings;
  final bool isChinese;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isChinese ? AppColors.progressFill : AppColors.primary;
    final iconSurface = isChinese
        ? AppColors.infoBackground
        : AppColors.primarySoft;
    final iconForeground = isChinese
        ? AppColors.infoForeground
        : AppColors.onPrimarySoft;
    final title = isChinese
        ? strings.homeHeroChineseTitle
        : strings.homeHeroEnglishTitle;
    final description = isChinese
        ? strings.homeHeroChineseDescription
        : strings.homeHeroEnglishDescription;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.hero),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Flexible(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                      vertical: AppSpacing.xxs,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.auto_awesome_rounded,
                          color: AppColors.primary,
                          size: 14,
                        ),
                        const SizedBox(width: AppSpacing.xxs),
                        Flexible(
                          child: Text(
                            strings.homeCameraBadge(data.languageCode),
                            style: AppTypography.label.copyWith(
                              color: AppColors.onPrimarySoft,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const Spacer(),
              SizedBox(
                width: 44,
                height: 44,
                child: IconButton.filledTonal(
                  onPressed: onTap,
                  tooltip: strings.homeCameraAction,
                  style: IconButton.styleFrom(
                    backgroundColor: iconSurface,
                    foregroundColor: iconForeground,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.control),
                    ),
                  ),
                  icon: const Icon(Icons.camera_alt_outlined, size: 22),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            title,
            style: AppTypography.cardTitle.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: AppSpacing.xxs),
          Text(
            description,
            style: AppTypography.caption.copyWith(color: AppColors.onPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
          SizedBox(
            height: AppSpacing.controlMinHeight,
            child: FilledButton.icon(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                textStyle: AppTypography.button,
              ),
              icon: const Icon(Icons.center_focus_weak_rounded, size: 18),
              label: Text(strings.homeCameraAction),
            ),
          ),
        ],
      ),
    );
  }
}

class DailyGoalCard extends StatelessWidget {
  const DailyGoalCard({super.key, required this.data, required this.strings});

  final HomePreviewData data;
  final AppLocalizations strings;

  @override
  Widget build(BuildContext context) {
    final goal = data.dailyGoalWords;
    final progress = goal > 0
        ? (data.wordsLearnedToday / goal).clamp(0.0, 1.0)
        : 0.0;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.homeDailyGoalTitle,
                    style: AppTypography.bodyStrong,
                  ),
                ),
                Text(
                  strings.homeGoalProgress(data.wordsLearnedToday, goal),
                  style: AppTypography.label.copyWith(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? Theme.of(context).colorScheme.secondary
                        : AppColors.infoForeground,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Semantics(
              key: const ValueKey('daily-goal-progress'),
              label: strings.homeGoalProgressSemantics(
                data.wordsLearnedToday,
                goal,
              ),
              child: ExcludeSemantics(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: LinearProgressIndicator(value: progress, minHeight: 8),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                Expanded(
                  child: GoalSummary(
                    label: strings.homeLearnedLabel,
                    value: data.wordsLearnedTotal,
                    warning: false,
                  ),
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: GoalSummary(
                    label: strings.homeReviewDueLabel,
                    value: data.wordsToReview,
                    warning: true,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class GoalSummary extends StatelessWidget {
  const GoalSummary({
    super.key,
    required this.label,
    required this.value,
    required this.warning,
  });

  final String label;
  final int value;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: warning
            ? AppColors.warningBackground
            : Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppRadius.control),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.xxs,
        children: [
          Text(
            label,
            style: AppTypography.caption.copyWith(
              color: warning
                  ? AppColors.warningForeground
                  : Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            '$value từ',
            style: AppTypography.label.copyWith(
              color: warning
                  ? AppColors.warningForeground
                  : Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.data,
    required this.strings,
    required this.isChinese,
    required this.onTap,
  });

  final HomePreviewData data;
  final AppLocalizations strings;
  final bool isChinese;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final actionColor = isChinese ? AppColors.primary : AppColors.progressFill;
    final hasTerm = data.reviewTerm != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Row(
          children: [
            if (hasTerm)
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: Text(
                  data.reviewTerm!,
                  style: AppTypography.cardTitle.copyWith(
                    color: AppColors.onPrimarySoft,
                  ),
                ),
              )
            else
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.infoBackground,
                  borderRadius: BorderRadius.circular(AppRadius.control),
                ),
                child: const Icon(
                  Icons.style_outlined,
                  color: AppColors.infoForeground,
                  size: 20,
                ),
              ),
            const SizedBox(width: AppSpacing.xs),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasTerm)
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: data.reviewTerm,
                            style: AppTypography.bodyStrong,
                          ),
                          if (data.reviewPronunciation != null)
                            TextSpan(
                              text: ' · ${data.reviewPronunciation}',
                              style: AppTypography.caption,
                            ),
                        ],
                      ),
                    )
                  else
                    Text(
                      strings.homeFlashcardReviewTitle,
                      style: AppTypography.bodyStrong,
                    ),
                  Text(
                    data.reviewDescription ??
                        strings.homeFlashcardReviewDescription(
                          data.wordsToReview,
                        ),
                    style: AppTypography.caption.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            SizedBox(
              height: AppSpacing.controlMinHeight,
              child: FilledButton(
                onPressed: onTap,
                style: FilledButton.styleFrom(
                  backgroundColor: actionColor,
                  foregroundColor: AppColors.onPrimary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                  ),
                  textStyle: AppTypography.label,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.control),
                  ),
                ),
                child: Text(strings.homeReviewAction),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CommunityCards extends StatelessWidget {
  const CommunityCards({
    super.key,
    required this.data,
    required this.strings,
    required this.onLeagueTap,
    required this.onCommunityTap,
  });

  final HomePreviewData data;
  final AppLocalizations strings;
  final VoidCallback onLeagueTap;
  final VoidCallback onCommunityTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.xs;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            SizedBox(
              width: width,
              child: CommunityCard(
                onTap: onLeagueTap,
                icon: Icons.workspace_premium_outlined,
                iconColor: AppColors.streak,
                topLabel:
                    '#${data.leaguePosition} ${strings.homeLeaderboardShort}',
                title: strings.homeLeagueLabel(data.languageCode),
                detail:
                    data.leagueSummary ??
                    strings.homeLeagueProgress(
                      data.xpToNextRank ?? 0,
                      data.nextRankName ?? '',
                    ),
              ),
            ),
            SizedBox(
              width: width,
              child: CommunityCard(
                onTap: onCommunityTap,
                icon: Icons.groups_2_outlined,
                iconColor: AppColors.primary,
                topLabel: strings.homeCommunityMembers(
                  data.communityMemberCount,
                ),
                title: data.communityTitle,
                detail: data.communityDescription,
              ),
            ),
          ],
        );
      },
    );
  }
}

class CommunityCard extends StatelessWidget {
  const CommunityCard({
    super.key,
    required this.onTap,
    required this.icon,
    required this.iconColor,
    required this.topLabel,
    required this.title,
    required this.detail,
  });

  final VoidCallback onTap;
  final IconData icon;
  final Color iconColor;
  final String topLabel;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor, size: 16),
                  const Spacer(),
                  Flexible(
                    child: Text(
                      topLabel,
                      textAlign: TextAlign.end,
                      style: AppTypography.caption.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                title,
                style: AppTypography.label.copyWith(
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
              Text(
                detail,
                style: AppTypography.caption.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomeBottomNavigation extends StatelessWidget {
  const HomeBottomNavigation({
    super.key,
    required this.strings,
    required this.onCameraTap,
    required this.onLearningTap,
    required this.onCommunityTap,
    required this.onProfileTap,
  });

  final AppLocalizations strings;
  final VoidCallback onCameraTap;
  final VoidCallback onLearningTap;
  final VoidCallback onCommunityTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final scaledCaption = MediaQuery.textScalerOf(context).scale(12);
    final navigationHeight = (scaledCaption * 6 + 32).clamp(68.0, 200.0);
    final largeText = scaledCaption >= 18;
    final homeItem = Expanded(
      child: HomeNavItem(
        icon: Icons.home_rounded,
        label: strings.homeTabHome,
        selected: true,
      ),
    );
    final learningItem = Expanded(
      child: HomeNavItem(
        icon: Icons.menu_book_outlined,
        label: strings.homeTabLearning,
        onTap: onLearningTap,
      ),
    );
    final communityItem = Expanded(
      child: HomeNavItem(
        icon: Icons.forum_outlined,
        label: strings.homeTabCommunity,
        onTap: onCommunityTap,
      ),
    );
    final profileItem = Expanded(
      child: HomeNavItem(
        icon: Icons.person_outline_rounded,
        label: strings.homeTabProfile,
        onTap: onProfileTap,
      ),
    );
    final cameraAction = SizedBox(
      width: 52,
      height: 52,
      child: FloatingActionButton(
        heroTag: 'home-preview-camera',
        onPressed: onCameraTap,
        elevation: 2,
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        tooltip: strings.homeCameraAction,
        child: const Icon(Icons.camera_alt_outlined, size: 23),
      ),
    );

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: largeText
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: navigationHeight,
                      child: Row(
                        children: [
                          homeItem,
                          learningItem,
                          communityItem,
                          profileItem,
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    cameraAction,
                  ],
                ),
              )
            : SizedBox(
                height: navigationHeight,
                child: Row(
                  children: [
                    homeItem,
                    learningItem,
                    SizedBox(width: 56, child: Center(child: cameraAction)),
                    communityItem,
                    profileItem,
                  ],
                ),
              ),
      ),
    );
  }
}

class HomeNavItem extends StatelessWidget {
  const HomeNavItem({
    super.key,
    required this.icon,
    required this.label,
    this.selected = false,
    this.onTap,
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
      button: !selected,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: double.infinity,
          height: double.infinity,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
