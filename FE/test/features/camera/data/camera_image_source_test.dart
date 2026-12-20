import 'dart:io';

import 'package:app_learning_language/features/camera/data/camera_image_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('canceled hardware capture has no image to upload', () async {
    final source = DeviceCameraImageSource(pick: () async => null);
    expect(await source.capture(), isNull);
  });

  test(
    'reads one JPEG still then removes the temporary capture file',
    () async {
      final dir = await Directory.systemTemp.createTemp('d7-camera-');
      addTearDown(() => dir.delete(recursive: true));
      final path = '${dir.path}/capture.jpg';
      await File(path).writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);
      final source = DeviceCameraImageSource(pick: () async => XFile(path));
      final captured = await source.capture();
      expect(captured?.mediaType, 'image/jpeg');
      expect(captured?.bytes, [0xff, 0xd8, 0xff, 0xd9]);
      expect(await File(path).exists(), isFalse);
    },
  );

  test(
    'approved debug sample is a JPEG separate from hardware capture',
    () async {
      final source = DebugSampleCameraImageSource(enabled: true);
      final captured = await source.capture();
      expect(captured?.mediaType, 'image/jpeg');
      expect(captured?.bytes.length, 18761);
    },
  );
}
