import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/community/presentation/preview/study_friend_chat_preview_fixtures.dart';
import 'package:app_learning_language/features/community/presentation/preview/study_groups_preview_fixtures.dart';
import 'package:app_learning_language/features/vocabulary/presentation/preview/vocabulary_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class StudyFriendChatPage extends StatefulWidget {
  const StudyFriendChatPage({
    super.key,
    required this.languageCode,
    required this.friendId,
    required this.onBack,
  });
  final String languageCode;
  final String friendId;
  final VoidCallback onBack;

  @override
  State<StudyFriendChatPage> createState() => _StudyFriendChatPageState();
}

class _StudyFriendChatPageState extends State<StudyFriendChatPage> {
  final draft = TextEditingController();

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  void pending() {
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).communityPending)),
      );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final chat = StudyFriendChatPreviewFixtures.find(
      widget.languageCode,
      widget.friendId,
    );
    final friends = switch (widget.languageCode) {
      'EN' => StudyGroupsPreviewFixtures.english.friends,
      'ZH' => StudyGroupsPreviewFixtures.chinese.friends,
      _ => <StudySocialPreviewItem>[],
    };
    StudySocialPreviewItem? friend;
    for (final item in friends) {
      if (item.id == widget.friendId) friend = item;
    }
    VocabularyPreviewData? vocabulary;
    if (chat != null) {
      for (final item in VocabularyPreviewFixtures.forLanguage(
        widget.languageCode,
      )) {
        if (item.objectId == chat.objectId) vocabulary = item;
      }
    }
    final valid = chat != null && friend != null && vocabulary != null;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Theme.of(context).colorScheme.surface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.xs,
              ),
              child: Row(
                children: [
                  IconButton(
                    tooltip: s.studyChatBack,
                    onPressed: widget.onBack,
                    icon: const Icon(Icons.arrow_back),
                  ),
                  if (valid) ...[
                    CircleAvatar(
                      backgroundColor: widget.languageCode == 'ZH'
                          ? AppColors.infoBackground
                          : AppColors.primarySoft,
                      child: Text(
                        friend.avatar,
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
                          Text(friend.name, style: AppTypography.bodyStrong),
                          Text(
                            s.studyChatStatus(widget.languageCode),
                            style: AppTypography.caption.copyWith(
                              color:
                                  Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? Theme.of(context).colorScheme.secondary
                                  : AppColors.infoForeground,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Chip(
                      label: Text(
                        widget.languageCode,
                        style: AppTypography.label.copyWith(
                          color: widget.languageCode == 'ZH'
                              ? AppColors.infoForeground
                              : AppColors.onPrimarySoft,
                        ),
                      ),
                      backgroundColor: widget.languageCode == 'ZH'
                          ? AppColors.infoBackground
                          : AppColors.primarySoft,
                    ),
                  ],
                ],
              ),
            ),
            if (!valid)
              Expanded(
                child: Center(
                  child: Text(s.studyChatInvalid, style: AppTypography.body),
                ),
              )
            else
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: Column(
                    children: [
                      Center(child: Chip(label: Text(s.studyChatToday))),
                      const SizedBox(height: AppSpacing.sm),
                      for (final message in chat.messages) ...[
                        Align(
                          alignment: message.isOwn
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: MediaQuery.sizeOf(context).width * .78,
                            ),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: message.isOwn
                                    ? AppColors.primary
                                    : Theme.of(context).brightness ==
                                          Brightness.dark
                                    ? Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerLow
                                    : AppColors.surface,
                                border: message.isOwn
                                    ? null
                                    : Border.all(color: AppColors.border),
                                borderRadius: BorderRadius.circular(
                                  AppRadius.card,
                                ),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(AppSpacing.sm),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      message.text,
                                      style: AppTypography.body.copyWith(
                                        color: message.isOwn
                                            ? AppColors.onPrimary
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSurface,
                                      ),
                                    ),
                                    Text(
                                      message.time,
                                      style: AppTypography.caption.copyWith(
                                        color: message.isOwn
                                            ? AppColors.onPrimary
                                            : Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                      ],
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: MediaQuery.sizeOf(context).width * .72,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.sm),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.studyChatSharedVocabulary,
                                    style: AppTypography.label.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .primary,
                                    ),
                                  ),
                                  Text(
                                    '${vocabulary.word} · ${vocabulary.meaningVi}',
                                    style: AppTypography.cardTitle,
                                  ),
                                  Text(
                                    vocabulary.pronunciation,
                                    style: AppTypography.caption,
                                  ),
                                  Text(
                                    '"${vocabulary.example}"',
                                    style: AppTypography.caption,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (valid)
              Container(
                color: Theme.of(context).colorScheme.surface,
                padding: const EdgeInsets.all(AppSpacing.xs),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: s.studyChatAttach,
                      onPressed: pending,
                      icon: const Icon(Icons.attach_file),
                    ),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('chat-draft'),
                        controller: draft,
                        minLines: 1,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: s.studyChatHint(friend.name),
                        ),
                      ),
                    ),
                    IconButton.filled(
                      tooltip: s.studyChatSend,
                      onPressed: pending,
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
