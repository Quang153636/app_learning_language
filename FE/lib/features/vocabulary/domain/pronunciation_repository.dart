import 'dart:typed_data';

enum AudioStatus { available, processing, unavailable, failed }

final class PronunciationTarget {
  const PronunciationTarget.item(this.id, this.contentVersion)
    : isDraft = false;
  const PronunciationTarget.draft(this.id, this.contentVersion)
    : isDraft = true;

  final String id;
  final int contentVersion;
  final bool isDraft;

  String get idField => isDraft ? 'draftId' : 'itemId';
  Map<String, String> get query => {
    idField: id,
    'contentVersion': '$contentVersion',
  };
}

final class AudioAvailability {
  const AudioAvailability({
    required this.status,
    required this.contentVersion,
    this.playbackUrl,
    this.failureCode,
  });

  final AudioStatus status;
  final int contentVersion;
  final String? playbackUrl, failureCode;
  bool get canPlay => status == AudioStatus.available && playbackUrl != null;
}

final class PronunciationContractException implements Exception {
  const PronunciationContractException();
}

abstract interface class PronunciationRepository {
  Future<AudioAvailability> read(
    PronunciationTarget target,
    String contextVersion,
  );
  Future<AudioAvailability> request(
    PronunciationTarget target,
    String contextVersion,
  );
  Future<Uint8List> fetchAudio(
    PronunciationTarget target,
    String contextVersion,
    AudioAvailability availability,
  );
}
