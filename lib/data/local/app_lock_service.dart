import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

/// Wraps OS biometric / device-passcode authentication (Face ID, Touch ID,
/// Android Fingerprint / PIN) with safe fallback in headless tests.
class AppLockService {
  AppLockService({LocalAuthentication? auth})
      : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  bool get _isSupportedPlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  /// Returns whether this device has biometrics or a system PIN/passcode set up.
  Future<bool> isDeviceSupported() async {
    if (!_isSupportedPlatform) return false;
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Prompts the user for Face ID, fingerprint, or system device passcode.
  Future<bool> authenticate({required String localizedReason}) async {
    if (!_isSupportedPlatform) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      return await _auth.authenticate(
        localizedReason: localizedReason,
        biometricOnly: false,
        sensitiveTransaction: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
