class ProfilePreviewFixture {
  const ProfilePreviewFixture({
    required this.name,
    required this.handle,
    required this.joined,
    required this.bio,
    required this.totalWords,
    required this.totalXp,
    required this.achievements,
  });
  final String name, handle, joined, bio;
  final int totalWords, achievements;
  final String totalXp;
}

abstract final class ProfilePreviewFixtures {
  static const global = ProfilePreviewFixture(
    name: 'Nguyễn Minh',
    handle: '@minh.nguyen',
    joined: 'Tham gia 09/2026',
    bio: 'Sinh viên Bách Khoa · Học từ vựng qua ảnh mỗi ngày',
    totalWords: 180,
    totalXp: '2,820',
    achievements: 6,
  );
}
