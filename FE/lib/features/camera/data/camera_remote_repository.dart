import 'dart:typed_data';

import '../../../core/networking/backend_api_client.dart';
import '../domain/camera_repository.dart';

final class CameraRemoteRepository implements CameraRepository {
  const CameraRemoteRepository(this.client);
  final BackendApiClient client;
  static final _uuid = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );
  static final _context = RegExp(r'^[1-9][0-9]*$');

  void _scope(String id, String contextVersion) {
    if (!_uuid.hasMatch(id) || !_context.hasMatch(contextVersion)) {
      throw const CameraContractException();
    }
  }

  Map<String, dynamic> _map(Object? value) {
    if (value is! Map<String, dynamic>) throw const CameraContractException();
    return value;
  }

  int _positive(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! int || value < 1) throw const CameraContractException();
    return value;
  }

  String _text(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is! String || value.trim().isEmpty) {
      throw const CameraContractException();
    }
    return value;
  }

  CameraBox _box(Object? raw) {
    final map = _map(raw);
    final values = ['x1', 'y1', 'x2', 'y2'].map((key) => map[key]).toList();
    if (values.any((v) => v is! num || !v.isFinite || v < 0 || v > 1)) {
      throw const CameraContractException();
    }
    final x1 = (values[0] as num).toDouble(),
        y1 = (values[1] as num).toDouble();
    final x2 = (values[2] as num).toDouble(),
        y2 = (values[3] as num).toDouble();
    if (x1 >= x2 || y1 >= y2) throw const CameraContractException();
    return CameraBox(x1, y1, x2, y2);
  }

  CameraCandidate _candidate(Object? raw) {
    final map = _map(raw);
    final id = _text(map, 'candidateId');
    final uncertainty = _text(map, 'uncertainty');
    if (!_uuid.hasMatch(id) ||
        !const {'LOW', 'MEDIUM', 'HIGH'}.contains(uncertainty)) {
      throw const CameraContractException();
    }
    return CameraCandidate(
      id: id,
      label: _text(map, 'label'),
      box: _box(map['box']),
      uncertainty: uncertainty,
    );
  }

  CameraRequestState _state(BackendResponse response, int expectedStatus) {
    if (response.status != expectedStatus) {
      throw const CameraContractException();
    }
    final map = _map(response.data);
    final id = _text(map, 'requestId');
    final status = _text(map, 'status');
    if (!_uuid.hasMatch(id) ||
        !const {
          'PENDING',
          'PROCESSING',
          'DETECTED',
          'NO_RESULT',
          'FAILED',
          'SELECTED',
          'CANCELED',
          'INVALIDATED',
          'EXPIRED',
        }.contains(status)) {
      throw const CameraContractException();
    }
    final width = _positive(map, 'width'), height = _positive(map, 'height');
    final use = DateTime.tryParse(_text(map, 'useExpiresAt'));
    final cleanup = DateTime.tryParse(_text(map, 'cleanupDueAt'));
    if (use == null || cleanup == null || map['candidates'] is! List) {
      throw const CameraContractException();
    }
    final candidates = (map['candidates'] as List).map(_candidate).toList();
    if (candidates.map((c) => c.id).toSet().length != candidates.length ||
        (!const {'DETECTED', 'SELECTED'}.contains(status) &&
            candidates.isNotEmpty)) {
      throw const CameraContractException();
    }
    final selected = map['selectedCandidateId'];
    final failure = map['failureCode'];
    if (selected != null &&
            (selected is! String || !candidates.any((c) => c.id == selected)) ||
        failure != null && failure is! String) {
      throw const CameraContractException();
    }
    return CameraRequestState(
      id: id,
      status: status,
      version: _positive(map, 'version'),
      generation: _positive(map, 'generation'),
      width: width,
      height: height,
      useExpiresAt: use,
      cleanupDueAt: cleanup,
      candidates: candidates,
      selectedCandidateId: selected as String?,
      failureCode: failure as String?,
    );
  }

  @override
  Future<CameraRequestState> submit({
    required String environmentId,
    required String contextVersion,
    required String intentKey,
    required Uint8List imageBytes,
    required String mediaType,
  }) async {
    _scope(environmentId, contextVersion);
    if (intentKey.isEmpty ||
        imageBytes.isEmpty ||
        imageBytes.length > 8 * 1024 * 1024 ||
        !const {'image/jpeg', 'image/png'}.contains(mediaType)) {
      throw const CameraContractException();
    }
    final response = await client.send(
      BackendRequest(
        method: 'POST',
        path: '/environments/$environmentId/camera-requests',
        requiresSession: true,
        contextVersion: contextVersion,
        idempotencyKey: intentKey,
        multipartBody: BackendMultipartBody(
          fields: const {'localFixturePurposeAccepted': 'true'},
          bytes: imageBytes,
          filename: mediaType == 'image/png' ? 'capture.png' : 'capture.jpg',
          mediaType: mediaType,
        ),
      ),
    );
    return _state(response, 202);
  }

  @override
  Future<CameraRequestState> read(
    String requestId,
    String contextVersion,
  ) async {
    _scope(requestId, contextVersion);
    return _state(
      await client.send(
        BackendRequest(
          method: 'GET',
          path: '/camera-requests/$requestId',
          requiresSession: true,
          contextVersion: contextVersion,
        ),
      ),
      200,
    );
  }

  @override
  Future<CameraRequestState> retry(
    String requestId,
    String contextVersion,
    int expectedVersion,
  ) async {
    _scope(requestId, contextVersion);
    if (expectedVersion < 1) throw const CameraContractException();
    return _state(
      await client.send(
        BackendRequest(
          method: 'POST',
          path: '/camera-requests/$requestId/detection-retries',
          requiresSession: true,
          contextVersion: contextVersion,
          jsonBody: {'expectedVersion': expectedVersion},
        ),
      ),
      202,
    );
  }

  @override
  Future<void> cancel(
    String requestId,
    String contextVersion,
    int expectedVersion,
  ) async {
    _scope(requestId, contextVersion);
    if (expectedVersion < 1) throw const CameraContractException();
    final result = await client.send(
      BackendRequest(
        method: 'DELETE',
        path: '/camera-requests/$requestId',
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: {'expectedVersion': expectedVersion},
      ),
    );
    if (result.status != 204) throw const CameraContractException();
  }

  @override
  Future<CameraCandidate> select(
    String requestId,
    String contextVersion,
    int expectedVersion,
    String candidateId,
  ) async {
    _scope(requestId, contextVersion);
    if (expectedVersion < 1 || !_uuid.hasMatch(candidateId)) {
      throw const CameraContractException();
    }
    final response = await client.send(
      BackendRequest(
        method: 'POST',
        path: '/camera-requests/$requestId/selections',
        requiresSession: true,
        contextVersion: contextVersion,
        jsonBody: {
          'expectedVersion': expectedVersion,
          'candidateId': candidateId,
        },
      ),
    );
    if (response.status != 201) throw const CameraContractException();
    final map = _map(response.data);
    if (map['requestId'] != requestId || map['candidateId'] != candidateId) {
      throw const CameraContractException();
    }
    return _candidate(map);
  }
}
