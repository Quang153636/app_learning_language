import 'package:app_learning_language/features/camera/presentation/camera_detection_status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('unregistered device image explains the local fixture limit', () {
    expect(
      cameraDetectionStatus('FAILED', 'DEVELOPMENT_FIXTURE_UNAVAILABLE'),
      'Ảnh chưa đăng ký trong fixture local. Hãy chọn Ảnh mẫu local để kiểm thử nhận diện.',
    );
  });

  test('retake after unregistered image opens a new source choice', () {
    expect(
      cameraShouldCaptureNewImage(
        'FAILED',
        'DEVELOPMENT_FIXTURE_UNAVAILABLE',
        false,
      ),
      isTrue,
    );
    expect(
      cameraShouldCaptureNewImage('FAILED', 'AI_UNAVAILABLE', false),
      isFalse,
    );
  });
}
