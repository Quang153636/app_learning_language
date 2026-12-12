import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:app_learning_language/features/community/presentation/preview/create_post_preview_fixtures.dart';
import 'package:material_ui/material_ui.dart';

class CreatePostPage extends StatefulWidget {
  const CreatePostPage({
    super.key,
    required this.languageCode,
    required this.onClose,
  });
  final String languageCode;
  final VoidCallback onClose;
  @override
  State<CreatePostPage> createState() => _CreatePostPageState();
}

class _CreatePostPageState extends State<CreatePostPage> {
  int topic = 0;
  int attachmentCount = 1;
  void submitPreview() {
    final s = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(s.communityPending)));
  }

  final title = TextEditingController();
  final content = TextEditingController();
  @override
  void initState() {
    super.initState();
    title.text = widget.languageCode == 'ZH'
        ? CreatePostPreviewFixtures.chineseTitle
        : CreatePostPreviewFixtures.englishTitle;
    content.text = widget.languageCode == 'ZH'
        ? CreatePostPreviewFixtures.chineseContent
        : CreatePostPreviewFixtures.englishContent;
  }

  @override
  void dispose() {
    title.dispose();
    content.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = AppLocalizations.of(context);
    final zh = widget.languageCode == 'ZH';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact =
                      constraints.maxWidth < 350 ||
                      MediaQuery.textScalerOf(context).scale(1) > 1.4;
                  final controls = <Widget>[
                    IconButton(
                      tooltip: s.createPostClose,
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                    ),
                    Expanded(
                      child: Text(
                        s.createPostTitle,
                        textAlign: TextAlign.center,
                        style: AppTypography.cardTitle,
                      ),
                    ),
                    ElevatedButton(
                      onPressed: submitPreview,
                      child: Text(s.communityCreate),
                    ),
                  ];
                  if (compact) {
                    return Column(
                      children: [
                        Row(children: controls.take(2).toList()),
                        Align(
                          alignment: Alignment.centerRight,
                          child: controls.last,
                        ),
                      ],
                    );
                  }
                  return Row(children: controls);
                },
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: zh
                            ? AppColors.infoBackground
                            : AppColors.primarySoft,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Text(
                        '${s.createPostDestination} ${zh ? s.communityChinese : s.communityEnglish} · ${widget.languageCode}',
                        style: AppTypography.label.copyWith(
                          color: zh
                              ? AppColors.infoForeground
                              : AppColors.onPrimarySoft,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(s.createPostTopic, style: AppTypography.label),
                    Wrap(
                      spacing: AppSpacing.xs,
                      children: [
                        for (final entry in [
                          s.createPostTopicMemory,
                          s.createPostTopicPronunciation,
                          s.createPostTopicVocabulary,
                        ].indexed)
                          ChoiceChip(
                            label: Text(entry.$2),
                            selected: topic == entry.$1,
                            selectedColor: AppColors.primary,
                            showCheckmark: false,
                            labelStyle: AppTypography.label.copyWith(
                              color: topic == entry.$1
                                  ? AppColors.onPrimary
                                  : Theme.of(context).colorScheme.onSurface,
                            ),
                            onSelected: (_) => setState(() => topic = entry.$1),
                          ),
                      ],
                    ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              key: const ValueKey('post-title'),
                              controller: title,
                              decoration: InputDecoration(
                                labelText: s.createPostFieldTitle,
                              ),
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            TextFormField(
                              key: const ValueKey('post-content'),
                              controller: content,
                              decoration: InputDecoration(
                                labelText: s.createPostFieldContent,
                              ),
                              minLines: 4,
                              maxLines: null,
                              keyboardType: TextInputType.multiline,
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    s.createPostAttachmentCount(
                                      attachmentCount,
                                    ),
                                    style: AppTypography.label,
                                  ),
                                ),
                                if (attachmentCount > 0)
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => attachmentCount--),
                                    child: Text(s.createPostRemoveImage),
                                  ),
                              ],
                            ),
                            if (attachmentCount > 0)
                              ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: AspectRatio(
                                  aspectRatio: 16 / 9,
                                  child: Image.asset(
                                    CreatePostPreviewFixtures.imageAsset,
                                    fit: BoxFit.cover,
                                    semanticLabel: s.createPostImageSemantics,
                                  ),
                                ),
                              ),
                            if (attachmentCount > 1) ...[
                              const SizedBox(height: AppSpacing.xs),
                              Wrap(
                                spacing: AppSpacing.xs,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  for (
                                    var index = 1;
                                    index < attachmentCount;
                                    index++
                                  )
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.asset(
                                        CreatePostPreviewFixtures.imageAsset,
                                        width: 72,
                                        height: 72,
                                        fit: BoxFit.cover,
                                        semanticLabel:
                                            '${s.createPostImageSemantics} ${index + 1}',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            const SizedBox(height: AppSpacing.sm),
                            Row(
                              children: [
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: attachmentCount < 4
                                        ? () =>
                                              setState(() => attachmentCount++)
                                        : null,
                                    icon: const Icon(
                                      Icons.add_photo_alternate_outlined,
                                    ),
                                    label: Text(s.createPostAddImage),
                                  ),
                                ),
                                const SizedBox(width: AppSpacing.xs),
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: submitPreview,
                                    icon: const Icon(Icons.camera_alt_outlined),
                                    label: Text(s.createPostTakePhoto),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: submitPreview,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(s.createPostSubmit),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
