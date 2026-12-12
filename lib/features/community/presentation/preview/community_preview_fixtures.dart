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
  });
  final String id, author, title, body;
  final String metadata;
  final int likes, comments;
  final String? image;
  final bool liked, bookmarked;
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
}
