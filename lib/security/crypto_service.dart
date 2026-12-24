import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Argon2id parameters stored alongside every wrapped key so they can evolve.
class KdfParams {
  final int memoryKb;
  final int iterations;
  final int parallelism;

  const KdfParams({
    required this.memoryKb,
    required this.iterations,
    required this.parallelism,
  });

  /// 19 MiB, 2 iterations, 1 lane (OWASP-style baseline).
  static const KdfParams defaults = KdfParams(
    memoryKb: 19456,
    iterations: 2,
    parallelism: 1,
  );

  Map<String, dynamic> toJson() => {
    'memoryKb': memoryKb,
    'iterations': iterations,
    'parallelism': parallelism,
  };

  factory KdfParams.fromJson(Map<String, dynamic> json) => KdfParams(
    memoryKb: (json['memoryKb'] as num?)?.toInt() ?? 19456,
    iterations: (json['iterations'] as num?)?.toInt() ?? 2,
    parallelism: (json['parallelism'] as num?)?.toInt() ?? 1,
  );
}

/// A data encryption key (or recovery key) wrapped with a key derived from a
/// password via Argon2id and encrypted with AES-256-GCM.
class WrappedKey {
  final KdfParams kdf;
  final Uint8List salt;
  final Uint8List nonce;
  final Uint8List mac;
  final Uint8List ciphertext;

  const WrappedKey({
    required this.kdf,
    required this.salt,
    required this.nonce,
    required this.mac,
    required this.ciphertext,
  });

  Map<String, dynamic> toJson() => {
    'kdf': kdf.toJson(),
    'salt': base64Encode(salt),
    'nonce': base64Encode(nonce),
    'mac': base64Encode(mac),
    'ciphertext': base64Encode(ciphertext),
  };

  factory WrappedKey.fromJson(Map<String, dynamic> json) => WrappedKey(
    kdf: KdfParams.fromJson(Map<String, dynamic>.from(json['kdf'] as Map)),
    salt: base64Decode(json['salt'] as String),
    nonce: base64Decode(json['nonce'] as String),
    mac: base64Decode(json['mac'] as String),
    ciphertext: base64Decode(json['ciphertext'] as String),
  );
}

/// Result of an authenticated encryption operation.
class EncryptedBlob {
  final Uint8List nonce;
  final Uint8List mac;
  final Uint8List ciphertext;

  const EncryptedBlob({
    required this.nonce,
    required this.mac,
    required this.ciphertext,
  });

  Map<String, dynamic> toJson() => {
    'nonce': base64Encode(nonce),
    'mac': base64Encode(mac),
    'ciphertext': base64Encode(ciphertext),
  };

  factory EncryptedBlob.fromJson(Map<String, dynamic> json) => EncryptedBlob(
    nonce: base64Decode(json['nonce'] as String),
    mac: base64Decode(json['mac'] as String),
    ciphertext: base64Decode(json['ciphertext'] as String),
  );
}

class DecryptionException implements Exception {
  final String message;
  const DecryptionException([this.message = 'Data could not be decrypted.']);

  @override
  String toString() => 'DecryptionException: $message';
}

/// Key derivation, key wrapping and authenticated encryption.
///
/// Uses only established algorithms from the `cryptography` package:
/// Argon2id for key derivation and AES-256-GCM for authenticated encryption.
class CryptoService {
  CryptoService({this.kdf = KdfParams.defaults});

  final KdfParams kdf;

  static final AesGcm _aead = AesGcm.with256bits();

  Future<Uint8List> deriveKey(
    String password,
    Uint8List salt, {
    KdfParams? params,
  }) async {
    final p = params ?? kdf;
    final argon2 = Argon2id(
      memory: p.memoryKb,
      iterations: p.iterations,
      parallelism: p.parallelism,
      hashLength: 32,
    );
    final key = await argon2.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    return Uint8List.fromList(await key.extractBytes());
  }

  Future<WrappedKey> wrapKey(
    Uint8List keyBytes,
    Uint8List kek, {
    required KdfParams params,
    required Uint8List salt,
  }) async {
    final box = await _aead.encrypt(keyBytes, secretKey: SecretKey(kek));
    return WrappedKey(
      kdf: params,
      salt: salt,
      nonce: Uint8List.fromList(box.nonce),
      mac: Uint8List.fromList(box.mac.bytes),
      ciphertext: Uint8List.fromList(box.cipherText),
    );
  }

  /// Returns the unwrapped key bytes, or `null` when the password is wrong.
  Future<Uint8List?> unwrapKey(WrappedKey wrapped, String password) async {
    final kek = await deriveKey(password, wrapped.salt, params: wrapped.kdf);
    try {
      final clear = await _aead.decrypt(
        SecretBox(
          wrapped.ciphertext,
          nonce: wrapped.nonce,
          mac: Mac(wrapped.mac),
        ),
        secretKey: SecretKey(kek),
      );
      return Uint8List.fromList(clear);
    } catch (_) {
      return null;
    }
  }

  Future<EncryptedBlob> encryptBytes(List<int> clear, Uint8List key) async {
    final box = await _aead.encrypt(clear, secretKey: SecretKey(key));
    return EncryptedBlob(
      nonce: Uint8List.fromList(box.nonce),
      mac: Uint8List.fromList(box.mac.bytes),
      ciphertext: Uint8List.fromList(box.cipherText),
    );
  }

  Future<Uint8List> decryptBytes(EncryptedBlob blob, Uint8List key) async {
    try {
      final clear = await _aead.decrypt(
        SecretBox(blob.ciphertext, nonce: blob.nonce, mac: Mac(blob.mac)),
        secretKey: SecretKey(key),
      );
      return Uint8List.fromList(clear);
    } catch (_) {
      throw const DecryptionException();
    }
  }

  Future<EncryptedBlob> encryptJson(Map<String, dynamic> data, Uint8List key) {
    return encryptBytes(utf8.encode(jsonEncode(data)), key);
  }

  Future<Map<String, dynamic>> decryptJson(
    EncryptedBlob blob,
    Uint8List key,
  ) async {
    final clear = await decryptBytes(blob, key);
    try {
      final decoded = jsonDecode(utf8.decode(clear));
      if (decoded is! Map) throw const FormatException('Expected an object');
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      throw const DecryptionException('Decrypted data is not valid JSON.');
    }
  }
}
