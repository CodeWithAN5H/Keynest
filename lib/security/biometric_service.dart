import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Thin wrapper around local_auth (fingerprint/face on Android, Windows Hello
/// on Windows).
class BiometricService {
  BiometricService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      if (!Platform.isAndroid &&
          !Platform.isWindows &&
          !Platform.isIOS &&
          !Platform.isMacOS) {
        return false;
      }
      final supported = await _auth.isDeviceSupported();
      if (!supported) return false;
      if (Platform.isAndroid) {
        return await _auth.canCheckBiometrics;
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
        sensitiveTransaction: false,
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }
}
