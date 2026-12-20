import 'package:flutter/foundation.dart';

import '../../../core/networking/backend_api_client.dart';
import '../domain/study_repository.dart';

final class QuizFlowState {
  const QuizFlowState({
    this.session,
    this.index = 0,
    this.busy = false,
    this.outcomeUnknown = false,
    this.error,
    this.lastAssessment,
  });

  final StudySession? session;
  final int index;
  final bool busy, outcomeUnknown;
  final Object? error;
  final StudyAssessment? lastAssessment;
  bool get completed => session?.status == 'COMPLETED';
  StudyQuestion? get question => session == null || session!.questions.isEmpty
      ? null
      : session!.questions[index];
}

/// One scoped Quiz intent. An uncertain write is reconciled by S02, never
/// automatically sent again.
final class QuizFlow extends ValueNotifier<QuizFlowState> {
  QuizFlow(
    this.repository, {
    required this.environmentId,
    required this.contextVersion,
    required this.stillCurrent,
  }) : super(const QuizFlowState());

  final StudyRepository repository;
  final String environmentId, contextVersion;
  final bool Function() stillCurrent;
  int _generation = 0;

  bool _current(int generation) => generation == _generation && stillCurrent();

  bool _unknown(Object error) => error is BackendApiException
      ? error.outcomeUnknown || error.kind == BackendFailureKind.invalidResponse
      : error is StudyContractException || error is! BackendApiException;

  Future<void> start(String idempotencyKey, {String? collectionId}) async {
    if (value.busy ||
        value.session != null ||
        value.error != null ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = const QuizFlowState(busy: true);
    try {
      final session = await repository.startQuiz(
        environmentId,
        contextVersion,
        idempotencyKey,
        collectionId: collectionId,
      );
      if (!_current(generation)) return;
      if (session.mode != 'QUIZ' ||
          session.environmentId != environmentId ||
          session.questions.isEmpty) {
        throw const StudyContractException();
      }
      value = QuizFlowState(session: session);
    } catch (error) {
      if (_current(generation)) {
        value = QuizFlowState(error: error, outcomeUnknown: _unknown(error));
      }
    }
  }

  Future<void> selectOption(String optionId) async {
    final before = value;
    final session = before.session;
    final question = before.question;
    if (before.busy ||
        before.error != null ||
        session?.status != 'ACTIVE' ||
        session?.mode != 'QUIZ' ||
        question?.status != 'FROZEN' ||
        !question!.options.any((option) => option.id == optionId) ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = QuizFlowState(session: session, index: before.index, busy: true);
    StudyAssessment? accepted;
    try {
      accepted = await repository.assessQuiz(
        session!.id,
        question.id,
        contextVersion,
        optionId,
        question.version,
      );
      if (!_current(generation)) return;
      final fresh = await repository.read(
        session.id,
        environmentId,
        contextVersion,
      );
      if (!_current(generation)) return;
      final answer = fresh.questions
          .where((q) => q.id == question.id)
          .firstOrNull;
      if (fresh.mode != 'QUIZ' ||
          answer?.status != 'ANSWERED' ||
          answer?.selectedOptionId != optionId ||
          answer?.correctOptionId != accepted.correctOptionId ||
          answer?.correctAnswer != accepted.correctAnswer) {
        throw const StudyContractException();
      }
      value = QuizFlowState(
        session: fresh,
        index: before.index,
        lastAssessment: accepted,
      );
      if (fresh.questions.every(
        (q) => q.status == 'ANSWERED' || q.status == 'INVALID',
      )) {
        await complete();
      }
    } catch (error) {
      if (_current(generation)) {
        value = QuizFlowState(
          session: session,
          index: before.index,
          error: error,
          outcomeUnknown: accepted != null || _unknown(error),
          lastAssessment: accepted,
        );
      }
    }
  }

  Future<void> complete() async {
    final before = value;
    final session = before.session;
    if (before.busy ||
        before.error != null ||
        session?.status != 'ACTIVE' ||
        session?.mode != 'QUIZ' ||
        !session!.questions.any((q) => q.status == 'ANSWERED') ||
        session.questions.any(
          (q) => q.status != 'ANSWERED' && q.status != 'INVALID',
        ) ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = QuizFlowState(
      session: session,
      index: before.index,
      busy: true,
      lastAssessment: before.lastAssessment,
    );
    try {
      final completed = await repository.complete(
        session.id,
        environmentId,
        contextVersion,
        session.version,
      );
      if (!_current(generation)) return;
      if (completed.mode != 'QUIZ' || completed.status != 'COMPLETED') {
        throw const StudyContractException();
      }
      value = QuizFlowState(
        session: completed,
        index: before.index,
        lastAssessment: before.lastAssessment,
      );
    } catch (error) {
      if (_current(generation)) {
        value = QuizFlowState(
          session: session,
          index: before.index,
          error: error,
          outcomeUnknown: _unknown(error),
          lastAssessment: before.lastAssessment,
        );
      }
    }
  }

  Future<void> abandon() async {
    final before = value;
    final session = before.session;
    if (before.busy ||
        before.error != null ||
        session?.status != 'ACTIVE' ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = QuizFlowState(session: session, index: before.index, busy: true);
    try {
      await repository.abandon(session!.id, contextVersion, session.version);
      if (_current(generation)) {
        value = QuizFlowState(
          session: StudySession(
            id: session.id,
            environmentId: session.environmentId,
            mode: session.mode,
            status: 'ABANDONED',
            version: session.version + 1,
            questions: session.questions,
          ),
          index: before.index,
        );
      }
    } catch (error) {
      if (_current(generation)) {
        value = QuizFlowState(
          session: session,
          index: before.index,
          error: error,
          outcomeUnknown: _unknown(error),
        );
      }
    }
  }

  Future<void> reconcile() async {
    final before = value;
    final session = before.session;
    if (session == null ||
        before.busy ||
        before.error == null ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = QuizFlowState(
      session: session,
      index: before.index,
      busy: true,
      lastAssessment: before.lastAssessment,
    );
    try {
      final fresh = await repository.read(
        session.id,
        environmentId,
        contextVersion,
      );
      if (!_current(generation)) return;
      if (fresh.mode != 'QUIZ') throw const StudyContractException();
      final oldQuestion = before.question;
      final newQuestion = oldQuestion == null
          ? null
          : fresh.questions.where((q) => q.id == oldQuestion.id).firstOrNull;
      final proven =
          !before.outcomeUnknown ||
          fresh.status != session.status ||
          (oldQuestion?.status == 'FROZEN' &&
              newQuestion?.status == 'ANSWERED');
      value = QuizFlowState(
        session: fresh,
        index: before.index,
        error: proven ? null : before.error,
        outcomeUnknown: !proven,
        lastAssessment: before.lastAssessment,
      );
    } catch (error) {
      if (_current(generation)) {
        value = QuizFlowState(
          session: session,
          index: before.index,
          error: error,
          outcomeUnknown: true,
          lastAssessment: before.lastAssessment,
        );
      }
    }
  }

  void move(int offset) {
    final before = value;
    final session = before.session;
    if (before.busy ||
        before.error != null ||
        session == null ||
        !stillCurrent()) {
      return;
    }
    final next = before.index + offset;
    if (next < 0 || next >= session.questions.length) return;
    value = QuizFlowState(
      session: session,
      index: next,
      lastAssessment: before.lastAssessment,
    );
  }

  void invalidate() {
    _generation++;
    value = const QuizFlowState();
  }
}
