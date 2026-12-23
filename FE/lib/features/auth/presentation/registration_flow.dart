import 'package:flutter/foundation.dart';

import '../../../core/networking/backend_api_client.dart';
import '../domain/registration_repository.dart';

enum RegistrationPhase {
  idle,
  starting,
  otpPending,
  verifying,
  verified,
  completing,
  complete,
  policyChanged,
  outcomeUnknown,
}

final class RegistrationFlowState {
  const RegistrationFlowState(this.phase, {this.errorCode, this.accountId});
  final RegistrationPhase phase;
  final String? errorCode;
  final String? accountId;
}

/// Keeps the I01 continuation in memory only. UI owns all human policy actions.
final class RegistrationFlow extends ChangeNotifier {
  RegistrationFlow(this._repository);
  final RegistrationRepository _repository;
  RegistrationFlowState _state = const RegistrationFlowState(
    RegistrationPhase.idle,
  );
  RegistrationFlowState get state => _state;
  RegistrationAttempt? _attempt;
  String? _termsVersion, _privacyVersion;
  int _generation = 0;
  bool _disposed = false;
  bool _requestingOtp = false;

  void _set(RegistrationFlowState next) {
    if (_disposed) return;
    _state = next;
    notifyListeners();
  }

  Future<void> start({
    required String email,
    required String displayName,
    required String password,
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    if (_disposed || _state.phase != RegistrationPhase.idle) return;
    if (!termsAccepted ||
        !privacyAcknowledged ||
        termsVersion.isEmpty ||
        privacyVersion.isEmpty) {
      _set(
        const RegistrationFlowState(
          RegistrationPhase.idle,
          errorCode: 'POLICY_REQUIRED',
        ),
      );
      return;
    }
    final generation = ++_generation;
    _set(const RegistrationFlowState(RegistrationPhase.starting));
    try {
      final attempt = await _repository.start(
        email: email,
        displayName: displayName,
        password: password,
        termsVersion: termsVersion,
        privacyVersion: privacyVersion,
        termsAccepted: termsAccepted,
        privacyAcknowledged: privacyAcknowledged,
      );
      if (generation != _generation || _disposed) return;
      _attempt = attempt;
      _termsVersion = termsVersion;
      _privacyVersion = privacyVersion;
      _set(const RegistrationFlowState(RegistrationPhase.otpPending));
      _requestingOtp = true;
      try {
        await _repository.requestOtp(attempt);
      } catch (error) {
        if (generation == _generation && !_disposed) {
          _set(
            RegistrationFlowState(
              RegistrationPhase.otpPending,
              errorCode: _code(error),
            ),
          );
        }
      } finally {
        _requestingOtp = false;
      }
    } catch (error) {
      if (generation != _generation || _disposed) return;
      final policyChanged =
          error is BackendApiException && error.code == 'POLICY_CHANGED';
      _set(
        RegistrationFlowState(
          policyChanged
              ? RegistrationPhase.policyChanged
              : error is BackendApiException && error.outcomeUnknown
              ? RegistrationPhase.outcomeUnknown
              : RegistrationPhase.idle,
          errorCode: _code(error),
        ),
      );
    }
  }

  /// Explicit operator action only; there is no timer or automatic retry.
  Future<void> resendOtp() async {
    final attempt = _attempt;
    if (_disposed ||
        _requestingOtp ||
        _state.phase != RegistrationPhase.otpPending ||
        attempt == null) {
      return;
    }
    final generation = _generation;
    _requestingOtp = true;
    try {
      await _repository.requestOtp(attempt);
      if (generation == _generation && !_disposed) {
        _set(const RegistrationFlowState(RegistrationPhase.otpPending));
      }
    } catch (error) {
      if (generation == _generation && !_disposed) {
        _set(
          RegistrationFlowState(
            RegistrationPhase.otpPending,
            errorCode: _code(error),
          ),
        );
      }
    } finally {
      _requestingOtp = false;
    }
  }

  Future<void> verifyOtp(String code) async {
    final attempt = _attempt;
    if (_disposed ||
        _requestingOtp ||
        _state.phase != RegistrationPhase.otpPending ||
        attempt == null) {
      return;
    }
    final generation = _generation;
    _set(const RegistrationFlowState(RegistrationPhase.verifying));
    try {
      await _repository.verifyOtp(attempt, code);
      if (generation == _generation && !_disposed) {
        _set(const RegistrationFlowState(RegistrationPhase.verified));
      }
    } catch (error) {
      if (generation == _generation && !_disposed) {
        _set(
          RegistrationFlowState(
            RegistrationPhase.otpPending,
            errorCode: _code(error),
          ),
        );
      }
    }
  }

  Future<void> complete({
    required String termsVersion,
    required String privacyVersion,
    required bool termsAccepted,
    required bool privacyAcknowledged,
  }) async {
    final attempt = _attempt;
    if (_disposed ||
        _state.phase != RegistrationPhase.verified ||
        attempt == null) {
      return;
    }
    if (!termsAccepted ||
        !privacyAcknowledged ||
        termsVersion != _termsVersion ||
        privacyVersion != _privacyVersion) {
      _clearContinuation();
      _set(
        const RegistrationFlowState(
          RegistrationPhase.policyChanged,
          errorCode: 'POLICY_CHANGED_LOCAL',
        ),
      );
      return;
    }
    final generation = _generation;
    _set(const RegistrationFlowState(RegistrationPhase.completing));
    try {
      final accountId = await _repository.complete(
        attempt,
        termsVersion: termsVersion,
        privacyVersion: privacyVersion,
        termsAccepted: termsAccepted,
        privacyAcknowledged: privacyAcknowledged,
      );
      if (generation != _generation || _disposed) return;
      _clearContinuation();
      _set(
        RegistrationFlowState(RegistrationPhase.complete, accountId: accountId),
      );
    } catch (error) {
      if (generation != _generation || _disposed) return;
      if (error is BackendApiException && error.code == 'POLICY_CHANGED') {
        _clearContinuation();
        _set(
          const RegistrationFlowState(
            RegistrationPhase.policyChanged,
            errorCode: 'POLICY_CHANGED',
          ),
        );
      } else if (error is BackendApiException && error.outcomeUnknown) {
        _clearContinuation();
        _set(
          RegistrationFlowState(
            RegistrationPhase.outcomeUnknown,
            errorCode: _code(error),
          ),
        );
      } else {
        _set(
          RegistrationFlowState(
            RegistrationPhase.verified,
            errorCode: _code(error),
          ),
        );
      }
    }
  }

  void cancel() {
    if (_disposed) return;
    ++_generation;
    _clearContinuation();
    _requestingOtp = false;
    _set(const RegistrationFlowState(RegistrationPhase.idle));
  }

  void _clearContinuation() {
    _attempt = null;
    _termsVersion = null;
    _privacyVersion = null;
  }

  static String _code(Object error) => error is BackendApiException
      ? (error.code ?? error.kind.name)
      : 'REGISTRATION_UNAVAILABLE';

  @override
  void dispose() {
    ++_generation;
    _clearContinuation();
    _disposed = true;
    super.dispose();
  }
}
