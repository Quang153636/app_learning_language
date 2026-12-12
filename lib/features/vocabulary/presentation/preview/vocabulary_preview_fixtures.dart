import 'package:material_ui/material_ui.dart';

class VocabularyPreviewData {
  const VocabularyPreviewData({
    required this.languageCode,
    required this.objectId,
    required this.word,
    required this.pronunciation,
    required this.meaningVi,
    required this.partOfSpeech,
    required this.confidence,
    required this.example,
    required this.exampleTranslation,
    required this.imageAlignment,
    required this.imageScale,
  });

  final String languageCode;
  final String objectId;
  final String word;
  final String pronunciation;
  final String meaningVi;
  final String partOfSpeech;
  final int confidence;
  final String example;
  final String exampleTranslation;
  final Alignment imageAlignment;
  final double imageScale;
}

abstract final class VocabularyPreviewFixtures {
  static const imageAsset = 'assets/images/camera_preview_temporary.png';

  static List<VocabularyPreviewData> forLanguage(String languageCode) =>
      switch (languageCode.toUpperCase()) {
        'EN' => const [cupEnglish, laptopEnglish, notebookEnglish],
        'ZH' => const [cupChinese, laptopChinese, notebookChinese],
        _ => const [],
      };

  static const cupEnglish = VocabularyPreviewData(
    languageCode: 'EN',
    objectId: 'cup',
    word: 'Cup',
    pronunciation: '/kʌp/',
    meaningVi: 'Cái cốc',
    partOfSpeech: 'Noun',
    confidence: 96,
    example: 'This is a cup.',
    exampleTranslation: 'Đây là một cái cốc.',
    imageAlignment: Alignment(-.56, .41),
    imageScale: 2.6,
  );

  static const laptopEnglish = VocabularyPreviewData(
    languageCode: 'EN',
    objectId: 'laptop',
    word: 'Laptop',
    pronunciation: '/ˈlæp.tɑːp/',
    meaningVi: 'Máy tính xách tay',
    partOfSpeech: 'Noun',
    confidence: 94,
    example: 'I use my laptop every day.',
    exampleTranslation: 'Tôi dùng máy tính xách tay mỗi ngày.',
    imageAlignment: Alignment(.29, -.45),
    imageScale: 1.3,
  );

  static const notebookEnglish = VocabularyPreviewData(
    languageCode: 'EN',
    objectId: 'notebook',
    word: 'Notebook',
    pronunciation: '/ˈnoʊt.bʊk/',
    meaningVi: 'Quyển vở',
    partOfSpeech: 'Noun',
    confidence: 89,
    example: 'My notebook is on the desk.',
    exampleTranslation: 'Quyển vở của tôi ở trên bàn.',
    imageAlignment: Alignment(.45, .51),
    imageScale: 2,
  );

  static const cupChinese = VocabularyPreviewData(
    languageCode: 'ZH',
    objectId: 'cup',
    word: '杯子',
    pronunciation: 'bēizi',
    meaningVi: 'Cái cốc',
    partOfSpeech: '名词',
    confidence: 96,
    example: '这是一个杯子。',
    exampleTranslation: 'Đây là một cái cốc.',
    imageAlignment: Alignment(-.56, .41),
    imageScale: 2.6,
  );

  static const laptopChinese = VocabularyPreviewData(
    languageCode: 'ZH',
    objectId: 'laptop',
    word: '笔记本电脑',
    pronunciation: 'bǐjìběn diànnǎo',
    meaningVi: 'Máy tính xách tay',
    partOfSpeech: '名词',
    confidence: 94,
    example: '我的笔记本电脑在桌子上。',
    exampleTranslation: 'Máy tính xách tay của tôi ở trên bàn.',
    imageAlignment: Alignment(.29, -.45),
    imageScale: 1.3,
  );

  static const notebookChinese = VocabularyPreviewData(
    languageCode: 'ZH',
    objectId: 'notebook',
    word: '笔记本',
    pronunciation: 'bǐjìběn',
    meaningVi: 'Quyển vở',
    partOfSpeech: '名词',
    confidence: 89,
    example: '这是我的笔记本。',
    exampleTranslation: 'Đây là quyển vở của tôi.',
    imageAlignment: Alignment(.45, .51),
    imageScale: 2,
  );

  static VocabularyPreviewData? find(String languageCode, String objectId) {
    if (languageCode == 'EN') {
      return switch (objectId) {
        'cup' => cupEnglish,
        'laptop' => laptopEnglish,
        'notebook' => notebookEnglish,
        _ => null,
      };
    }
    if (languageCode == 'ZH') {
      return switch (objectId) {
        'cup' => cupChinese,
        'laptop' => laptopChinese,
        'notebook' => notebookChinese,
        _ => null,
      };
    }
    return null;
  }
}
