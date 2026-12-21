import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../l10n/app_localizations.dart';

import '../../../../core/design_system/tokens/app_spacing.dart';
import '../../../../core/design_system/tokens/app_typography.dart';
import '../../../../core/networking/backend_api_client.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../learning_environment/presentation/pages/local_learning_pages.dart';
import '../../domain/library_repository.dart';
import '../../domain/saved_vocabulary_edit.dart';
import '../library_providers.dart';
import '../library_error_message.dart';
import 'local_library_page.dart';

class SavedVocabularyEditDialog extends StatefulWidget {
  const SavedVocabularyEditDialog({super.key, required this.detail});
  final VocabularyDetail detail;

  @override
  State<SavedVocabularyEditDialog> createState() =>
      _SavedVocabularyEditDialogState();
}

class _SavedVocabularyEditDialogState extends State<SavedVocabularyEditDialog> {
  late final TextEditingController _term = TextEditingController(
    text: widget.detail.item.term,
  );
  late final TextEditingController _meaning = TextEditingController(
    text: widget.detail.item.meaningVi,
  );
  late final TextEditingController _example = TextEditingController(
    text: widget.detail.item.exampleTarget,
  );
  late final TextEditingController _exampleVi = TextEditingController(
    text: widget.detail.item.exampleVi,
  );
  bool _invalid = false;

  @override
  void dispose() {
    _term.dispose();
    _meaning.dispose();
    _example.dispose();
    _exampleVi.dispose();
    super.dispose();
  }

  void _save() {
    try {
      final changes = buildSavedVocabularyEdit(
        currentTerm: widget.detail.item.term ?? '',
        currentMeaningVi: widget.detail.item.meaningVi ?? '',
        currentExampleTarget: widget.detail.item.exampleTarget ?? '',
        currentExampleVi: widget.detail.item.exampleVi ?? '',
        term: _term.text,
        meaningVi: _meaning.text,
        exampleTarget: _example.text,
        exampleVi: _exampleVi.text,
      );
      Navigator.pop(context, changes);
    } on InvalidSavedVocabularyEdit {
      setState(() => _invalid = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(strings.vocabularyEdit),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const ValueKey('saved-edit-term'),
              controller: _term,
              maxLength: 200,
              decoration: InputDecoration(labelText: strings.savedEditTerm),
            ),
            TextField(
              controller: _meaning,
              maxLength: 1000,
              decoration: InputDecoration(labelText: strings.savedEditMeaning),
            ),
            TextField(
              controller: _example,
              maxLength: 1000,
              decoration: InputDecoration(labelText: strings.savedEditExample),
            ),
            TextField(
              controller: _exampleVi,
              maxLength: 1000,
              decoration: InputDecoration(
                labelText: strings.savedEditExampleVi,
              ),
            ),
            if (_invalid) Text(strings.savedEditInvalid),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(strings.savedEditCancel),
        ),
        TextButton(onPressed: _save, child: Text(strings.localLibrarySave)),
      ],
    );
  }
}

class LocalVocabularyDetailContent extends StatelessWidget {
  const LocalVocabularyDetailContent({
    super.key,
    required this.detail,
    required this.collections,
    required this.busy,
    required this.onEdit,
    this.onDelete,
    required this.onAdd,
    required this.onRemove,
  });
  final VocabularyDetail detail;
  final List<LibraryCollection> collections;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback? onDelete;
  final ValueChanged<LibraryCollection> onAdd, onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(detail.item.term ?? '', style: AppTypography.cardTitle),
        TextButton.icon(
          onPressed: busy ? null : onEdit,
          icon: const Icon(Icons.edit_outlined),
          label: Text(strings.vocabularyEdit),
        ),
        if (onDelete != null)
          TextButton.icon(
            onPressed: busy ? null : onDelete,
            icon: const Icon(Icons.delete_outline),
            label: Text(strings.localDeleteVocabulary),
          ),
        if (detail.item.readingText?.isNotEmpty == true)
          Text(detail.item.readingText!, style: AppTypography.caption),
        const SizedBox(height: AppSpacing.sm),
        Text(detail.item.meaningVi ?? '', style: AppTypography.bodyStrong),
        const SizedBox(height: AppSpacing.sm),
        Text(detail.item.exampleTarget ?? '', style: AppTypography.body),
        Text(detail.item.exampleVi ?? '', style: AppTypography.caption),
        const SizedBox(height: AppSpacing.md),
        Text(strings.libraryCollections, style: AppTypography.cardTitle),
        if (collections.isEmpty) Text(strings.localVocabularyNoCollections),
        for (final group in collections)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(group.name, style: AppTypography.label),
                  Wrap(
                    spacing: AppSpacing.xs,
                    children: [
                      TextButton(
                        onPressed: busy ? null : () => onAdd(group),
                        child: Text(strings.localVocabularyAddCollection),
                      ),
                      TextButton(
                        onPressed: busy ? null : () => onRemove(group),
                        child: Text(strings.localVocabularyRemoveCollection),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class LocalVocabularyDetailPage extends ConsumerStatefulWidget {
  const LocalVocabularyDetailPage({super.key, required this.itemId});
  final String itemId;
  @override
  ConsumerState<LocalVocabularyDetailPage> createState() =>
      _LocalVocabularyDetailPageState();
}

class _LocalVocabularyDetailPageState
    extends ConsumerState<LocalVocabularyDetailPage> {
  bool busy = false;
  String? errorText;

  bool _current(LibraryScope scope) {
    final session = ref.read(authSessionControllerProvider).session;
    final current = ref.read(learningScopeControllerProvider);
    return mounted &&
        session?.accountId == scope.accountId &&
        session?.sessionId == scope.sessionId &&
        current.active?.id == scope.environmentId &&
        current.contextVersion == scope.contextVersion &&
        ref
            .read(authSessionControllerProvider)
            .canAccessLearningAt(ref.read(authClockProvider)());
  }

  Future<void> _edit(LibraryScope scope, VocabularyDetail detail) async {
    if (busy || !_current(scope)) return;
    final changes = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (_) => SavedVocabularyEditDialog(detail: detail),
    );
    if (changes == null || !_current(scope)) return;
    setState(() {
      busy = true;
      errorText = null;
    });
    try {
      final updated = await ref
          .read(libraryRepositoryProvider)
          .edit(widget.itemId, scope.contextVersion, detail.etag, changes);
      if (!_current(scope)) return;
      if (updated.item.id != widget.itemId ||
          updated.item.environmentId != scope.environmentId) {
        throw const LibraryContractException();
      }
      ref.invalidate(libraryPageProvider);
      ref.invalidate(libraryDetailProvider);
      unawaited(
        ref.read(learningScopeControllerProvider.notifier).refreshProgress(),
      );
    } catch (error) {
      if (!_current(scope)) return;
      if (error is BackendApiException &&
          error.kind == BackendFailureKind.unauthenticated) {
        await ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: scope.accountId,
              sessionId: scope.sessionId,
            );
      } else {
        setState(
          () => errorText = libraryMutationErrorMessage(
            error,
            AppLocalizations.of(context),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _delete(LibraryScope scope, VocabularyDetail detail) async {
    if (busy || !_current(scope)) return;
    final strings = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.localDeleteVocabulary),
        content: Text(strings.localDeleteVocabularyConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(strings.localChooseCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(strings.localDeleteConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !_current(scope)) return;
    setState(() {
      busy = true;
      errorText = null;
    });
    try {
      await ref
          .read(libraryDeletionRepositoryProvider)
          .deleteVocabulary(
            itemId: widget.itemId,
            contextVersion: scope.contextVersion,
            etag: detail.etag,
          );
      if (!_current(scope)) return;
      ref.invalidate(libraryDetailProvider);
      ref.invalidate(libraryPageProvider);
      ref.invalidate(libraryCollectionsProvider);
      unawaited(
        ref.read(learningScopeControllerProvider.notifier).refreshProgress(),
      );
      if (mounted) context.pop();
    } catch (error) {
      if (!_current(scope)) return;
      ref.invalidate(libraryDetailProvider((scope, widget.itemId)));
      if (error is BackendApiException &&
          error.kind == BackendFailureKind.unauthenticated) {
        await ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: scope.accountId,
              sessionId: scope.sessionId,
            );
      } else {
        setState(
          () => errorText = libraryMutationErrorMessage(
            error,
            AppLocalizations.of(context),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _membership(
    LibraryScope scope,
    LibraryCollection group, {
    required bool add,
  }) async {
    if (busy || !_current(scope)) return;
    setState(() {
      busy = true;
      errorText = null;
    });
    try {
      final repo = ref.read(libraryRepositoryProvider);
      if (add) {
        await repo.addMembership(
          scope.environmentId,
          scope.contextVersion,
          group.id,
          widget.itemId,
          group.version,
        );
      } else {
        await repo.removeMembership(
          group.id,
          widget.itemId,
          scope.contextVersion,
          group.etag,
        );
      }
      if (!_current(scope)) return;
      ref.invalidate(libraryCollectionsProvider(scope));
      // All Library list filters can contain the changed item.
      ref.invalidate(libraryRepositoryProvider);
      setState(() => errorText = null);
    } catch (error) {
      if (!_current(scope)) return;
      if (error is BackendApiException &&
          error.kind == BackendFailureKind.unauthenticated) {
        await ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: scope.accountId,
              sessionId: scope.sessionId,
            );
      } else {
        setState(
          () => errorText = libraryMutationErrorMessage(
            error,
            AppLocalizations.of(context),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = currentLibraryScope(ref);
    if (scope == null) return const LocalLearningGatePage();
    final strings = AppLocalizations.of(context);
    final detail = ref.watch(libraryDetailProvider((scope, widget.itemId)));
    final groups = ref.watch(libraryCollectionsProvider(scope));
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.localVocabularyDetailTitle),
        leading: IconButton(
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back),
          tooltip: strings.vocabularyBack,
        ),
      ),
      body: switch ((detail, groups)) {
        (AsyncData(value: final item), AsyncData(value: final collections)) =>
          Column(
            children: [
              if (errorText != null)
                Card(
                  child: ListTile(
                    title: Text(errorText!),
                    trailing: TextButton(
                      onPressed: () {
                        ref.invalidate(
                          libraryDetailProvider((scope, widget.itemId)),
                        );
                        ref.invalidate(libraryCollectionsProvider(scope));
                        setState(() => errorText = null);
                      },
                      child: Text(strings.localLearningRetry),
                    ),
                  ),
                ),
              Expanded(
                child: LocalVocabularyDetailContent(
                  detail: item,
                  collections: collections,
                  busy: busy,
                  onEdit: () => _edit(scope, item),
                  onDelete: () => _delete(scope, item),
                  onAdd: (group) => _membership(scope, group, add: true),
                  onRemove: (group) => _membership(scope, group, add: false),
                ),
              ),
            ],
          ),
        (AsyncError(), _) || (_, AsyncError()) => Center(
          child: TextButton(
            onPressed: () {
              ref.invalidate(libraryDetailProvider((scope, widget.itemId)));
              ref.invalidate(libraryCollectionsProvider(scope));
            },
            child: Text(
              '${strings.localLibraryLoadError}. ${strings.localLearningRetry}',
            ),
          ),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}
