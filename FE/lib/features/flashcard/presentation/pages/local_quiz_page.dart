import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/networking/backend_api_client.dart';
import '../../../../core/design_system/tokens/app_spacing.dart';
import '../../../../core/design_system/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/auth_session_controller.dart';
import '../../../learning_environment/presentation/learning_scope_controller.dart';
import '../../../learning_environment/presentation/pages/local_learning_pages.dart';
import '../../../vocabulary/presentation/library_providers.dart';
import '../../../vocabulary/presentation/pages/local_library_page.dart';
import '../../domain/study_repository.dart';
import '../quiz_flow.dart';
import 'local_study_page.dart';

class QuizQuestionContent extends StatelessWidget {
  const QuizQuestionContent({
    super.key,
    required this.question,
    required this.busy,
    required this.onSelect,
  });
  final StudyQuestion question;
  final bool busy;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    if (question.status == 'INVALID') {
      return Center(child: Text(strings.localQuizInvalidQuestion));
    }
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(question.front, style: AppTypography.cardTitle),
        const SizedBox(height: AppSpacing.md),
        for (final option in question.options)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: OutlinedButton(
              onPressed: busy || question.status != 'FROZEN'
                  ? null
                  : () => onSelect(option.id),
              child: Text(option.text),
            ),
          ),
        if (question.status == 'ANSWERED' &&
            question.correctAnswer != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            strings.localQuizCorrectAnswer(question.correctAnswer!),
            style: AppTypography.bodyStrong,
          ),
          Text(
            question.isCorrect == true
                ? strings.studyHistoryPositive
                : strings.studyHistoryNegative,
          ),
        ],
      ],
    );
  }
}

class LocalQuizPage extends ConsumerStatefulWidget {
  const LocalQuizPage({super.key, this.collectionId});
  final String? collectionId;

  @override
  ConsumerState<LocalQuizPage> createState() => _LocalQuizPageState();
}

class _LocalQuizPageState extends ConsumerState<LocalQuizPage> {
  QuizFlow? _flow;
  LibraryScope? _origin;
  String? _observedAssessmentId;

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
    final state = _flow?.value;
    if (origin == null || state == null || !_stillCurrent(origin)) return;
    final error = state.error;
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
    final assessment = state.lastAssessment;
    if (assessment != null && assessment.id != _observedAssessmentId) {
      _observedAssessmentId = assessment.id;
      ref.invalidate(libraryPageProvider);
      ref.invalidate(libraryDetailProvider);
      unawaited(
        ref.read(learningScopeControllerProvider.notifier).refreshProgress(),
      );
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
    if (origin == null ||
        flow == null ||
        !_stillCurrent(origin) ||
        flow.value.busy) {
      return;
    }
    final session = flow.value.session;
    if (session?.status == 'ACTIVE' && flow.value.error == null) {
      final strings = AppLocalizations.of(context);
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text(strings.localQuizCancel),
          content: Text(strings.localQuizCancelConfirm),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: Text(strings.localQuizKeep),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: Text(strings.localQuizCancel),
            ),
          ],
        ),
      );
      if (confirmed != true || !_stillCurrent(origin)) return;
      await flow.abandon();
      if (!_stillCurrent(origin) || flow.value.session?.status != 'ABANDONED') {
        return;
      }
    }
    if (mounted && _stillCurrent(origin)) context.go('/__local/library');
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
      _flow = QuizFlow(
        ref.read(studyRepositoryProvider),
        environmentId: scope.environmentId,
        contextVersion: scope.contextVersion,
        stillCurrent: () => _stillCurrent(scope),
      );
      _flow!.addListener(_onChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _stillCurrent(scope)) {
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
      child: Scaffold(
        appBar: AppBar(
          title: Text(strings.libraryQuiz),
          leading: IconButton(
            tooltip: strings.flashcardClose,
            onPressed: () => unawaited(_close()),
            icon: const Icon(Icons.close),
          ),
        ),
        body: ValueListenableBuilder<QuizFlowState>(
          valueListenable: _flow!,
          builder: (context, state, _) {
            final session = state.session;
            final question = state.question;
            if (session == null) {
              return Center(
                child: state.busy || state.error == null
                    ? const CircularProgressIndicator()
                    : Text(
                        state.outcomeUnknown
                            ? strings.localLearningUnknown
                            : state.error is BackendApiException &&
                                  (state.error as BackendApiException).code ==
                                      'SOURCE_EMPTY'
                            ? strings.localStudyEmpty
                            : strings.localLearningError,
                      ),
              );
            }
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  child: Text(
                    '${state.index + 1} / ${session.questions.length}',
                  ),
                ),
                if (state.error != null)
                  TextButton(
                    onPressed: state.busy
                        ? null
                        : () => unawaited(_flow!.reconcile()),
                    child: Text(
                      state.outcomeUnknown
                          ? strings.localLearningUnknown
                          : strings.localLearningRetry,
                    ),
                  ),
                if (state.completed)
                  Text(strings.localQuizCompleted(session.assessedCount ?? 0)),
                Expanded(
                  child: question == null
                      ? Center(child: Text(strings.localLearningError))
                      : QuizQuestionContent(
                          question: question,
                          busy:
                              state.busy ||
                              state.error != null ||
                              state.completed,
                          onSelect: (optionId) =>
                              unawaited(_flow!.selectOption(optionId)),
                        ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: state.index == 0
                          ? null
                          : () => _flow!.move(-1),
                      child: Text(strings.flashcardPrevious),
                    ),
                    TextButton(
                      onPressed: state.index + 1 >= session.questions.length
                          ? null
                          : () => _flow!.move(1),
                      child: Text(strings.flashcardNext),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
