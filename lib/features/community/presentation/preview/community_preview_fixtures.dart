class CommunityPostPreview {
  const CommunityPostPreview(
    this.id,
    this.author,
    this.title,
    this.body,
    this.likes,
    this.comments, {
    required this.metadata,
    this.image,
    this.liked = false,
    this.bookmarked = false,
    this.detailBody,
  });
  final String id, author, title, body;
  final String metadata;
  final int likes, comments;
  final String? image;
  final bool liked, bookmarked;
  final String? detailBody;
}

class CommunityCommentPreview {
  const CommunityCommentPreview(
    this.id,
    this.author,
    this.body,
    this.time,
    this.likes,
  );
  final String id, author, body, time;
  final int likes;
}

abstract final class CommunityPreviewFixtures {
  static const english = [
    CommunityPostPreview(
      'en-tip',
      'Lan Anh',
      'Mẹo ghi nhớ 15 từ vựng đồ dùng bàn học mỗi sáng',
      'Mình quét trực tiếp các vật trên bàn bằng AI Camera rồi viết lại flashcard kèm ví dụ ngắn. Nhớ lâu hơn hẳn học vẹt!',
      48,
      6,
      metadata: '2 giờ trước · Mẹo ghi nhớ từ vựng',
      image: 'assets/images/camera_preview_temporary.png',
      liked: true,
      detailBody: 'Mỗi sáng ngồi vào bàn mình hay dùng AI Camera của LingoLens quét 3–6 đồ vật xung quanh (cup, notebook, lamp, keyboard) rồi lưu vào bộ sưu tập. Ôn lại bằng flashcard vào buổi tối giúp mình nhớ cực kỳ tự nhiên!',
    ),
    CommunityPostPreview(
      'en-desk',
      'Tuấn Anh',
      'Bộ từ vựng góc làm việc (Cup, Laptop, Notebook)',
      'Chụp một tấm bàn học là AI nhận diện ra luôn 4 từ mới kèm phát âm chuẩn. Mọi người thử quét góc học tập của mình xem!',
      24,
      3,
      metadata: '5 giờ trước · Chia sẻ bộ từ vựng',
      bookmarked: true,
    ),
  ];
  static const chinese = [
    CommunityPostPreview(
      'zh-tip',
      'Mai Linh',
      'Ghi nhớ 杯子 và 笔记本 bằng hình ảnh',
      'Mình viết Pinyin bên cạnh đồ vật quen thuộc: 杯子 · bēizi, 笔记本 · bǐjìběn. Mỗi ngày cùng ôn lại một chút nhé!',
      32,
      4,
      metadata: '1 giờ trước · Mẹo học Hán tự',
      image: 'assets/images/camera_preview_temporary.png',
    ),
    CommunityPostPreview(
      'zh-desk',
      'Minh An',
      'Góc học tiếng Trung: 桌子 và 电脑',
      'Chia sẻ cách ghi nhớ từ vựng về góc học tập bằng câu ví dụ ngắn và hình ảnh.',
      18,
      2,
      metadata: '3 giờ trước · Chia sẻ bộ từ vựng',
      bookmarked: true,
    ),
  ];

  static const comments = <String, List<CommunityCommentPreview>>{
    'en-tip': [
      CommunityCommentPreview(
        'en-1',
        'Minh',
        'Mình cũng áp dụng cách này với bộ từ vựng nhà bếp, rất hiệu quả luôn!',
        '1 giờ trước',
        5,
      ),
      CommunityCommentPreview(
        'en-2',
        'Tuấn Anh',
        'Cảm ơn Lan Anh đã chia sẻ, mình vừa lưu bài để tối ôn theo!',
        '40 phút trước',
        2,
      ),
    ],
    'zh-tip': [
      CommunityCommentPreview(
        'zh-1',
        'An',
        'Mình cũng ôn 杯子 bằng hình ảnh mỗi sáng.',
        '1 giờ trước',
        3,
      ),
      CommunityCommentPreview(
        'zh-2',
        'Linh',
        'Cách ghi Pinyin cạnh đồ vật rất dễ nhớ!',
        '30 phút trước',
        1,
      ),
    ],
    'en-desk': [
      CommunityCommentPreview(
        'en-3',
        'Minh',
        'Góc học tập này rất dễ áp dụng!',
        '1 giờ trước',
        1,
      ),
    ],
    'zh-desk': [
      CommunityCommentPreview(
        'zh-3',
        'An',
        'Cảm ơn bạn đã chia sẻ từ vựng!',
        '1 giờ trước',
        1,
      ),
    ],
  };
}
