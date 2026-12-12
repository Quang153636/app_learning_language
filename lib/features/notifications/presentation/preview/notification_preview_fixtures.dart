enum NotificationKind { review, community }

enum NotificationIllustration { review, person, league, group }

class NotificationPreviewItem {
  const NotificationPreviewItem({
    required this.id,
    required this.kind,
    required this.title,
    required this.detail,
    required this.today,
    required this.initiallyUnread,
    required this.illustration,
    this.badge,
    this.friendRequest = false,
    this.avatarInitials,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String detail;
  final bool today;
  final bool initiallyUnread;
  final NotificationIllustration illustration;
  final String? badge;
  final bool friendRequest;
  final String? avatarInitials;
}

abstract final class NotificationPreviewFixtures {
  static const english = <NotificationPreviewItem>[
    NotificationPreviewItem(
      id: 'review-today',
      kind: NotificationKind.review,
      title: 'Đến giờ ôn 12 từ vựng Tiếng Anh hôm nay',
      detail: '15 phút trước · Nhắc nhở lặp lại ngắt quãng',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.review,
      badge: 'EN',
    ),
    NotificationPreviewItem(
      id: 'post-reaction',
      kind: NotificationKind.community,
      title: 'Lan Anh đã thả tim và bình luận bài viết của bạn',
      detail: '1 giờ trước · “Mẹo ghi nhớ 15 từ vựng...”',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.person,
      avatarInitials: 'LA',
      badge: 'Cộng đồng EN',
    ),
    NotificationPreviewItem(
      id: 'friend-request',
      kind: NotificationKind.community,
      title: 'Quốc Bảo muốn kết bạn cùng học Tiếng Anh',
      detail: '2 giờ trước · Cùng học Tiếng Anh',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.person,
      avatarInitials: 'QB',
      badge: 'EN',
      friendRequest: true,
    ),
    NotificationPreviewItem(
      id: 'league',
      kind: NotificationKind.community,
      title: 'Bạn đang giữ hạng #2 Giải đấu Tiếng Anh',
      detail: 'Hôm qua · Còn 270 XP để lên hạng Vàng',
      today: false,
      initiallyUnread: false,
      illustration: NotificationIllustration.league,
    ),
    NotificationPreviewItem(
      id: 'group',
      kind: NotificationKind.community,
      title: 'IELTS Vocab Club vừa mở thử thách 10 từ/ngày',
      detail: '2 ngày trước · Nhóm học Tiếng Anh',
      today: false,
      initiallyUnread: false,
      illustration: NotificationIllustration.group,
    ),
  ];

  static const chinese = <NotificationPreviewItem>[
    NotificationPreviewItem(
      id: 'review-today',
      kind: NotificationKind.review,
      title: 'Đến giờ ôn 5 từ vựng Tiếng Trung hôm nay',
      detail: '15 phút trước · Nhắc nhở ôn chữ Hán',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.review,
      badge: 'ZH',
    ),
    NotificationPreviewItem(
      id: 'post-reaction',
      kind: NotificationKind.community,
      title: 'Hà My đã bình luận bài viết Tiếng Trung của bạn',
      detail: '1 giờ trước · Cộng đồng Tiếng Trung',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.person,
      avatarInitials: 'HM',
      badge: 'Cộng đồng ZH',
    ),
    NotificationPreviewItem(
      id: 'friend-request',
      kind: NotificationKind.community,
      title: 'Minh Anh muốn kết bạn cùng học Tiếng Trung',
      detail: '2 giờ trước · Cùng học Tiếng Trung',
      today: true,
      initiallyUnread: true,
      illustration: NotificationIllustration.person,
      avatarInitials: 'MA',
      badge: 'ZH',
      friendRequest: true,
    ),
    NotificationPreviewItem(
      id: 'league',
      kind: NotificationKind.community,
      title: 'Bạn đang giữ hạng #6 Giải đấu Tiếng Trung',
      detail: 'Hôm qua · Cùng thi đua Hán ngữ',
      today: false,
      initiallyUnread: false,
      illustration: NotificationIllustration.league,
    ),
    NotificationPreviewItem(
      id: 'group',
      kind: NotificationKind.community,
      title: 'Nhóm HSK 1 vừa mở thử thách 5 từ/ngày',
      detail: '2 ngày trước · Nhóm học Tiếng Trung',
      today: false,
      initiallyUnread: false,
      illustration: NotificationIllustration.group,
    ),
  ];

  static List<NotificationPreviewItem>? forLanguage(String code) =>
      switch (code) {
        'EN' => english,
        'ZH' => chinese,
        _ => null,
      };
}
