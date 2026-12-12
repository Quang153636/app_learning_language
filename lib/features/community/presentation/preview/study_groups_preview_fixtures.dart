class StudySocialPreviewItem {
  const StudySocialPreviewItem(this.name, this.detail, this.avatar, {this.id});
  final String name;
  final String detail;
  final String avatar;
  final String? id;
}

class StudyGroupsPreviewData {
  const StudyGroupsPreviewData(
    this.myGroups,
    this.friends,
    this.people,
    this.groups,
  );
  final List<StudySocialPreviewItem> myGroups, friends, people, groups;
}

abstract final class StudyGroupsPreviewFixtures {
  static const english = StudyGroupsPreviewData(
    [
      StudySocialPreviewItem(
        'IELTS Vocab Club',
        '128 thành viên · Đã tham gia',
        'IV',
      ),
      StudySocialPreviewItem(
        'Daily English Scan',
        '46 thành viên · Đã tham gia',
        'DS',
      ),
    ],
    [
      StudySocialPreviewItem(
        'Lan Anh',
        'Đang hoạt động · Chuỗi 14 ngày',
        'LA',
        id: 'lan-anh',
      ),
      StudySocialPreviewItem(
        'Hà My',
        'Hoạt động 5 phút trước',
        'HM',
        id: 'ha-my',
      ),
    ],
    [StudySocialPreviewItem('Quốc Bảo', '95 từ · Hạng Bạc', 'QB')],
    [
      StudySocialPreviewItem(
        'English Beginners',
        '245 thành viên · Giao tiếp cơ bản',
        'EB',
      ),
      StudySocialPreviewItem(
        'Speaking Practice',
        '312 thành viên · Luyện phát âm',
        'SP',
      ),
    ],
  );
  static const chinese = StudyGroupsPreviewData(
    [
      StudySocialPreviewItem(
        'HSK 1 Vocab Club',
        '86 thành viên · Đã tham gia',
        'HV',
      ),
      StudySocialPreviewItem(
        'Daily Chinese Scan',
        '34 thành viên · Đã tham gia',
        'DS',
      ),
    ],
    [
      StudySocialPreviewItem(
        'Mai Linh',
        'Đang hoạt động · Chuỗi 8 ngày',
        'ML',
        id: 'mai-linh',
      ),
      StudySocialPreviewItem(
        'Minh An',
        'Hoạt động 10 phút trước',
        'MA',
        id: 'minh-an',
      ),
    ],
    [StudySocialPreviewItem('Tuấn Anh', '38 từ · Hạng Đồng', 'TA')],
    [
      StudySocialPreviewItem(
        'Chinese Beginners',
        '168 thành viên · HSK 1 cơ bản',
        'CB',
      ),
      StudySocialPreviewItem(
        'Pinyin Practice',
        '94 thành viên · Luyện phát âm',
        'PP',
      ),
    ],
  );
}
