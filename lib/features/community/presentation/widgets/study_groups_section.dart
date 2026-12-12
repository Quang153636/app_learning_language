import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/study_groups_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class StudyGroupsSection extends StatefulWidget {
  const StudyGroupsSection({
    super.key,
    required this.languageCode,
    required this.onCreateGroup,
    required this.onJoinGroup,
    required this.onMessageFriend,
    required this.onPending,
  });
  final String languageCode;
  final VoidCallback onCreateGroup;
  final VoidCallback onJoinGroup;
  final ValueChanged<String> onMessageFriend;
  final VoidCallback onPending;

  @override
  State<StudyGroupsSection> createState() => _StudyGroupsSectionState();
}

class _StudyGroupsSectionState extends State<StudyGroupsSection> {
  String query = '';

  List<StudySocialPreviewItem> matching(List<StudySocialPreviewItem> items) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return items;
    return items
        .where(
          (item) =>
              '${item.name} ${item.detail}'.toLowerCase().contains(needle),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final data = widget.languageCode == 'ZH'
        ? StudyGroupsPreviewFixtures.chinese
        : StudyGroupsPreviewFixtures.english;
    final myGroups = matching(data.myGroups);
    final friends = matching(data.friends);
    final people = matching(data.people);
    final groups = matching(data.groups);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('study-groups-search'),
          onChanged: (value) => setState(() => query = value),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: s.studyGroupsSearch(
              widget.languageCode == 'ZH' ? s.homeChinese : s.homeEnglish,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            FilledButton.icon(
              onPressed: widget.onCreateGroup,
              icon: const Icon(Icons.group_add_outlined),
              label: Text(s.studyGroupsCreate),
            ),
            OutlinedButton.icon(
              onPressed: widget.onJoinGroup,
              icon: const Icon(Icons.qr_code_scanner),
              label: Text(s.studyGroupsQr),
            ),
          ],
        ),
        _section(
          s.studyGroupsMyGroups,
          s.studyGroupsCount(data.myGroups.length),
          myGroups,
          s.studyGroupsJoined,
          s,
        ),
        _section(s.studyGroupsFriends, null, friends, s.studyGroupsMessage, s),
        _section(s.studyGroupsPeople, null, people, s.studyGroupsAddFriend, s),
        _section(s.studyGroupsSuggested, null, groups, s.studyGroupsJoin, s),
        if (myGroups.isEmpty &&
            friends.isEmpty &&
            people.isEmpty &&
            groups.isEmpty)
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(s.studyGroupsEmpty, style: AppTypography.body),
          ),
      ],
    );
  }

  Widget _section(
    String title,
    String? note,
    List<StudySocialPreviewItem> items,
    String action,
    AppLocalizations s,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(title, style: AppTypography.bodyStrong),
            if (note != null) Text(note, style: AppTypography.caption),
          ],
        ),
        for (final item in items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.cardCompact),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact =
                      constraints.maxWidth < 310 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.4;
                  final info = Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: widget.languageCode == 'ZH'
                            ? AppColors.infoBackground
                            : AppColors.primarySoft,
                        child: Text(
                          item.avatar,
                          style: AppTypography.label.copyWith(
                            color: widget.languageCode == 'ZH'
                                ? AppColors.infoForeground
                                : AppColors.onPrimarySoft,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.name, style: AppTypography.bodyStrong),
                            Text(item.detail, style: AppTypography.caption),
                          ],
                        ),
                      ),
                    ],
                  );
                  final button = action == s.studyGroupsJoined
                      ? Chip(
                          label: Text(
                            action,
                            style: AppTypography.label.copyWith(
                              color: AppColors.successForeground,
                            ),
                          ),
                          backgroundColor: AppColors.successBackground,
                        )
                      : FilledButton(
                          onPressed:
                              action == s.studyGroupsMessage && item.id != null
                              ? () => widget.onMessageFriend(item.id!)
                              : widget.onPending,
                          style: FilledButton.styleFrom(
                            backgroundColor: action == s.studyGroupsMessage
                                ? AppColors.primarySoft
                                : action == s.studyGroupsJoin
                                ? AppColors.progressFill
                                : AppColors.primary,
                            foregroundColor: action == s.studyGroupsMessage
                                ? AppColors.onPrimarySoft
                                : AppColors.onPrimary,
                          ),
                          child: Text(action),
                        );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [info, button],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: AppSpacing.xs),
                      button,
                    ],
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
