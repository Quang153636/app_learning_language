import 'package:flutter/foundation.dart';

import '../../../core/networking/backend_api_client.dart';

import '../domain/study_repository.dart';

final class StudyFlowState {
  const StudyFlowState({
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

/// One in-memory study intent. A lost write result blocks further writes.
final class StudyFlow extends ValueNotifier<StudyFlowState> {
  StudyFlow(
    this.repository, {
    required this.environmentId,
    required this.contextVersion,
    required this.stillCurrent,
  }) : super(const StudyFlowState());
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
    value = const StudyFlowState(busy: true);
    try {
      final session = await repository.start(
        environmentId,
        contextVersion,
        idempotencyKey,
        collectionId: collectionId,
      );
      if (!_current(generation)) return;
      value = StudyFlowState(session: session);
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(error: error, outcomeUnknown: _unknown(error));
      }
    }
  }

  Future<void> reveal() async {
    final snapshot = value;
    final question = snapshot.question;
    final session = snapshot.session;
    if (snapshot.busy ||
        snapshot.error != null ||
        question == null ||
        session?.status != 'ACTIVE' ||
        question.status == 'INVALID' ||
        question.revealed ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = StudyFlowState(session: session, index: snapshot.index, busy: true);
    try {
      final revealed = await repository.reveal(
        session!.id,
        question.id,
        contextVersion,
        question.version,
      );
      if (!_current(generation)) return;
      final questions = [...session.questions];
      questions[snapshot.index] = revealed;
      value = StudyFlowState(
        session: StudySession(
          id: session.id,
          environmentId: session.environmentId,
          status: session.status,
          version: session.version,
          questions: questions,
        ),
        index: snapshot.index,
      );
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(
          session: session,
          index: snapshot.index,
          error: error,
          outcomeUnknown: _unknown(error),
        );
      }
    }
  }

  Future<void> rate(StudyRating rating) async {
    final snapshot = value;
    final question = snapshot.question;
    final session = snapshot.session;
    if (snapshot.busy ||
        snapshot.error != null ||
        question == null ||
        session?.status != 'ACTIVE' ||
        !question.revealed ||
        question.status != 'REVEALED' ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = StudyFlowState(session: session, index: snapshot.index, busy: true);
    try {
      final assessment = await repository.assess(
        session!.id,
        question.id,
        contextVersion,
        rating,
        question.version,
      );
      if (!_current(generation)) return;
      final fresh = await repository.read(
        session.id,
        environmentId,
        contextVersion,
      );
      if (!_current(generation)) return;
      if (!fresh.questions.any(
        (q) => q.id == question.id && q.status == 'ANSWERED',
      )) {
        throw const StudyContractException();
      }
      value = StudyFlowState(
        session: fresh,
        index: snapshot.index,
        lastAssessment: assessment,
      );
      if (fresh.questions.every(
        (q) => q.status == 'ANSWERED' || q.status == 'INVALID',
      )) {
        await complete();
      }
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(
          session: session,
          index: snapshot.index,
          error: error,
          outcomeUnknown: _unknown(error),
        );
      }
    }
  }

  Future<void> complete() async {
    final snapshot = value;
    final session = snapshot.session;
    if (snapshot.busy ||
        snapshot.error != null ||
        session == null ||
        session.status != 'ACTIVE' ||
        !session.questions.any((q) => q.status == 'ANSWERED') ||
        session.questions.any(
          (q) => q.status != 'ANSWERED' && q.status != 'INVALID',
        ) ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = StudyFlowState(
      session: session,
      index: snapshot.index,
      busy: true,
      lastAssessment: snapshot.lastAssessment,
    );
    try {
      final completed = await repository.complete(
        session.id,
        environmentId,
        contextVersion,
        session.version,
      );
      if (!_current(generation)) return;
      value = StudyFlowState(
        session: completed,
        index: snapshot.index,
        lastAssessment: snapshot.lastAssessment,
      );
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(
          session: session,
          index: snapshot.index,
          error: error,
          outcomeUnknown: _unknown(error),
          lastAssessment: snapshot.lastAssessment,
        );
      }
    }
  }

  Future<void> pause() async {
    final snapshot = value;
    final session = snapshot.session;
    if (snapshot.busy ||
        snapshot.error != null ||
        session == null ||
        session.status != 'ACTIVE' ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = StudyFlowState(session: session, index: snapshot.index, busy: true);
    try {
      final paused = await repository.pause(
        session.id,
        environmentId,
        contextVersion,
        session.version,
      );
      if (_current(generation)) {
        value = StudyFlowState(session: paused, index: snapshot.index);
      }
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(
          session: session,
          index: snapshot.index,
          error: error,
          outcomeUnknown: _unknown(error),
        );
      }
    }
  }

  /// S02 is read-only. It may prove a lost write committed; it never replays it.
  Future<void> reconcile() async {
    final snapshot = value;
    final session = snapshot.session;
    if (session == null ||
        snapshot.busy ||
        snapshot.error == null ||
        !stillCurrent()) {
      return;
    }
    final generation = ++_generation;
    value = StudyFlowState(
      session: session,
      index: snapshot.index,
      busy: true,
      error: snapshot.error,
      outcomeUnknown: snapshot.outcomeUnknown,
      lastAssessment: snapshot.lastAssessment,
    );
    try {
      final fresh = await repository.read(
        session.id,
        environmentId,
        contextVersion,
      );
      if (!_current(generation)) return;
      final before = snapshot.question;
      final after = before == null
          ? null
          : fresh.questions.where((q) => q.id == before.id).firstOrNull;
      final proven =
          !snapshot.outcomeUnknown ||
          fresh.status != session.status ||
          (before?.status == 'FROZEN' && after?.revealed == true) ||
          (before?.status == 'REVEALED' && after?.status == 'ANSWERED');
      value = StudyFlowState(
        session: fresh,
        index: snapshot.index,
        error: proven ? null : snapshot.error,
        outcomeUnknown: !proven,
        lastAssessment: snapshot.lastAssessment,
      );
    } catch (error) {
      if (_current(generation)) {
        value = StudyFlowState(
          session: session,
          index: snapshot.index,
          error: error,
          outcomeUnknown: true,
          lastAssessment: snapshot.lastAssessment,
        );
      }
    }
  }

  void move(int offset) {
    final snapshot = value;
    final session = snapshot.session;
    if (snapshot.busy ||
        snapshot.error != null ||
        session == null ||
        !stillCurrent()) {
      return;
    }
    final next = snapshot.index + offset;
    if (next < 0 || next >= session.questions.length) return;
    value = StudyFlowState(
      session: session,
      index: next,
      lastAssessment: snapshot.lastAssessment,
    );
  }

  void invalidate() {
    _generation++;
    value = const StudyFlowState();
  }
}
