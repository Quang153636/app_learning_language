import 'dart:typed_data';

import '../../../core/networking/backend_api_client.dart';
import '../domain/pronunciation_repository.dart';

final class PronunciationRemoteRepository implements PronunciationRepository {
  const PronunciationRemoteRepository(this._client);

  final BackendApiClient _client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-8][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$',
  );
  static final _code = RegExp(r'^[A-Z][A-Z0-9_]{1,63}$');

  void _validate(PronunciationTarget target, String contextVersion) {
    if (!_uuid.hasMatch(target.id) ||
        target.contentVersion < 1 ||
        contextVersion.isEmpty ||
        !RegExp(r'^[0-9]+$').hasMatch(contextVersion)) {
      throw const PronunciationContractException();
    }
  }

  String _url(PronunciationTarget target, {required bool audio}) =>
      '/api/v1/pronunciations${audio ? '/audio' : ''}?${target.idField}=${target.id}&contentVersion=${target.contentVersion}';

  AudioAvailability _availability(
    BackendResponse response,
    PronunciationTarget target,
    int expectedStatus,
  ) {
    final data = response.data;
    if (response.status != expectedStatus ||
        data is! Map<String, Object?> ||
        data['contentVersion'] != target.contentVersion ||
        data['status'] is! String) {
      throw const PronunciationContractException();
    }
    final status = switch (data['status']) {
      'AVAILABLE' => AudioStatus.available,
      'PROCESSING' => AudioStatus.processing,
      'UNAVAILABLE' => AudioStatus.unavailable,
      'FAILED' => AudioStatus.failed,
      _ => throw const PronunciationContractException(),
    };
    final url = data['playbackUrl'];
    final failure = data['failureCode'];
    if (status == AudioStatus.available) {
      if (url != _url(target, audio: true) || failure != null) {
        throw const PronunciationContractException();
      }
    } else if (status == AudioStatus.failed) {
      if (url != null || failure is! String || !_code.hasMatch(failure)) {
        throw const PronunciationContractException();
      }
    } else if (url != null || failure != null) {
      throw const PronunciationContractException();
    }
    return AudioAvailability(
      status: status,
      contentVersion: target.contentVersion,
      playbackUrl: url as String?,
      failureCode: failure as String?,
    );
  }

  @override
  Future<AudioAvailability> read(
    PronunciationTarget target,
    String contextVersion,
  ) async {
    _validate(target, contextVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'GET',
        path: '/pronunciations',
        query: target.query,
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
    return _availability(response, target, 200);
  }

  @override
  Future<AudioAvailability> request(
    PronunciationTarget target,
    String contextVersion,
  ) async {
    _validate(target, contextVersion);
    final response = await _client.send(
      BackendRequest(
        method: 'POST',
        path: '/pronunciation-requests',
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: {
          target.idField: target.id,
          'contentVersion': target.contentVersion,
        },
      ),
    );
    if (response.location != _url(target, audio: false)) {
      throw const PronunciationContractException();
    }
    return _availability(response, target, 202);
  }

  @override
  Future<Uint8List> fetchAudio(
    PronunciationTarget target,
    String contextVersion,
    AudioAvailability availability,
  ) {
    _validate(target, contextVersion);
    if (availability.contentVersion != target.contentVersion ||
        availability.playbackUrl != _url(target, audio: true) ||
        !availability.canPlay) {
      throw const PronunciationContractException();
    }
    return _client.sendAudio(
      BackendRequest(
        method: 'GET',
        path: '/pronunciations/audio',
        query: target.query,
        requiresSession: true,
        contextVersion: contextVersion,
      ),
    );
  }
}
