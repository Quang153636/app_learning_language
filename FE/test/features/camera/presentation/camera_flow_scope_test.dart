import 'package:app_learning_language/features/camera/presentation/camera_flow_scope.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('D7 results only apply to the original account, session, environment and context', () {
    const origin = CameraFlowScope(
      'account-a',
      'session-a',
      'environment-a',
      '1',
    );
    expect(cameraFlowScopeMatches(origin, origin), isTrue);
    expect(
      cameraFlowScopeMatches(
        origin,
        const CameraFlowScope('account-b', 'session-a', 'environment-a', '1'),
      ),
      isFalse,
    );
    expect(
      cameraFlowScopeMatches(
        origin,
        const CameraFlowScope('account-a', 'session-b', 'environment-a', '1'),
      ),
      isFalse,
    );
    expect(
      cameraFlowScopeMatches(
        origin,
        const CameraFlowScope('account-a', 'session-a', 'environment-b', '1'),
      ),
      isFalse,
    );
    expect(
      cameraFlowScopeMatches(
        origin,
        const CameraFlowScope('account-a', 'session-a', 'environment-a', '2'),
      ),
      isFalse,
    );
  });
}
