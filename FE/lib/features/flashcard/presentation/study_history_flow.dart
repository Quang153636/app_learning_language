import 'package:flutter/foundation.dart';

import '../domain/study_repository.dart';

final class StudyHistoryState {
  const StudyHistoryState({
    this.items = const [],
    this.nextCursor,
    this.hasMore = true,
    this.loaded = false,
    this.busy = false,
    this.error,
  });

  final List<StudyHistoryEntry> items;
  final String? nextCursor;
  final bool hasMore, loaded, busy;
  final Object? error;
}

final class StudyHistoryFlow extends ValueNotifier<StudyHistoryState> {
  StudyHistoryFlow(
    this.repository, {
    required this.environmentId,
    required this.contextVersion,
    required this.stillCurrent,
  }) : super(const StudyHistoryState());

  final StudyRepository repository;
  final String environmentId, contextVersion;
  final bool Function() stillCurrent;
  int _generation = 0;

  Future<void> loadMore() async {
    final before = value;
    if (before.busy || !before.hasMore || !stillCurrent()) return;
    final generation = ++_generation;
    value = StudyHistoryState(
      items: before.items,
      nextCursor: before.nextCursor,
      hasMore: before.hasMore,
      loaded: before.loaded,
      busy: true,
    );
    try {
      final page = await repository.history(
        environmentId,
        contextVersion,
        cursor: before.nextCursor,
      );
      if (generation != _generation || !stillCurrent()) return;
      final ids = <String>{...before.items.map((item) => item.assessmentId)};
      if (page.items.any((item) => !ids.add(item.assessmentId)) ||
          (page.hasMore && page.nextCursor == before.nextCursor)) {
        throw const StudyContractException();
      }
      value = StudyHistoryState(
        items: [...before.items, ...page.items],
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
        loaded: true,
      );
    } catch (error) {
      if (generation == _generation && stillCurrent()) {
        value = StudyHistoryState(
          items: before.items,
          nextCursor: before.nextCursor,
          hasMore: before.hasMore,
          loaded: before.loaded,
          error: error,
        );
      }
    }
  }

  void invalidate() {
    _generation++;
    value = const StudyHistoryState();
  }
}
