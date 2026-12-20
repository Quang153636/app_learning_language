import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/networking/backend_api_client.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../learning_environment/presentation/pages/local_learning_pages.dart';
import '../../../vocabulary/presentation/library_providers.dart';
import '../../../vocabulary/presentation/pages/local_library_page.dart';
import '../../domain/study_repository.dart';
import '../study_history_flow.dart';
import 'local_study_page.dart';

class StudyHistoryContent extends StatelessWidget {
  const StudyHistoryContent({super.key, required this.entries});
  final List<StudyHistoryEntry> entries;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (entries.isEmpty) return Center(child: Text(strings.studyHistoryEmpty));
    return ListView.builder(
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final entry = entries[index];
        final date = MaterialLocalizations.of(context)
            .formatMediumDate(entry.acceptedAt.toLocal());
        final mode = entry.mode == 'QUIZ' ? strings.libraryQuiz : 'Flashcard';
        final result = entry.effectiveResult == 'POSITIVE'
            ? strings.studyHistoryPositive
            : strings.studyHistoryNegative;
        return ListTile(
          title: Text(
            entry.redacted
                ? strings.studyHistoryRedacted
                : strings.studyHistoryItem,
          ),
          subtitle: Text('$mode · $date · $result'),
          leading: Icon(
            entry.redacted ? Icons.hide_source_outlined : Icons.history,
          ),
        );
      },
    );
  }
}

class LocalStudyHistoryPage extends ConsumerStatefulWidget {
  const LocalStudyHistoryPage({super.key});

  @override
  ConsumerState<LocalStudyHistoryPage> createState() =>
      _LocalStudyHistoryPageState();
}

class _LocalStudyHistoryPageState extends ConsumerState<LocalStudyHistoryPage> {
  StudyHistoryFlow? _flow;
  LibraryScope? _origin;

  bool _stillCurrent(LibraryScope origin) {
    if (!mounted) return false;
    final auth = ref.read(authSessionControllerProvider);
    final learning = ref.read(learningScopeControllerProvider);
    return auth.canAccessLearningAt(ref.read(authClockProvider)()) &&
        auth.session?.accountId == origin.accountId &&
        auth.session?.sessionId == origin.sessionId &&
        learning.phase == LearningPhase.ready &&
        learning.active?.id == origin.environmentId &&
        learning.contextVersion == origin.contextVersion;
  }

  void _onChanged() {
    final origin = _origin;
    final error = _flow?.value.error;
    if (origin == null || !_stillCurrent(origin)) return;
    if (error is BackendApiException &&
        error.kind == BackendFailureKind.unauthenticated) {
      unawaited(
        ref
            .read(authSessionControllerProvider.notifier)
            .invalidateProtectedSession(
              accountId: origin.accountId,
              sessionId: origin.sessionId,
            ),
      );
    }
  }

  @override
  void dispose() {
    _flow?.removeListener(_onChanged);
    _flow?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scope = currentLibraryScope(ref);
    if (scope == null) return const LocalLearningGatePage();
    if (_origin != null && _origin != scope) {
      return const LocalLearningGatePage();
    }
    if (_flow == null) {
      _origin = scope;
      _flow = StudyHistoryFlow(
        ref.read(studyRepositoryProvider),
        environmentId: scope.environmentId,
        contextVersion: scope.contextVersion,
        stillCurrent: () => _stillCurrent(scope),
      );
      _flow!.addListener(_onChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stillCurrent(scope)) unawaited(_flow!.loadMore());
      });
    }
    final strings = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.studyHistoryTitle),
        leading: IconButton(
          tooltip: strings.vocabularyBack,
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/__local/home'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: ValueListenableBuilder<StudyHistoryState>(
        valueListenable: _flow!,
        builder: (context, state, _) {
          if (!state.loaded && state.busy) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!state.loaded && state.error != null) {
            return Center(
              child: TextButton(
                onPressed: () => unawaited(_flow!.loadMore()),
                child: Text(
                  '${strings.studyHistoryLoadError} ${strings.localLearningRetry}',
                ),
              ),
            );
          }
          return Column(
            children: [
              Expanded(child: StudyHistoryContent(entries: state.items)),
              if (state.error != null)
                TextButton(
                  onPressed: () => unawaited(_flow!.loadMore()),
                  child: Text(
                    '${strings.studyHistoryLoadError} ${strings.localLearningRetry}',
                  ),
                ),
              if (state.hasMore && state.error == null && state.loaded)
                TextButton(
                  onPressed: state.busy
                      ? null
                      : () => unawaited(_flow!.loadMore()),
                  child: Text(strings.localLibraryLoadMore),
                ),
            ],
          );
        },
      ),
    );
  }
}
