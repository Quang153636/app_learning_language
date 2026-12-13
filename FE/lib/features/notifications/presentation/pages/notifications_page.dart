import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/notifications/presentation/preview/notification_preview_fixtures.dart';
import 'package:app_learning_language/features/notifications/presentation/preview/notification_preview_read_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class NotificationsPage extends ConsumerStatefulWidget {
  const NotificationsPage({
    super.key,
    required this.languageCode,
    required this.onBack,
  });

  final String languageCode;
  final VoidCallback onBack;

  @override
  ConsumerState<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends ConsumerState<NotificationsPage> {
  int filter = 0;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final items = NotificationPreviewFixtures.forLanguage(widget.languageCode);
    ref.watch(notificationPreviewReadStateProvider);
    final readState = ref.read(notificationPreviewReadStateProvider.notifier);
    final visible = items
        ?.where(
          (item) => switch (filter) {
            1 => readState.isUnread(widget.languageCode, item),
            2 => item.kind == NotificationKind.review,
            3 => item.kind == NotificationKind.community,
            _ => true,
          },
        )
        .toList();
    final scheme = Theme.of(context).colorScheme;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 22;
    final markAllButton = TextButton(
      onPressed: items == null
          ? null
          : () => readState.markAllRead(widget.languageCode),
      child: Text(
        strings.notificationMarkAllRead,
        style: AppTypography.caption,
      ),
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: widget.onBack,
          tooltip: strings.notificationBack,
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(strings.homeNotifications, style: AppTypography.cardTitle),
        actions: largeText ? null : [markAllButton],
      ),
      body: SafeArea(
        child: items == null
            ? Center(child: Text(strings.notificationInvalidLanguage))
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (largeText)
                      Align(
                        alignment: Alignment.centerRight,
                        child: markAllButton,
                      ),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final (index, label) in [
                            strings.notificationAll,
                            strings.notificationUnread(
                              readState.unreadCount(widget.languageCode),
                            ),
                            strings.notificationReview,
                            strings.notificationCommunity,
                          ].indexed)
                            Padding(
                              padding: const EdgeInsets.only(
                                right: AppSpacing.xxs,
                              ),
                              child: ChoiceChip(
                                label: Text(label),
                                selected: filter == index,
                                selectedColor: scheme.primary,
                                checkmarkColor: scheme.onPrimary,
                                labelStyle: AppTypography.label.copyWith(
                                  color: filter == index
                                      ? scheme.onPrimary
                                      : scheme.onSurface,
                                ),
                                shape: const StadiumBorder(),
                                onSelected: (_) =>
                                    setState(() => filter = index),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    if (visible!.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Center(child: Text(strings.notificationEmpty)),
                      ),
                    for (final today in [true, false])
                      if (visible.any((item) => item.today == today)) ...[
                        Text(
                          today
                              ? strings.notificationToday
                              : strings.notificationEarlier,
                          style: AppTypography.label.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        for (final item in visible.where(
                          (item) => item.today == today,
                        )) ...[
                          _NotificationCard(
                            item: item,
                            languageCode: widget.languageCode,
                            unread: readState.isUnread(
                              widget.languageCode,
                              item,
                            ),
                            onTap: () => readState.markRead(
                              widget.languageCode,
                              item.id,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                      ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({
    required this.item,
    required this.languageCode,
    required this.unread,
    required this.onTap,
  });
  final NotificationPreviewItem item;
  final String languageCode;
  final bool unread;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strings = AppLocalizations.of(context);
    void pending() => ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(strings.communityPending)));
    return Material(
      color: scheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(
          color: unread ? scheme.primary : scheme.outlineVariant,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.card),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: switch (item.illustration) {
                  NotificationIllustration.review => scheme.primaryContainer,
                  NotificationIllustration.person =>
                    item.friendRequest
                        ? AppColors.warningBackground
                        : scheme.surfaceContainerHigh,
                  NotificationIllustration.league =>
                    AppColors.warningBackground,
                  NotificationIllustration.group => AppColors.infoBackground,
                },
                child: item.avatarInitials != null
                    ? Text(
                        item.avatarInitials!,
                        style: AppTypography.label.copyWith(
                          color: item.friendRequest
                              ? AppColors.warningForeground
                              : scheme.onSurface,
                        ),
                      )
                    : Icon(
                        switch (item.illustration) {
                          NotificationIllustration.review =>
                            Icons.style_outlined,
                          NotificationIllustration.person =>
                            Icons.person_outline,
                          NotificationIllustration.league =>
                            Icons.emoji_events_outlined,
                          NotificationIllustration.group =>
                            Icons.groups_outlined,
                        },
                        color: switch (item.illustration) {
                          NotificationIllustration.review =>
                            scheme.onPrimaryContainer,
                          NotificationIllustration.person => scheme.onSurface,
                          NotificationIllustration.league =>
                            AppColors.warningForeground,
                          NotificationIllustration.group =>
                            AppColors.infoForeground,
                        },
                      ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (item.badge != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.xxs,
                        ),
                        decoration: BoxDecoration(
                          color: languageCode == 'ZH'
                              ? AppColors.infoBackground
                              : scheme.primaryContainer,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                        child: Text(
                          item.badge!,
                          style: AppTypography.caption.copyWith(
                            color: languageCode == 'ZH'
                                ? AppColors.infoForeground
                                : scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                    Text(item.title, style: AppTypography.bodyStrong),
                    Text(
                      item.detail,
                      style: AppTypography.caption.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (item.friendRequest) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Wrap(
                        spacing: AppSpacing.xxs,
                        runSpacing: AppSpacing.xxs,
                        children: [
                          FilledButton(
                            onPressed: pending,
                            child: Text(strings.notificationAccept),
                          ),
                          OutlinedButton(
                            onPressed: pending,
                            child: Text(strings.notificationDecline),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              if (unread) ...[
                const SizedBox(width: AppSpacing.xxs),
                Semantics(
                  container: true,
                  label: strings.notificationUnreadStatus,
                  child: ExcludeSemantics(
                    child: Icon(Icons.circle, size: 8, color: scheme.primary),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
