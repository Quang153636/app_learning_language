import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/networking/backend_api_client.dart';
import '../domain/pronunciation_repository.dart';

abstract interface class PronunciationPlayback {
  Future<void> play(Uint8List bytes);
  Future<void> stop();
}

final class PronunciationFlowState {
  const PronunciationFlowState({
    this.availability,
    this.busy = false,
    this.outcomeUnknown = false,
    this.error,
  });

  final AudioAvailability? availability;
  final bool busy, outcomeUnknown;
  final Object? error;

  bool get canRequest =>
      !busy && error == null && availability?.status == AudioStatus.unavailable;
  bool get canPlay =>
      !busy && error == null && (availability?.canPlay ?? false);
}

/// One target/content version in one original context. V10 is only user initiated.
final class PronunciationFlow extends ValueNotifier<PronunciationFlowState> {
  PronunciationFlow(
    this.repository,
    this.playback, {
    required this.target,
    required this.contextVersion,
    required this.stillCurrent,
    Future<void> Function(Duration)? wait,
  }) : wait = wait ?? Future.delayed,
       super(const PronunciationFlowState());

  final PronunciationRepository repository;
  final PronunciationPlayback playback;
  final PronunciationTarget target;
  final String contextVersion;
  final bool Function() stillCurrent;
  final Future<void> Function(Duration) wait;
  int _generation = 0;

  bool _current(int generation) => generation == _generation && stillCurrent();

  Future<void> load() async {
    if (value.busy || !stillCurrent()) return;
    final generation = ++_generation;
    value = const PronunciationFlowState(busy: true);
    try {
      final available = await repository.read(target, contextVersion);
      if (!_current(generation)) return;
      _accept(available);
    } catch (error) {
      if (_current(generation)) value = PronunciationFlowState(error: error);
    }
  }

  Future<void> request() async {
    if (!value.canRequest || !stillCurrent()) return;
    final generation = ++_generation;
    final prior = value.availability;
    value = PronunciationFlowState(availability: prior, busy: true);
    try {
      final accepted = await repository.request(target, contextVersion);
      if (!_current(generation)) return;
      _accept(accepted);
      if (accepted.status != AudioStatus.processing) return;
      // Bounded read-only status checks. No automatic second V10 intent.
      for (var attempt = 0; attempt < 10; attempt++) {
        await wait(const Duration(seconds: 2));
        if (!_current(generation)) return;
        final fresh = await repository.read(target, contextVersion);
        if (!_current(generation)) return;
        _accept(fresh);
        if (fresh.status != AudioStatus.processing) return;
      }
    } catch (error) {
      if (_current(generation)) {
        value = PronunciationFlowState(
          availability: prior,
          error: error,
          outcomeUnknown:
              error is PronunciationContractException ||
              error is BackendApiException && error.outcomeUnknown,
        );
      }
    }
  }

  Future<void> play() async {
    final availability = value.availability;
    if (!value.canPlay || availability == null || !stillCurrent()) return;
    final generation = ++_generation;
    value = PronunciationFlowState(availability: availability, busy: true);
    try {
      final bytes = await repository.fetchAudio(
        target,
        contextVersion,
        availability,
      );
      if (!_current(generation)) return;
      await playback.play(bytes);
      if (_current(generation)) _accept(availability);
    } catch (error) {
      if (_current(generation)) {
        value = PronunciationFlowState(error: error);
      }
    }
  }

  void _accept(AudioAvailability availability) {
    if (availability.contentVersion != target.contentVersion) {
      throw const PronunciationContractException();
    }
    value = PronunciationFlowState(availability: availability);
  }

  void invalidate() {
    _generation++;
    _stopWithoutThrow();
    value = const PronunciationFlowState();
  }

  void _stopWithoutThrow() {
    unawaited(() async {
      try {
        await playback.stop();
      } catch (_) {
        // Cleanup must not leak a platform error after the scope is gone.
      }
    }());
  }

  @override
  void dispose() {
    _generation++;
    _stopWithoutThrow();
    super.dispose();
  }
}
