class CreateStudyGroupPreviewData {
  const CreateStudyGroupPreviewData(this.name, this.goal, this.inviteCode);
  final String name;
  final String goal;
  final String inviteCode;
}

abstract final class CreateStudyGroupPreviewFixtures {
  static const english = CreateStudyGroupPreviewData(
    'Nhóm Ôn Từ Vựng Giao Tiếp EN',
    'Cùng nhau quét 5 đồ vật mỗi ngày và thi đua flashcard Tiếng Anh vào 20:00 mỗi tối.',
    'LINGO-EN-4829',
  );
  static const chinese = CreateStudyGroupPreviewData(
    'Nhóm Ôn Từ Vựng Giao Tiếp ZH',
    'Cùng nhau học từ vựng Tiếng Trung mỗi ngày.',
    'LINGO-ZH-4829',
  );
}
