import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores the vault key for biometric unlock in the platform secure store.
/// The key is only written after a successful biometric/device-credential
/// authentication.
class SecureKeyStore {
  SecureKeyStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const String _biometricKey = 'keynest.biometric.vault_key';

  Future<void> storeDek(Uint8List dek) =>
      _storage.write(key: _biometricKey, value: base64Encode(dek));

  Future<Uint8List?> readDek() async {
    try {
      final value = await _storage.read(key: _biometricKey);
      if (value == null || value.isEmpty) return null;
      return Uint8List.fromList(base64Decode(value));
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _biometricKey);
    } catch (_) {
      // Ignore platform errors when clearing.
    }
  }
}
