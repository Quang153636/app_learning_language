import 'package:app_learning_language/core/design_system/tokens/app_colors.dart';
import 'package:app_learning_language/core/design_system/tokens/app_radius.dart';
import 'package:app_learning_language/core/design_system/tokens/app_spacing.dart';
import 'package:app_learning_language/core/design_system/tokens/app_typography.dart';
import 'package:app_learning_language/features/camera/presentation/preview/camera_preview_fixtures.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class AiCameraPage extends StatefulWidget {
  const AiCameraPage({
    super.key,
    required this.languageCode,
    required this.onClose,
  });

  final String languageCode;
  final VoidCallback onClose;

  @override
  State<AiCameraPage> createState() => _AiCameraPageState();
}

class _AiCameraPageState extends State<AiCameraPage> {
  String _selectedObjectId = 'cup';
  bool _flashEnabled = false;

  bool get _isChinese => widget.languageCode == 'ZH';

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final language = _isChinese ? strings.homeChinese : strings.homeEnglish;
    final detections = _isChinese
        ? CameraPreviewFixtures.chinese
        : CameraPreviewFixtures.english;

    return Scaffold(
      body: Semantics(
        container: true,
        namesRoute: true,
        label: strings.cameraRouteSemantics(language),
        child: SafeArea(
          child: Column(
            children: [
              _CameraHeader(
                languageCode: widget.languageCode,
                language: language,
                onClose: widget.onClose,
                flashEnabled: _flashEnabled,
                onFlashTap: () => setState(() {
                  _flashEnabled = !_flashEnabled;
                }),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    AppSpacing.sm,
                    AppSpacing.md,
                    AppSpacing.sm,
                  ),
                  child: Column(
                    children: [
                      _DetectionPhoto(
                        detections: detections,
                        selectedObjectId: _selectedObjectId,
                        onSelect: _selectObject,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      _DetectionSummary(
                        strings: strings,
                        detections: detections,
                        selectedObjectId: _selectedObjectId,
                        onSelect: _selectObject,
                      ),
                    ],
                  ),
                ),
              ),
              _CameraActions(
                strings: strings,
                onRetake: () => _selectObject('cup'),
                onCreateVocabulary: () =>
                    _showPending(context, strings.cameraVocabularyPending),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _selectObject(String objectId) {
    setState(() => _selectedObjectId = objectId);
  }

  void _showPending(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

class _CameraHeader extends StatelessWidget {
  const _CameraHeader({
    required this.languageCode,
    required this.language,
    required this.onClose,
    required this.flashEnabled,
    required this.onFlashTap,
  });

  final String languageCode;
  final String language;
  final VoidCallback onClose;
  final bool flashEnabled;
  final VoidCallback onFlashTap;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final isChinese = languageCode == 'ZH';
    final closeButton = IconButton(
      tooltip: strings.cameraClose,
      onPressed: onClose,
      icon: const Icon(Icons.close_rounded),
    );
    final languageBadge = DecoratedBox(
      decoration: BoxDecoration(
        color: isChinese ? AppColors.infoBackground : AppColors.primarySoft,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xxs,
        ),
        child: Text(
          '$languageCode $language',
          style: AppTypography.label.copyWith(
            color: isChinese
                ? AppColors.infoForeground
                : AppColors.onPrimarySoft,
          ),
        ),
      ),
    );
    final flashButton = IconButton(
      tooltip: flashEnabled ? strings.cameraFlashOn : strings.cameraFlashOff,
      onPressed: onFlashTap,
      icon: Icon(
        flashEnabled ? Icons.flash_on_rounded : Icons.flash_off_rounded,
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 340 ||
            MediaQuery.textScalerOf(context).scale(1) > 1.4;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: stacked
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [closeButton, flashButton],
                    ),
                    languageBadge,
                    const SizedBox(height: AppSpacing.xs),
                  ],
                )
              : SizedBox(
                  height: 56,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [closeButton, languageBadge, flashButton],
                  ),
                ),
        );
      },
    );
  }
}

class _DetectionPhoto extends StatelessWidget {
  const _DetectionPhoto({
    required this.detections,
    required this.selectedObjectId,
    required this.onSelect,
  });

  final List<CameraDetectionPreview> detections;
  final String selectedObjectId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 3 / 4,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.hero),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              CameraPreviewFixtures.imageAsset,
              fit: BoxFit.cover,
              semanticLabel: AppLocalizations.of(context).cameraPreviewImage,
            ),
            for (final detection in detections)
              _DetectionBox(
                detection: detection,
                selected: detection.id == selectedObjectId,
                onTap: () => onSelect(detection.id),
              ),
          ],
        ),
      ),
    );
  }
}

class _DetectionBox extends StatelessWidget {
  const _DetectionBox({
    required this.detection,
    required this.selected,
    required this.onTap,
  });

  final CameraDetectionPreview detection;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final left = detection.left;
    final top = detection.top;
    return Positioned.fill(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              Positioned(
                left: constraints.maxWidth * left,
                top: constraints.maxHeight * top,
                width: constraints.maxWidth * detection.width,
                height: constraints.maxHeight * detection.height,
                child: Semantics(
                  key: ValueKey('camera-object-box-${detection.id}'),
                  button: true,
                  selected: selected,
                  label: AppLocalizations.of(context).cameraObjectSemantics(
                    detection.label,
                    detection.confidence,
                  ),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTap,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: selected ? AppColors.primary : Colors.white,
                          width: selected ? 2 : 1.5,
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.control),
                      ),
                      child: Align(
                        alignment: Alignment.topCenter,
                        child: Transform.translate(
                          offset: const Offset(0, -13),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.xs,
                              vertical: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primary
                                  : AppColors.surface,
                              borderRadius: BorderRadius.circular(
                                AppRadius.pill,
                              ),
                            ),
                            child: Text(
                              '${detection.label} · ${detection.confidence}%',
                              style: AppTypography.caption.copyWith(
                                color: selected
                                    ? AppColors.onPrimary
                                    : AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DetectionSummary extends StatelessWidget {
  const _DetectionSummary({
    required this.strings,
    required this.detections,
    required this.selectedObjectId,
    required this.onSelect,
  });

  final AppLocalizations strings;
  final List<CameraDetectionPreview> detections;
  final String selectedObjectId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardCompact),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    strings.cameraDetectedCount(detections.length),
                    style: AppTypography.cardTitle,
                  ),
                ),
                Text(
                  strings.cameraSelectedCount(1),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              strings.cameraDetectionInstructions,
              style: AppTypography.caption,
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final detection in detections)
                  _DetectionChip(
                    detection: detection,
                    selected: detection.id == selectedObjectId,
                    onTap: () => onSelect(detection.id),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DetectionChip extends StatelessWidget {
  const _DetectionChip({
    required this.detection,
    required this.selected,
    required this.onTap,
  });

  final CameraDetectionPreview detection;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      key: ValueKey('camera-object-${detection.id}'),
      button: true,
      selected: selected,
      label: AppLocalizations.of(context)
          .cameraObjectSemantics(detection.label, detection.confidence),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.xxs,
            ),
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.surface,
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
              ),
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: Text(
              detection.label,
              style: AppTypography.caption.copyWith(
                color: selected ? AppColors.onPrimary : AppColors.textPrimary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CameraActions extends StatelessWidget {
  const _CameraActions({
    required this.strings,
    required this.onRetake,
    required this.onCreateVocabulary,
  });

  final AppLocalizations strings;
  final VoidCallback onRetake;
  final VoidCallback onCreateVocabulary;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackActions =
              constraints.maxWidth < 300 ||
              MediaQuery.textScalerOf(context).scale(1) > 1.4;
          final retake = OutlinedButton.icon(
            onPressed: onRetake,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(strings.cameraRetake),
          );
          final createVocabulary = ElevatedButton.icon(
            onPressed: onCreateVocabulary,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(strings.cameraCreateVocabulary),
          );
          if (stackActions) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                retake,
                const SizedBox(height: AppSpacing.xs),
                createVocabulary,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: retake),
              const SizedBox(width: AppSpacing.xs),
              Expanded(child: createVocabulary),
            ],
          );
        },
      ),
    );
  }
}
