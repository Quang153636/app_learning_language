import 'package:app_learning_language/features/notifications/presentation/preview/notification_preview_read_state.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class NotificationBell extends ConsumerWidget {
  const NotificationBell({
    super.key,
    required this.languageCode,
    required this.onPressed,
  });

  final String languageCode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(notificationPreviewReadStateProvider);
    final hasUnread =
        ref
            .read(notificationPreviewReadStateProvider.notifier)
            .unreadCount(languageCode) >
        0;
    final strings = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: hasUnread
          ? strings.homeNotificationsUnread
          : strings.homeNotifications,
      child: SizedBox(
        width: 48,
        height: 48,
        child: IconButton(
          onPressed: onPressed,
          tooltip: strings.homeNotifications,
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_none_rounded, size: 23),
              if (hasUnread)
                Positioned(
                  right: -1,
                  top: 0,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.error,
                      shape: BoxShape.circle,
                    ),
                    child: const SizedBox(width: 8, height: 8),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
