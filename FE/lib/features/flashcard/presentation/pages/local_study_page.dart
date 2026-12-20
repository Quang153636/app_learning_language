import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/networking/backend_api_client.dart';
import '../../../../core/networking/backend_api_provider.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../learning_environment/presentation/pages/local_learning_pages.dart';
import '../../../vocabulary/presentation/library_providers.dart';
import '../../../vocabulary/presentation/library_error_message.dart';
import '../../../vocabulary/presentation/pages/local_library_page.dart';
import '../../data/study_remote_repository.dart';
import '../../domain/study_repository.dart';
import '../study_flow.dart';
import 'flashcard_page.dart';

final studyRepositoryProvider = Provider<StudyRepository>((ref) {
  final store = ref.watch(sessionStoreProvider);
  return StudyRemoteRepository(
    BackendApiClient(
      config: ref.watch(backendTransportConfigProvider),
      httpClient: ref.watch(backendHttpClientProvider),
      readSessionToken: store.readToken,
    ),
  );
});

class LocalStudyPage extends ConsumerStatefulWidget {
  const LocalStudyPage({super.key, this.collectionId});
  final String? collectionId;
  @override
  ConsumerState<LocalStudyPage> createState() => _LocalStudyPageState();
}

class _LocalStudyPageState extends ConsumerState<LocalStudyPage> {
  StudyFlow? _flow;
  LibraryScope? _origin;
  String? _observedAssessmentId;
  bool _completionShown = false;
  Object? _observedError;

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
    if (!mounted) return;
    final value = _flow?.value;
    final origin = _origin;
    if (value == null || origin == null || !_stillCurrent(origin)) return;
    final error = value.error;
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
      return;
    }
    if (error != null && error != _observedError && value.session != null) {
      _observedError = error;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stillCurrent(origin)) {
          final message = value.outcomeUnknown
              ? AppLocalizations.of(context).localLearningUnknown
              : error is BackendApiException
              ? libraryErrorMessage(error, AppLocalizations.of(context))
              : AppLocalizations.of(context).localLearningError;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(message),
              action: SnackBarAction(
                label: AppLocalizations.of(context).localLearningRetry,
                onPressed: () async {
                  await _flow?.reconcile();
                  if (mounted &&
                      _stillCurrent(origin) &&
                      _flow?.value.error == null) {
                    ref.invalidate(libraryPageProvider);
                    ref.invalidate(libraryDetailProvider);
                    unawaited(
                      ref
                          .read(learningScopeControllerProvider.notifier)
                          .refreshProgress(),
                    );
                  }
                },
              ),
            ),
          );
        }
      });
    }
    final assessment = value.lastAssessment;
    if (assessment != null && assessment.id != _observedAssessmentId) {
      _observedAssessmentId = assessment.id;
      ref.invalidate(libraryPageProvider);
      ref.invalidate(libraryDetailProvider);
      unawaited(
        ref.read(learningScopeControllerProvider.notifier).refreshProgress(),
      );
    }
    if (value.completed && !_completionShown) {
      _completionShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stillCurrent(origin)) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)
                    .localStudyCompleted(value.session?.assessedCount ?? 0),
              ),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    _flow?.removeListener(_onChanged);
    _flow?.dispose();
    super.dispose();
  }

  Future<void> _close() async {
    final origin = _origin;
    final flow = _flow;
    if (origin == null || flow == null || !_stillCurrent(origin)) return;
    if (flow.value.busy) return;
    if (flow.value.error != null) {
      context.go('/__local/library');
      return;
    }
    if (flow.value.session?.status == 'ACTIVE') {
      await flow.pause();
      if (!mounted || !_stillCurrent(origin)) return;
    }
    if (mounted) context.go('/__local/library');
  }

  @override
  Widget build(BuildContext context) {
    final current = currentLibraryScope(ref);
    final learning = ref.watch(learningScopeControllerProvider);
    if (current == null || learning.active == null) {
      return const LocalLearningGatePage();
    }
    if (_origin != null && _origin != current) {
      return const LocalLearningGatePage();
    }
    if (_flow == null) {
      _origin = current;
      _flow = StudyFlow(
        ref.read(studyRepositoryProvider),
        environmentId: current.environmentId,
        contextVersion: current.contextVersion,
        stillCurrent: () => _stillCurrent(current),
      );
      _flow!.addListener(_onChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stillCurrent(current)) {
          unawaited(
            _flow!.start(
              ref.read(learningIntentKeyProvider)(),
              collectionId: widget.collectionId,
            ),
          );
        }
      });
    }
    final strings = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_close());
      },
      child: ValueListenableBuilder<StudyFlowState>(
        valueListenable: _flow!,
        builder: (context, state, _) {
          if (state.session == null) {
            return Scaffold(
              body: SafeArea(
                child: Center(
                  child: state.busy || state.error == null
                      ? const CircularProgressIndicator()
                      : Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              state.outcomeUnknown
                                  ? strings.localLearningUnknown
                                  : state.error is BackendApiException &&
                                        (state.error as BackendApiException)
                                                .code ==
                                            'SOURCE_EMPTY'
                                  ? strings.localStudyEmpty
                                  : strings.localLearningError,
                            ),
                            TextButton(
                              onPressed: () => context.go('/__local/library'),
                              child: Text(strings.flashcardClose),
                            ),
                          ],
                        ),
                ),
              ),
            );
          }
          final question = state.question;
          if (question == null || question.status == 'INVALID') {
            return Scaffold(
              body: Center(child: Text(strings.localLearningError)),
            );
          }
          return FlashcardPage(
            languageCode: learning.active!.language,
            cards: const [],
            initialObjectId: '',
            onClose: () => unawaited(_close()),
            runtime: FlashcardRuntimeView(
              cards: state.session!.questions
                  .map(
                    (q) => FlashcardDisplayData(
                      objectId: q.id,
                      languageCode: learning.active!.language,
                      word: q.front,
                      meaningVi: q.back ?? '',
                      pronunciation: q.revealed ? q.readingText : null,
                      example: q.exampleTarget,
                      exampleTranslation: q.exampleVi,
                    ),
                  )
                  .toList(),
              index: state.index,
              revealed: question.revealed,
              busy: state.busy || state.error != null || state.completed,
              onReveal: () => unawaited(_flow!.reveal()),
              onRate: (remembered) => unawaited(
                _flow!.rate(
                  remembered
                      ? StudyRating.remembered
                      : StudyRating.notRemembered,
                ),
              ),
              onPrevious: () => _flow!.move(-1),
              onNext: () => _flow!.move(1),
            ),
          );
        },
      ),
    );
  }
}
