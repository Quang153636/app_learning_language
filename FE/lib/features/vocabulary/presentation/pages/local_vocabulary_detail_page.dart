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
import '../library_providers.dart';
import '../library_error_message.dart';
import 'local_library_page.dart';

class LocalVocabularyDetailContent extends StatelessWidget {
  const LocalVocabularyDetailContent({
    super.key,
    required this.detail,
    required this.collections,
    required this.busy,
    required this.onAdd,
    required this.onRemove,
  });
  final VocabularyDetail detail;
  final List<LibraryCollection> collections;
  final bool busy;
  final ValueChanged<LibraryCollection> onAdd, onRemove;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(detail.item.term ?? '', style: AppTypography.cardTitle),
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
