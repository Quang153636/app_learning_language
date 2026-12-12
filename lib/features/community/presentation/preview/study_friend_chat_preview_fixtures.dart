class StudyChatMessagePreview {
  const StudyChatMessagePreview(this.text, this.time, {this.isOwn = false});
  final String text;
  final String time;
  final bool isOwn;
}

class StudyFriendChatPreview {
  const StudyFriendChatPreview(this.friendId, this.messages, this.objectId);
  final String friendId;
  final List<StudyChatMessagePreview> messages;
  final String objectId;
}

abstract final class StudyFriendChatPreviewFixtures {
  static const english = [
    StudyFriendChatPreview('lan-anh', [
      StudyChatMessagePreview(
        'Chào Minh! Tối nay 8h mình cùng ôn bộ từ vựng IELTS Vocab Club nhé?',
        '19:42',
      ),
      StudyChatMessagePreview(
        'Okela Lan Anh! Mình vừa quét thêm được 5 từ mới trên bàn học bằng AI Camera.',
        '19:45',
        isOwn: true,
      ),
    ], 'cup'),
    StudyFriendChatPreview('ha-my', [
      StudyChatMessagePreview('Hôm nay mình cùng luyện phát âm nhé?', '18:20'),
      StudyChatMessagePreview(
        'Mình sẽ ôn lại từ mới tối nay.',
        '18:22',
        isOwn: true,
      ),
    ], 'notebook'),
  ];
  static const chinese = [
    StudyFriendChatPreview('mai-linh', [
      StudyChatMessagePreview(
        'Chào Minh! Cùng ôn từ vựng Tiếng Trung tối nay nhé?',
        '19:42',
      ),
      StudyChatMessagePreview(
        'Được nhé! Mình vừa học thêm 杯子.',
        '19:45',
        isOwn: true,
      ),
    ], 'cup'),
    StudyFriendChatPreview('minh-an', [
      StudyChatMessagePreview('Hôm nay bạn có luyện Pinyin không?', '18:20'),
      StudyChatMessagePreview(
        'Mình sẽ luyện thêm tối nay.',
        '18:22',
        isOwn: true,
      ),
    ], 'notebook'),
  ];

  static StudyFriendChatPreview? find(String language, String friendId) {
    final conversations = switch (language) {
      'EN' => english,
      'ZH' => chinese,
      _ => <StudyFriendChatPreview>[],
    };
    for (final conversation in conversations) {
      if (conversation.friendId == friendId) return conversation;
    }
    return null;
  }
}
