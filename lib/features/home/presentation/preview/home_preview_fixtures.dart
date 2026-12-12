enum HomeLanguageVariant { english, chinese }

class HomePreviewData {
  const HomePreviewData({
    required this.variant,
    required this.displayName,
    required this.languageName,
    required this.languageCode,
    required this.streakDays,
    required this.xpText,
    required this.rankName,
    required this.wordsLearnedToday,
    required this.dailyGoalWords,
    required this.wordsLearnedTotal,
    required this.wordsToReview,
    required this.reviewObjectId,
    required this.reviewTerm,
    required this.reviewPronunciation,
    required this.reviewDescription,
    required this.leaguePosition,
    required this.leagueSummary,
    required this.xpToNextRank,
    required this.nextRankName,
    required this.communityMemberCount,
    required this.communityTitle,
    required this.communityDescription,
  });

  final HomeLanguageVariant variant;
  final String displayName;
  final String languageName;
  final String languageCode;
  final int streakDays;
  final String xpText;
  final String rankName;
  final int wordsLearnedToday;
  final int dailyGoalWords;
  final int wordsLearnedTotal;
  final int wordsToReview;
  final String reviewObjectId;
  final String? reviewTerm;
  final String? reviewPronunciation;
  final String? reviewDescription;
  final int leaguePosition;
  final String? leagueSummary;
  final int? xpToNextRank;
  final String? nextRankName;
  final int communityMemberCount;
  final String communityTitle;
  final String communityDescription;
}

abstract final class HomePreviewFixtures {
  static HomePreviewData english({int dailyGoalWords = 10}) => HomePreviewData(
    variant: HomeLanguageVariant.english,
    displayName: 'Minh',
    languageName: 'Tiếng Anh',
    languageCode: 'EN',
    streakDays: 7,
    xpText: '2,180',
    rankName: 'Bạc',
    wordsLearnedToday: 7,
    dailyGoalWords: dailyGoalWords,
    wordsLearnedTotal: 142,
    wordsToReview: 12,
    reviewObjectId: 'cup',
    reviewTerm: null,
    reviewPronunciation: null,
    reviewDescription: null,
    leaguePosition: 2,
    leagueSummary: null,
    xpToNextRank: 270,
    nextRankName: 'Vàng',
    communityMemberCount: 128,
    communityTitle: 'IELTS Vocab Club',
    communityDescription: 'Nhóm Tiếng Anh của bạn',
  );

  static HomePreviewData chinese({int dailyGoalWords = 10}) => HomePreviewData(
    variant: HomeLanguageVariant.chinese,
    displayName: 'Minh',
    languageName: 'Tiếng Trung',
    languageCode: 'ZH',
    streakDays: 3,
    xpText: '640',
    rankName: 'Đồng',
    wordsLearnedToday: 4,
    dailyGoalWords: dailyGoalWords,
    wordsLearnedTotal: 38,
    wordsToReview: 5,
    reviewObjectId: 'cup',
    reviewTerm: '杯子',
    reviewPronunciation: 'bēizi',
    reviewDescription: 'Cái cốc · Ôn tập HSK 1',
    leaguePosition: 6,
    leagueSummary: 'Thi đua Tiếng Trung tuần',
    xpToNextRank: null,
    nextRankName: null,
    communityMemberCount: 94,
    communityTitle: 'Học tiếng Trung HSK 1',
    communityDescription: 'Nhóm Tiếng Trung của bạn',
  );
}
