import 'dart:async';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:app_learning_language/features/flashcard/presentation/study_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const env = '11111111-1111-4111-8111-111111111111';
  const sessionId = '22222222-2222-4222-8222-222222222222';
  const questionId = '33333333-3333-4333-8333-333333333333';
  const itemId = '44444444-4444-4444-8444-444444444444';
  final front = StudyQuestion(
    id: questionId,
    itemId: itemId,
    sequence: 1,
    front: 'Cup',
    revealed: false,
    version: 1,
    status: 'FROZEN',
  );
  final back = StudyQuestion(
    id: questionId,
    itemId: itemId,
    sequence: 1,
    front: 'Cup',
    revealed: true,
    version: 2,
    status: 'REVEALED',
    back: 'Cái cốc',
  );
  StudySession session(
    StudyQuestion q, {
    String status = 'ACTIVE',
    int version = 1,
  }) => StudySession(
    id: sessionId,
    environmentId: env,
    status: status,
    version: version,
    questions: [q],
  );

  test(
    'start, accepted reveal, assessment, completion and no double credit',
    () async {
      final repo = FakeStudyRepository(session(front), back);
      final flow = StudyFlow(
        repo,
        environmentId: env,
        contextVersion: '3',
        stillCurrent: () => true,
      );
      await flow.start('intent-1');
      expect(flow.value.session?.questions.single.back, isNull);
      await flow.reveal();
      expect(flow.value.session?.questions.single.back, 'Cái cốc');
      await flow.rate(StudyRating.remembered);
      expect(flow.value.completed, true);
      expect(repo.assessCalls, 1);
      expect(repo.completeCalls, 1);
      await flow.rate(StudyRating.remembered);
      expect(repo.assessCalls, 1);
      flow.dispose();
    },
  );

  test('stale reveal response cannot populate a new context', () async {
    final repo = FakeStudyRepository(session(front), back);
    repo.revealGate = Completer<StudyQuestion>();
    var current = true;
    final flow = StudyFlow(
      repo,
      environmentId: env,
      contextVersion: '3',
      stillCurrent: () => current,
    );
    await flow.start('intent-1');
    final pending = flow.reveal();
    current = false;
    repo.revealGate!.complete(back);
    await pending;
    expect(flow.value.session?.questions.single.back, isNull);
    flow.dispose();
  });

  test(
    'unknown assessment stops writes and requires read reconciliation',
    () async {
      final repo = FakeStudyRepository(session(front), back);
      repo.unknownAssessment = true;
      final flow = StudyFlow(
        repo,
        environmentId: env,
        contextVersion: '3',
        stillCurrent: () => true,
      );
      await flow.start('intent-1');
      await flow.reveal();
      await flow.rate(StudyRating.remembered);
      expect(flow.value.outcomeUnknown, true);
      await flow.rate(StudyRating.remembered);
      expect(repo.assessCalls, 1);
      expect(repo.completeCalls, 0);
      flow.dispose();
    },
  );

  test(
    'known conflict stops writes without claiming unknown outcome',
    () async {
      final repo = FakeStudyRepository(session(front), back);
      repo.knownConflict = true;
      final flow = StudyFlow(
        repo,
        environmentId: env,
        contextVersion: '3',
        stillCurrent: () => true,
      );
      await flow.start('intent-1');
      await flow.reveal();
      await flow.rate(StudyRating.remembered);
      expect(flow.value.outcomeUnknown, false);
      expect(flow.value.error, isA<BackendApiException>());
      await flow.rate(StudyRating.remembered);
      expect(repo.assessCalls, 1);
      flow.dispose();
    },
  );

  test(
    'read reconciliation clears unknown only after accepted question',
    () async {
      final repo = FakeStudyRepository(session(front), back);
      repo.unknownAssessment = true;
      final flow = StudyFlow(
        repo,
        environmentId: env,
        contextVersion: '3',
        stillCurrent: () => true,
      );
      await flow.start('intent-1');
      await flow.reveal();
      await flow.rate(StudyRating.remembered);
      await flow.reconcile();
      expect(flow.value.outcomeUnknown, true);
      repo.current = session(
        StudyQuestion(
          id: questionId,
          itemId: itemId,
          sequence: 1,
          front: 'Cup',
          revealed: true,
          version: 3,
          status: 'ANSWERED',
          back: 'Cái cốc',
        ),
      );
      await flow.reconcile();
      expect(flow.value.outcomeUnknown, false);
      expect(flow.value.question?.status, 'ANSWERED');
      expect(repo.assessCalls, 1);
      flow.dispose();
    },
  );
}

class FakeStudyRepository implements StudyRepository {
  FakeStudyRepository(this.current, this.revealed);
  StudySession current;
  StudyQuestion revealed;
  Completer<StudyQuestion>? revealGate;
  bool unknownAssessment = false;
  bool knownConflict = false;
  int assessCalls = 0, completeCalls = 0;
  @override
  Future<StudyHistoryPage> history(
    String e,
    String c, {
    String? cursor,
    int limit = 20,
  }) async => const StudyHistoryPage(items: [], hasMore: false);
  @override
  Future<StudySession> start(
    String e,
    String c,
    String k, {
    String? collectionId,
  }) async => current;
  @override
  Future<StudySession> startQuiz(
    String e,
    String c,
    String k, {
    String? collectionId,
  }) => throw UnimplementedError();
  @override
  Future<StudySession> read(String s, String e, String c) async => current;
  @override
  Future<StudyQuestion> reveal(String s, String q, String c, int v) async =>
      revealGate?.future ?? revealed;
  @override
  Future<StudyAssessment> assess(
    String s,
    String q,
    String c,
    StudyRating r,
    int v,
  ) async {
    assessCalls++;
    if (unknownAssessment) throw StateError('unknown outcome');
    if (knownConflict) {
      throw const BackendApiException(
        kind: BackendFailureKind.conflict,
        status: 409,
        code: 'VERSION_CONFLICT',
      );
    }
    current = StudySession(
      id: current.id,
      environmentId: current.environmentId,
      status: 'ACTIVE',
      version: current.version,
      questions: [
        StudyQuestion(
          id: revealed.id,
          itemId: revealed.itemId,
          sequence: 1,
          front: revealed.front,
          revealed: true,
          version: 3,
          status: 'ANSWERED',
          back: revealed.back,
        ),
      ],
    );
    return StudyAssessment(
      id: 'a',
      questionId: q,
      effectiveResult: 'POSITIVE',
      version: 1,
      distinctItemsToday: 1,
      xpToday: 10,
      goalCompleted: false,
      vocabularyStatus: 'LEARNING',
    );
  }

  @override
  Future<StudyAssessment> assessQuiz(
    String s,
    String q,
    String c,
    String optionId,
    int v,
  ) => throw UnimplementedError();

  @override
  Future<StudySession> pause(String s, String e, String c, int v) async =>
      current;
  @override
  Future<StudySession> complete(String s, String e, String c, int v) async {
    completeCalls++;
    current = StudySession(
      id: current.id,
      environmentId: current.environmentId,
      status: 'COMPLETED',
      version: v + 1,
      questions: current.questions,
      assessedCount: 1,
    );
    return current;
  }

  @override
  Future<void> abandon(String s, String c, int v) async {}
}
