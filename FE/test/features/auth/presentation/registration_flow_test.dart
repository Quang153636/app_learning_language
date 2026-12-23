import 'dart:async';

import 'package:app_learning_language/core/networking/backend_api_client.dart';
import 'package:app_learning_language/features/auth/domain/registration_repository.dart';
import 'package:app_learning_language/features/auth/presentation/registration_flow.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'human Terms and Privacy actions are both required before I01',
    () async {
      final repository = _RegistrationRepository();
      final flow = RegistrationFlow(repository);
      await flow.start(
        email: 'synthetic@example.test',
        displayName: 'Synthetic',
        password: 'synthetic secret',
        termsVersion: 'terms-v2',
        privacyVersion: 'privacy-v2',
        termsAccepted: true,
        privacyAcknowledged: false,
      );
      expect(repository.calls, isEmpty);
      expect(flow.state.phase, RegistrationPhase.idle);
      expect(flow.state.errorCode, 'POLICY_REQUIRED');
    },
  );

  test('Backend policy change at I01 stops the continuation', () async {
    final repository = _RegistrationRepository()
      ..startError = const BackendApiException(
        kind: BackendFailureKind.conflict,
        code: 'POLICY_CHANGED',
      );
    final flow = RegistrationFlow(repository);
    await _start(flow);
    expect(flow.state.phase, RegistrationPhase.policyChanged);
    expect(flow.state.errorCode, 'POLICY_CHANGED');
    await _start(flow);
    expect(repository.calls, ['I01']);
  });

  test(
    'I01 then I03, wrong OTP then valid OTP and I05 require one continuation',
    () async {
      final repository = _RegistrationRepository();
      final flow = RegistrationFlow(repository);
      await _start(flow);
      expect(repository.calls, ['I01', 'I03']);
      expect(flow.state.phase, RegistrationPhase.otpPending);

      repository.verifyError = const BackendApiException(
        kind: BackendFailureKind.invalidRequest,
        code: 'OTP_INVALID_OR_EXPIRED',
      );
      await flow.verifyOtp('000000');
      expect(flow.state.phase, RegistrationPhase.otpPending);
      expect(flow.state.errorCode, 'OTP_INVALID_OR_EXPIRED');
      repository.verifyError = null;
      await flow.verifyOtp('123456');
      expect(flow.state.phase, RegistrationPhase.verified);
      await flow.complete(
        termsVersion: 'terms-v2',
        privacyVersion: 'privacy-v2',
        termsAccepted: true,
        privacyAcknowledged: true,
      );
      expect(repository.calls, ['I01', 'I03', 'I04', 'I04', 'I05']);
      expect(flow.state.phase, RegistrationPhase.complete);
      expect(flow.state.accountId, '22222222-2222-4222-8222-222222222222');
    },
  );

  test('unknown I01 outcome stops without retry and late result after cancel is ignored', () async {
    final repository = _RegistrationRepository()
      ..startError = const BackendApiException(
        kind: BackendFailureKind.timeout,
        outcomeUnknown: true,
      );
    final flow = RegistrationFlow(repository);
    await _start(flow);
    expect(repository.calls, ['I01']);
    expect(flow.state.phase, RegistrationPhase.outcomeUnknown);

    final pending = Completer<RegistrationAttempt>();
    final second = _RegistrationRepository()..pendingStart = pending.future;
    final otherFlow = RegistrationFlow(second);
    final future = _start(otherFlow);
    otherFlow.cancel();
    pending.complete(
      const RegistrationAttempt(
        attemptId: '11111111-1111-4111-8111-111111111111',
        flowSecret: 'opaque',
      ),
    );
    await future;
    expect(second.calls, ['I01']);
    expect(otherFlow.state.phase, RegistrationPhase.idle);
  });

  test(
    'policy version change blocks I05 and simultaneous OTP requests collapse',
    () async {
      final pendingOtp = Completer<void>();
      final repository = _RegistrationRepository()
        ..pendingOtp = pendingOtp.future;
      final flow = RegistrationFlow(repository);
      final starting = _start(flow);
      await Future<void>.delayed(Duration.zero);
      final resend = flow.resendOtp();
      expect(repository.calls, ['I01', 'I03']);
      pendingOtp.complete();
      await resend;
      await starting;
      await flow.verifyOtp('123456');
      await flow.complete(
        termsVersion: 'terms-v3',
        privacyVersion: 'privacy-v2',
        termsAccepted: true,
        privacyAcknowledged: true,
      );
      expect(repository.calls, ['I01', 'I03', 'I04']);
      expect(flow.state.errorCode, 'POLICY_CHANGED_LOCAL');
    },
  );
}

Future<void> _start(RegistrationFlow flow) => flow.start(
  email: 'synthetic@example.test',
  displayName: 'Synthetic',
  password: 'synthetic secret',
  termsVersion: 'terms-v2',
  privacyVersion: 'privacy-v2',
  termsAccepted: true,
  privacyAcknowledged: true,
);

class _RegistrationRepository implements RegistrationRepository {
  final calls = <String>[];
  BackendApiException? startError, verifyError;
  Future<RegistrationAttempt>? pendingStart;
  Future<void>? pendingOtp;
  @override
  Future<RegistrationAttempt> start({
    required String email,
    required String displayName,
    required String password,
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    calls.add('I01');
    if (startError != null) throw startError!;
    return pendingStart ??
        const RegistrationAttempt(
          attemptId: '11111111-1111-4111-8111-111111111111',
          flowSecret: 'opaque',
        );
  }

  @override
  Future<void> requestOtp(RegistrationAttempt attempt) async {
    calls.add('I03');
    await pendingOtp;
  }

  @override
  Future<void> verifyOtp(RegistrationAttempt attempt, String code) async {
    calls.add('I04');
    if (verifyError != null) throw verifyError!;
  }

  @override
  Future<String> complete(
    RegistrationAttempt attempt, {
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    calls.add('I05');
    return '22222222-2222-4222-8222-222222222222';
  }
}
