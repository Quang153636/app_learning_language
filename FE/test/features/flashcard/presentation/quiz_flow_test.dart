import 'dart:async';

import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:app_learning_language/features/flashcard/presentation/quiz_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Quiz locks one answer intent and never awards local credit', () async {
    final repo = _QuizRepository();
    final flow = QuizFlow(
      repo,
      environmentId: 'env',
      contextVersion: '3',
      stillCurrent: () => true,
    );
    addTearDown(flow.dispose);
    await flow.start('intent');
    final first = flow.selectOption('option-1');
    final repeated = flow.selectOption('option-1');
    expect(repo.assessCalls, 1);
    repo.answer.complete(_assessment());
    await Future.wait([first, repeated]);
    expect(flow.value.question?.status, 'ANSWERED');
    expect(flow.value.lastAssessment?.xpToday, 5);
    expect(repo.assessCalls, 1);
  });

  test('Quiz ignores a late answer after Environment switch', () async {
    final repo = _QuizRepository();
    var current = true;
    final flow = QuizFlow(
      repo,
      environmentId: 'env',
      contextVersion: '3',
      stillCurrent: () => current,
    );
    addTearDown(flow.dispose);
    await flow.start('intent');
    final pending = flow.selectOption('option-1');
    current = false;
    repo.answer.complete(_assessment());
    await pending;
    expect(flow.value.lastAssessment, isNull);
  });

  test('S06 abandons a Quiz once without creating assessment', () async {
    final repo = _QuizRepository();
    final flow = QuizFlow(
      repo,
      environmentId: 'env',
      contextVersion: '3',
      stillCurrent: () => true,
    );
    addTearDown(flow.dispose);
    await flow.start('intent');
    await flow.abandon();
    await flow.abandon();
    expect(repo.abandonCalls, 1);
    expect(repo.assessCalls, 0);
    expect(flow.value.session?.status, 'ABANDONED');
  });
}

StudyAssessment _assessment() => const StudyAssessment(
  id: 'assessment',
  questionId: 'question',
  effectiveResult: 'POSITIVE',
  version: 1,
  distinctItemsToday: 1,
  xpToday: 5,
  goalCompleted: false,
  vocabularyStatus: 'LEARNING',
  selectedOptionId: 'option-1',
  correctOptionId: 'option-1',
  correctAnswer: 'Cái cốc',
  isCorrect: true,
);

class _QuizRepository implements StudyRepository {
  final answer = Completer<StudyAssessment>();
  int assessCalls = 0;
  int abandonCalls = 0;
  bool answered = false;

  @override
  Future<StudySession> startQuiz(
    String environmentId,
    String contextVersion,
    String idempotencyKey, {
    String? collectionId,
  }) async => _session(false);

  @override
  Future<StudyAssessment> assessQuiz(
    String sessionId,
    String questionId,
    String contextVersion,
    String optionId,
    int expectedVersion,
  ) async {
    assessCalls++;
    final result = await answer.future;
    answered = true;
    return result;
  }

  @override
  Future<StudySession> read(
    String sessionId,
    String environmentId,
    String contextVersion,
  ) async => _session(answered);

  @override
  Future<StudySession> complete(
    String sessionId,
    String environmentId,
    String contextVersion,
    int expectedVersion,
  ) async => StudySession(
    id: 'session',
    environmentId: 'env',
    mode: 'QUIZ',
    status: 'COMPLETED',
    version: 2,
    assessedCount: 1,
    questions: _session(true).questions,
  );

  @override
  Future<void> abandon(
    String sessionId,
    String contextVersion,
    int expectedVersion,
  ) async {
    abandonCalls++;
  }

  StudySession _session(bool answered) => StudySession(
    id: 'session',
    environmentId: 'env',
    mode: 'QUIZ',
    status: 'ACTIVE',
    version: 1,
    questions: [
      StudyQuestion(
        id: 'question',
        itemId: null,
        sequence: 1,
        front: 'Cup',
        revealed: answered,
        version: answered ? 2 : 1,
        status: answered ? 'ANSWERED' : 'FROZEN',
        direction: 'TERM_TO_MEANING',
        options: const [
          StudyOption(id: 'option-1', text: 'Cái cốc'),
          StudyOption(id: 'option-2', text: 'Cái bàn'),
        ],
        selectedOptionId: answered ? 'option-1' : null,
        correctOptionId: answered ? 'option-1' : null,
        correctAnswer: answered ? 'Cái cốc' : null,
        isCorrect: answered ? true : null,
      ),
    ],
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
