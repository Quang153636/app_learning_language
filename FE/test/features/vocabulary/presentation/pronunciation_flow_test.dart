import 'dart:async';
import 'dart:typed_data';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/vocabulary/domain/pronunciation_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pronunciation_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const target = PronunciationTarget.item(
    '11111111-1111-4111-8111-111111111111',
    2,
  );

  test(
    'explicit V10 is sent once and bounded V09 reads reach AVAILABLE',
    () async {
      final repo = _Repository();
      final player = _Player();
      final flow = PronunciationFlow(
        repo,
        player,
        target: target,
        contextVersion: '3',
        stillCurrent: () => true,
        wait: (_) async {},
      );
      addTearDown(flow.dispose);
      await flow.load();
      expect(flow.value.canRequest, isTrue);
      final first = flow.request();
      final repeated = flow.request();
      await Future.wait([first, repeated]);
      expect(repo.requestCalls, 1);
      expect(repo.readCalls, 3);
      expect(flow.value.canPlay, isTrue);
      await flow.play();
      expect(repo.fetchCalls, 1);
      expect(player.playCalls, 1);
    },
  );

  test('unknown V10 outcome hard-stops without automatic retry', () async {
    final repo = _Repository()..unknownRequest = true;
    final flow = PronunciationFlow(
      repo,
      _Player(),
      target: target,
      contextVersion: '3',
      stillCurrent: () => true,
      wait: (_) async {},
    );
    addTearDown(flow.dispose);
    await flow.load();
    await flow.request();
    await flow.request();
    expect(repo.requestCalls, 1);
    expect(flow.value.outcomeUnknown, isTrue);
    expect(flow.value.canRequest, isFalse);
    expect(flow.value.canPlay, isFalse);
  });

  test('late V09 response after scope change cannot enable audio', () async {
    final completer = Completer<AudioAvailability>();
    final repo = _Repository()..delayedRead = completer;
    var current = true;
    final flow = PronunciationFlow(
      repo,
      _Player(),
      target: target,
      contextVersion: '3',
      stillCurrent: () => current,
      wait: (_) async {},
    );
    addTearDown(flow.dispose);
    final pending = flow.load();
    current = false;
    completer.complete(
      const AudioAvailability(
        status: AudioStatus.available,
        contentVersion: 2,
        playbackUrl: '/api/v1/pronunciations/audio?itemId=11111111-1111-4111-8111-111111111111&contentVersion=2',
      ),
    );
    await pending;
    expect(flow.value.canPlay, isFalse);
  });

  test(
    'scope invalidation stops active playback and removes availability',
    () async {
      final repo = _Repository();
      final player = _Player();
      final flow = PronunciationFlow(
        repo,
        player,
        target: target,
        contextVersion: '3',
        stillCurrent: () => true,
        wait: (_) async {},
      );
      addTearDown(flow.dispose);
      await flow.load();
      await flow.request();
      await flow.play();
      flow.invalidate();
      await Future<void>.delayed(Duration.zero);
      expect(player.stopCalls, 1);
      expect(flow.value.canPlay, isFalse);
    },
  );

  test('FAILED and PROCESSING never start playback', () async {
    final repo = _Repository()..failedRead = true;
    final player = _Player();
    final flow = PronunciationFlow(
      repo,
      player,
      target: target,
      contextVersion: '3',
      stillCurrent: () => true,
      wait: (_) async {},
    );
    addTearDown(flow.dispose);
    await flow.load();
    expect(flow.value.canRequest, isTrue);
    await flow.request();
    expect(flow.value.availability?.status, AudioStatus.failed);
    expect(flow.value.canPlay, isFalse);
    await flow.play();
    expect(player.playCalls, 0);
  });
}

class _Repository implements PronunciationRepository {
  int readCalls = 0, requestCalls = 0, fetchCalls = 0;
  bool unknownRequest = false;
  bool failedRead = false;
  Completer<AudioAvailability>? delayedRead;

  @override
  Future<AudioAvailability> read(
    PronunciationTarget target,
    String contextVersion,
  ) async {
    readCalls++;
    if (delayedRead case final pending?) return pending.future;
    if (failedRead && readCalls >= 2) {
      return AudioAvailability(
        status: AudioStatus.failed,
        contentVersion: target.contentVersion,
        failureCode: 'TTS_UNAVAILABLE',
      );
    }
    if (readCalls >= 3) {
      return AudioAvailability(
        status: AudioStatus.available,
        contentVersion: target.contentVersion,
        playbackUrl:
            '/api/v1/pronunciations/audio?itemId=${target.id}&contentVersion=${target.contentVersion}',
      );
    }
    return AudioAvailability(
      status: readCalls == 1 ? AudioStatus.unavailable : AudioStatus.processing,
      contentVersion: target.contentVersion,
    );
  }

  @override
  Future<AudioAvailability> request(
    PronunciationTarget target,
    String contextVersion,
  ) async {
    requestCalls++;
    if (unknownRequest) {
      throw const BackendApiException(
        kind: BackendFailureKind.timeout,
        outcomeUnknown: true,
      );
    }
    return AudioAvailability(
      status: AudioStatus.processing,
      contentVersion: target.contentVersion,
    );
  }

  @override
  Future<Uint8List> fetchAudio(
    PronunciationTarget target,
    String contextVersion,
    AudioAvailability availability,
  ) async {
    fetchCalls++;
    return Uint8List.fromList([
      ...'RIFF'.codeUnits,
      ...List<int>.filled(4, 0),
      ...'WAVE'.codeUnits,
      ...List<int>.filled(32, 0),
    ]);
  }
}

class _Player implements PronunciationPlayback {
  int playCalls = 0, stopCalls = 0;
  @override
  Future<void> play(Uint8List bytes) async {
    playCalls++;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }
}
