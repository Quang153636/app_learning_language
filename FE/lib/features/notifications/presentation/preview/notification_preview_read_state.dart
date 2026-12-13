import 'package:app_learning_language/features/notifications/presentation/preview/notification_preview_fixtures.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class NotificationPreviewReadState extends Notifier<Map<String, Set<String>>> {
  @override
  Map<String, Set<String>> build() => const {};

  bool isUnread(String languageCode, NotificationPreviewItem item) =>
      item.initiallyUnread &&
      !(state[languageCode]?.contains(item.id) ?? false);

  int unreadCount(String languageCode) =>
      NotificationPreviewFixtures.forLanguage(languageCode)
          ?.where((item) => isUnread(languageCode, item))
          .length ??
      0;

  void markRead(String languageCode, String id) {
    state = {
      ...state,
      languageCode: {...?state[languageCode], id},
    };
  }

  void markAllRead(String languageCode) {
    final items = NotificationPreviewFixtures.forLanguage(languageCode);
    if (items == null) return;
    state = {
      ...state,
      languageCode: {...?state[languageCode], ...items.map((item) => item.id)},
    };
  }
}

final notificationPreviewReadStateProvider =
    NotifierProvider<NotificationPreviewReadState, Map<String, Set<String>>>(
      NotificationPreviewReadState.new,
    );
