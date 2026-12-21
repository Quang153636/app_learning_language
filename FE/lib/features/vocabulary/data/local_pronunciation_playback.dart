import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';

import '../presentation/pronunciation_flow.dart';

/// Plays the authenticated, bounded WAV response. No provider URL is opened.
final class LocalPronunciationPlayback implements PronunciationPlayback {
  LocalPronunciationPlayback();

  AudioPlayer? _player;
  Future<void> _tail = Future<void>.value();
  bool _disposed = false;

  Future<void> _enqueue(Future<void> Function() action) {
    _tail = _tail.catchError((Object _) {}).then((_) => action());
    return _tail;
  }

  @override
  Future<void> play(Uint8List bytes) {
    if (_disposed) return Future.error(StateError('Playback disposed'));
    return _enqueue(() async {
      final player = _player ??= AudioPlayer();
      await player.play(BytesSource(bytes, mimeType: 'audio/wav'));
    });
  }

  @override
  Future<void> stop() => _enqueue(() async {
    await _player?.stop();
  });

  Future<void> dispose() {
    _disposed = true;
    return _enqueue(() async {
      await _player?.dispose();
      _player = null;
    });
  }
}
