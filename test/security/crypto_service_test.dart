import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/security/crypto_service.dart';
import 'package:keynest/security/key_utils.dart';

const fastKdf = KdfParams(memoryKb: 256, iterations: 1, parallelism: 1);

void main() {
  final crypto = CryptoService(kdf: fastKdf);

  group('key derivation', () {
    test('is deterministic for the same password and salt', () async {
      final salt = Uint8List.fromList(List.filled(16, 7));
      final a = await crypto.deriveKey('correct horse battery staple', salt);
      final b = await crypto.deriveKey('correct horse battery staple', salt);
      expect(a, equals(b));
      expect(a.length, 32);
    });

    test('differs for different passwords and salts', () async {
      final salt1 = Uint8List.fromList(List.filled(16, 1));
      final salt2 = Uint8List.fromList(List.filled(16, 2));
      final a = await crypto.deriveKey('password-one', salt1);
      final b = await crypto.deriveKey('password-two', salt1);
      final c = await crypto.deriveKey('password-one', salt2);
      expect(a, isNot(equals(b)));
      expect(a, isNot(equals(c)));
    });
  });

  group('key wrapping', () {
    test('wraps and unwraps the data key', () async {
      final dek = SecureRandom.bytes(32);
      final salt = SecureRandom.bytes(16);
      final kek = await crypto.deriveKey('master-password', salt);
      final wrapped = await crypto.wrapKey(
        dek,
        kek,
        params: fastKdf,
        salt: salt,
      );
      final unwrapped = await crypto.unwrapKey(wrapped, 'master-password');
      expect(unwrapped, equals(dek));
    });

    test('returns null for a wrong password', () async {
      final dek = SecureRandom.bytes(32);
      final salt = SecureRandom.bytes(16);
      final kek = await crypto.deriveKey('master-password', salt);
      final wrapped = await crypto.wrapKey(
        dek,
        kek,
        params: fastKdf,
        salt: salt,
      );
      final unwrapped = await crypto.unwrapKey(wrapped, 'wrong-password');
      expect(unwrapped, isNull);
    });

    test('detects tampering with the wrapped key', () async {
      final dek = SecureRandom.bytes(32);
      final salt = SecureRandom.bytes(16);
      final kek = await crypto.deriveKey('master-password', salt);
      final wrapped = await crypto.wrapKey(
        dek,
        kek,
        params: fastKdf,
        salt: salt,
      );
      final tampered = wrapped.ciphertext;
      tampered[0] = tampered[0] ^ 0xFF;
      final broken = WrappedKey(
        kdf: wrapped.kdf,
        salt: wrapped.salt,
        nonce: wrapped.nonce,
        mac: wrapped.mac,
        ciphertext: tampered,
      );
      expect(await crypto.unwrapKey(broken, 'master-password'), isNull);
    });

    test('JSON round trip preserves the wrapped key', () async {
      final wrapped = WrappedKey(
        kdf: fastKdf,
        salt: SecureRandom.bytes(16),
        nonce: SecureRandom.bytes(12),
        mac: SecureRandom.bytes(16),
        ciphertext: SecureRandom.bytes(32),
      );
      final restored = WrappedKey.fromJson(
        Map<String, dynamic>.from(
          jsonDecode(jsonEncode(wrapped.toJson())) as Map,
        ),
      );
      expect(restored.salt, wrapped.salt);
      expect(restored.mac, wrapped.mac);
      expect(restored.ciphertext, wrapped.ciphertext);
      expect(restored.kdf.memoryKb, fastKdf.memoryKb);
    });

    test('recovery key wrap works with the normalised key', () async {
      final dek = SecureRandom.bytes(32);
      final recoveryKey = generateRecoveryKey();
      final salt = SecureRandom.bytes(16);
      final kek = await crypto.deriveKey(
        normalizeRecoveryKey(recoveryKey),
        salt,
      );
      final wrapped = await crypto.wrapKey(
        dek,
        kek,
        params: fastKdf,
        salt: salt,
      );
      final messyInput = ' ${recoveryKey.toLowerCase().replaceAll('-', ' ')} ';
      final unwrapped = await crypto.unwrapKey(
        wrapped,
        normalizeRecoveryKey(messyInput),
      );
      expect(unwrapped, equals(dek));
    });
  });

  group('authenticated encryption', () {
    test('encrypts and decrypts JSON', () async {
      final key = SecureRandom.bytes(32);
      final data = {
        'title': 'GitHub',
        'secret': 'kN9#vQ2!mX8pL4@zW7',
        'tags': ['2FA', 'SSH'],
      };
      final blob = await crypto.encryptJson(data, key);
      final decrypted = await crypto.decryptJson(blob, key);
      expect(decrypted['title'], 'GitHub');
      expect(decrypted['secret'], 'kN9#vQ2!mX8pL4@zW7');
      expect(decrypted['tags'], ['2FA', 'SSH']);
    });

    test('never stores plaintext in the ciphertext', () async {
      final key = SecureRandom.bytes(32);
      final blob = await crypto.encryptJson({
        'secret': 'SuperSecretValue',
      }, key);
      expect(
        utf8.decode(blob.ciphertext, allowMalformed: true),
        isNot(contains('SuperSecretValue')),
      );
    });

    test('uses a fresh nonce per encryption', () async {
      final key = SecureRandom.bytes(32);
      final a = await crypto.encryptJson({'x': 1}, key);
      final b = await crypto.encryptJson({'x': 1}, key);
      expect(a.nonce, isNot(equals(b.nonce)));
      expect(a.ciphertext, isNot(equals(b.ciphertext)));
    });

    test('fails with the wrong key', () async {
      final blob = await crypto.encryptJson({'x': 1}, SecureRandom.bytes(32));
      expect(
        () => crypto.decryptJson(blob, SecureRandom.bytes(32)),
        throwsA(isA<DecryptionException>()),
      );
    });

    test('fails when the ciphertext is modified', () async {
      final key = SecureRandom.bytes(32);
      final blob = await crypto.encryptJson({'x': 'value'}, key);
      final tampered = Uint8List.fromList(blob.ciphertext);
      tampered[0] = tampered[0] ^ 0x01;
      final broken = EncryptedBlob(
        nonce: blob.nonce,
        mac: blob.mac,
        ciphertext: tampered,
      );
      expect(
        () => crypto.decryptJson(broken, key),
        throwsA(isA<DecryptionException>()),
      );
    });

    test('fails when the MAC is modified', () async {
      final key = SecureRandom.bytes(32);
      final blob = await crypto.encryptJson({'x': 'value'}, key);
      final tamperedMac = Uint8List.fromList(blob.mac);
      tamperedMac[0] = tamperedMac[0] ^ 0x01;
      final broken = EncryptedBlob(
        nonce: blob.nonce,
        mac: tamperedMac,
        ciphertext: blob.ciphertext,
      );
      expect(
        () => crypto.decryptJson(broken, key),
        throwsA(isA<DecryptionException>()),
      );
    });
  });
}
