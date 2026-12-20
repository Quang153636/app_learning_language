import 'dart:async';

import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:app_learning_language/features/flashcard/presentation/study_history_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'S07 appends scoped pages and discards an old context response',
    () async {
      final first = Completer<StudyHistoryPage>();
      final second = Completer<StudyHistoryPage>();
      final repo = _HistoryRepository([first, second]);
      var current = true;
      final flow = StudyHistoryFlow(
        repo,
        environmentId: 'env',
        contextVersion: '3',
        stillCurrent: () => current,
      );
      addTearDown(flow.dispose);
      final loading = flow.loadMore();
      first.complete(
        StudyHistoryPage(
          items: [_entry('first')],
          hasMore: true,
          nextCursor: 'signed-cursor',
        ),
      );
      await loading;
      expect(flow.value.items.map((item) => item.assessmentId), ['first']);
      final next = flow.loadMore();
      expect(repo.cursors, [null, 'signed-cursor']);
      current = false;
      second.complete(
        StudyHistoryPage(items: [_entry('old-scope')], hasMore: false),
      );
      await next;
      expect(flow.value.items.map((item) => item.assessmentId), ['first']);
    },
  );
}

StudyHistoryEntry _entry(String id) => StudyHistoryEntry(
  assessmentId: id,
  sessionId: 'session',
  originalOrder: '1',
  effectiveResult: 'POSITIVE',
  mode: 'FLASHCARD',
  acceptedAt: DateTime.utc(2026, 12, 20),
  redacted: true,
);

class _HistoryRepository implements StudyRepository {
  _HistoryRepository(this.pages);
  final List<Completer<StudyHistoryPage>> pages;
  final List<String?> cursors = [];

  @override
  Future<StudyHistoryPage> history(
    String environmentId,
    String contextVersion, {
    String? cursor,
    int limit = 20,
  }) {
    expect(environmentId, 'env');
    expect(contextVersion, '3');
    cursors.add(cursor);
    return pages[cursors.length - 1].future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
