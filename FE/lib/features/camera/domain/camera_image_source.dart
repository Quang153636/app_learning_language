import 'dart:typed_data';

final class CapturedCameraImage {
  const CapturedCameraImage(this.bytes, this.mediaType);
  final Uint8List bytes;
  final String mediaType;
}

final class CameraCaptureException implements Exception {
  const CameraCaptureException();
}

abstract interface class CameraImageSource {
  Future<CapturedCameraImage?> capture();
}
