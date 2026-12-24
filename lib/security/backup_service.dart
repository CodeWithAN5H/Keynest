import 'dart:convert';
import 'dart:typed_data';

import '../models/identity_account.dart';
import '../models/vault_item.dart';
import 'crypto_service.dart';
import 'key_utils.dart';

class BackupException implements Exception {
  final String message;
  const BackupException(this.message);

  @override
  String toString() => message;
}

class BackupPayload {
  final List<VaultItem> items;
  final List<IdentityAccount> accounts;
  final DateTime exportedAt;

  const BackupPayload({
    required this.items,
    required this.accounts,
    required this.exportedAt,
  });

  int get totalRecords => items.length + accounts.length;
}

/// Creates and reads encrypted, passphrase-protected backup files.
///
/// Backup files use their own independent passphrase (separate from the
/// master password). The file is a JSON envelope with Argon2id parameters,
/// a random salt and an AES-256-GCM ciphertext.
class BackupService {
  BackupService(this._crypto);

  final CryptoService _crypto;

  static const String format = 'keynest-backup';
  static const int version = 1;
  static const String fileExtension = 'knbackup';

  Future<Uint8List> createBackup({
    required List<VaultItem> items,
    required List<IdentityAccount> accounts,
    required String passphrase,
    DateTime? now,
  }) async {
    final createdAt = now ?? DateTime.now();
    final salt = SecureRandom.bytes(16);
    final key = await _crypto.deriveKey(passphrase, salt);
    final payload = <String, dynamic>{
      'exportedAt': createdAt.millisecondsSinceEpoch,
      'items': items.map((e) => e.toBackupJson()).toList(),
      'accounts': accounts.map((e) => e.toBackupJson()).toList(),
    };
    final blob = await _crypto.encryptJson(payload, key);
    final envelope = <String, dynamic>{
      'format': format,
      'version': version,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'kdf': _crypto.kdf.toJson(),
      'salt': base64Encode(salt),
      'nonce': base64Encode(blob.nonce),
      'mac': base64Encode(blob.mac),
      'ciphertext': base64Encode(blob.ciphertext),
    };
    return Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(envelope)),
    );
  }

  Future<BackupPayload> readBackup(Uint8List bytes, String passphrase) async {
    Map<String, dynamic> envelope;
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      if (decoded is! Map) {
        throw const BackupException('This file is not a valid Keynest backup.');
      }
      envelope = Map<String, dynamic>.from(decoded);
    } catch (_) {
      throw const BackupException('This file is not a valid Keynest backup.');
    }
    if (envelope['format'] != format) {
      throw const BackupException('This file is not a keynest backup.');
    }
    final fileVersion = (envelope['version'] as num?)?.toInt() ?? 0;
    if (fileVersion != version) {
      throw BackupException(
        'Unsupported backup version ($fileVersion). Update Keynest and try again.',
      );
    }
    try {
      final kdf = KdfParams.fromJson(
        Map<String, dynamic>.from(envelope['kdf'] as Map),
      );
      if (kdf.memoryKb < 8 ||
          kdf.memoryKb > 512 * 1024 ||
          kdf.iterations < 1 ||
          kdf.iterations > 16 ||
          kdf.parallelism < 1 ||
          kdf.parallelism > 16) {
        throw const BackupException(
          'The backup file has invalid encryption parameters.',
        );
      }
      final salt = base64Decode(envelope['salt'] as String);
      final blob = EncryptedBlob(
        nonce: base64Decode(envelope['nonce'] as String),
        mac: base64Decode(envelope['mac'] as String),
        ciphertext: base64Decode(envelope['ciphertext'] as String),
      );
      final key = await _crypto.deriveKey(passphrase, salt, params: kdf);
      Uint8List clear;
      try {
        clear = await _crypto.decryptBytes(blob, key);
      } catch (_) {
        throw const BackupException(
          'The backup passphrase is wrong or the file is damaged.',
        );
      }
      final decoded = jsonDecode(utf8.decode(clear));
      if (decoded is! Map) {
        throw const BackupException('The backup contents are invalid.');
      }
      final items = <VaultItem>[];
      final rawItems = decoded['items'];
      if (rawItems is List) {
        for (final raw in rawItems) {
          if (raw is Map) {
            items.add(VaultItem.fromBackupJson(Map<String, dynamic>.from(raw)));
          }
        }
      }
      final accounts = <IdentityAccount>[];
      final rawAccounts = decoded['accounts'];
      if (rawAccounts is List) {
        for (final raw in rawAccounts) {
          if (raw is Map) {
            accounts.add(
              IdentityAccount.fromBackupJson(Map<String, dynamic>.from(raw)),
            );
          }
        }
      }
      final exportedAtMs = (decoded['exportedAt'] as num?)?.toInt() ?? 0;
      return BackupPayload(
        items: items,
        accounts: accounts,
        exportedAt: exportedAtMs > 0
            ? DateTime.fromMillisecondsSinceEpoch(exportedAtMs)
            : DateTime.fromMillisecondsSinceEpoch(0),
      );
    } on BackupException {
      rethrow;
    } catch (_) {
      throw const BackupException(
        'The backup file is corrupted and cannot be restored.',
      );
    }
  }
}
