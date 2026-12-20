import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../domain/camera_image_source.dart';

final class DeviceCameraImageSource implements CameraImageSource {
  DeviceCameraImageSource({Future<XFile?> Function()? pick})
    : _pick =
          pick ??
          (() => ImagePicker().pickImage(
            source: ImageSource.camera,
            maxWidth: 2048,
            maxHeight: 2048,
            imageQuality: 85,
            requestFullMetadata: false,
          ));
  final Future<XFile?> Function() _pick;

  @override
  Future<CapturedCameraImage?> capture() async {
    final selected = await _pick();
    if (selected == null) return null;
    try {
      final bytes = await selected.readAsBytes();
      final jpeg =
          bytes.length >= 3 &&
          bytes[0] == 0xff &&
          bytes[1] == 0xd8 &&
          bytes[2] == 0xff;
      final png =
          bytes.length >= 8 &&
          bytes[0] == 0x89 &&
          bytes[1] == 0x50 &&
          bytes[2] == 0x4e &&
          bytes[3] == 0x47 &&
          bytes[4] == 0x0d &&
          bytes[5] == 0x0a &&
          bytes[6] == 0x1a &&
          bytes[7] == 0x0a;
      if (bytes.isEmpty || bytes.length > 8 * 1024 * 1024 || (!jpeg && !png)) {
        throw const CameraCaptureException();
      }
      return CapturedCameraImage(bytes, jpeg ? 'image/jpeg' : 'image/png');
    } finally {
      try {
        await File(selected.path).delete();
      } catch (_) {
        throw const CameraCaptureException();
      }
    }
  }
}

final class DebugSampleCameraImageSource implements CameraImageSource {
  const DebugSampleCameraImageSource({required this.enabled});
  final bool enabled;

  @override
  Future<CapturedCameraImage?> capture() async {
    if (!kDebugMode || !enabled) throw const CameraCaptureException();
    final data = await rootBundle.load(
      'assets/images/d7_synthetic_fixture.jpg',
    );
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    if (bytes.length != 18761 || bytes[0] != 0xff || bytes[1] != 0xd8) {
      throw const CameraCaptureException();
    }
    return CapturedCameraImage(bytes, 'image/jpeg');
  }
}
