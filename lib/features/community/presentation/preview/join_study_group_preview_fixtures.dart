class JoinStudyGroupPreviewData {
  const JoinStudyGroupPreviewData({
    required this.code,
    required this.name,
    required this.members,
  });
  final String code;
  final String name;
  final int members;
}

abstract final class JoinStudyGroupPreviewFixtures {
  static const english = JoinStudyGroupPreviewData(
    code: 'LINGO-EN-4829',
    name: 'IELTS Vocabulary Club',
    members: 128,
  );
  static const chinese = JoinStudyGroupPreviewData(
    code: 'LINGO-ZH-4829',
    name: 'HSK 1 词汇学习群',
    members: 86,
  );
}
