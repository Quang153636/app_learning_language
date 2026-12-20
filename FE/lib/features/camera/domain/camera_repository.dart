import 'dart:typed_data';

final class CameraContractException implements Exception {
  const CameraContractException();
}

final class CameraBox {
  const CameraBox(this.x1, this.y1, this.x2, this.y2);
  final double x1, y1, x2, y2;
}

final class CameraCandidate {
  const CameraCandidate({
    required this.id,
    required this.label,
    required this.box,
    required this.uncertainty,
  });
  final String id, label, uncertainty;
  final CameraBox box;
}

final class CameraRequestState {
  const CameraRequestState({
    required this.id,
    required this.status,
    required this.version,
    required this.generation,
    required this.width,
    required this.height,
    required this.useExpiresAt,
    required this.cleanupDueAt,
    required this.candidates,
    this.selectedCandidateId,
    this.failureCode,
  });
  final String id, status;
  final int version, generation, width, height;
  final DateTime useExpiresAt, cleanupDueAt;
  final List<CameraCandidate> candidates;
  final String? selectedCandidateId, failureCode;
}

abstract interface class CameraRepository {
  Future<CameraRequestState> submit({
    required String environmentId,
    required String contextVersion,
    required String intentKey,
    required Uint8List imageBytes,
    required String mediaType,
  });
  Future<CameraRequestState> read(String requestId, String contextVersion);
  Future<CameraRequestState> retry(
    String requestId,
    String contextVersion,
    int expectedVersion,
  );
  Future<void> cancel(
    String requestId,
    String contextVersion,
    int expectedVersion,
  );
  Future<CameraCandidate> select(
    String requestId,
    String contextVersion,
    int expectedVersion,
    String candidateId,
  );
}
