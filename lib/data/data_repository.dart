import 'dart:typed_data';

import 'package:sqflite/sqflite.dart' show ConflictAlgorithm;

import '../models/identity_account.dart';
import '../models/vault_item.dart';
import '../security/crypto_service.dart';
import 'database_service.dart';

/// Encrypts and decrypts vault and identity records before they reach SQLite.
class DataRepository {
  DataRepository({
    required this.database,
    required this.crypto,
    required this.dek,
  });

  final DatabaseService database;
  final CryptoService crypto;
  final Uint8List dek;

  /// Number of records skipped because they could not be decrypted during the
  /// last load. Surfaced to the user by the app controller.
  int skippedRecords = 0;

  Future<List<VaultItem>> listItems() async {
    skippedRecords = 0;
    final rows = await database.db.query(
      'vault_items',
      orderBy: 'updated_at DESC',
    );
    final out = <VaultItem>[];
    for (final row in rows) {
      try {
        final payload = await crypto.decryptJson(
          EncryptedBlob(
            nonce: row['nonce'] as Uint8List,
            mac: row['mac'] as Uint8List,
            ciphertext: row['ciphertext'] as Uint8List,
          ),
          dek,
        );
        final lastAccessed = row['last_accessed_at'] as int?;
        out.add(
          VaultItem.fromPayload(
            id: row['id'] as String,
            type: vaultTypeFromString(row['type'] as String?),
            favorite: (row['favorite'] as int? ?? 0) == 1,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row['created_at'] as int,
            ),
            updatedAt: DateTime.fromMillisecondsSinceEpoch(
              row['updated_at'] as int,
            ),
            lastAccessedAt: lastAccessed == null
                ? null
                : DateTime.fromMillisecondsSinceEpoch(lastAccessed),
            payload: payload,
          ),
        );
      } catch (_) {
        skippedRecords++;
      }
    }
    return out;
  }

  Future<void> saveItem(VaultItem item) async {
    final blob = await crypto.encryptJson(item.toPayload(), dek);
    await database.db.insert('vault_items', {
      'id': item.id,
      'type': item.type.name,
      'favorite': item.favorite ? 1 : 0,
      'created_at': item.createdAt.millisecondsSinceEpoch,
      'updated_at': item.updatedAt.millisecondsSinceEpoch,
      'last_accessed_at': item.lastAccessedAt?.millisecondsSinceEpoch,
      'nonce': blob.nonce,
      'mac': blob.mac,
      'ciphertext': blob.ciphertext,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteItem(String id) async {
    await database.db.delete('vault_items', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<IdentityAccount>> listAccounts() async {
    final rows = await database.db.query(
      'identity_accounts',
      orderBy: 'updated_at DESC',
    );
    final out = <IdentityAccount>[];
    for (final row in rows) {
      try {
        final payload = await crypto.decryptJson(
          EncryptedBlob(
            nonce: row['nonce'] as Uint8List,
            mac: row['mac'] as Uint8List,
            ciphertext: row['ciphertext'] as Uint8List,
          ),
          dek,
        );
        out.add(
          IdentityAccount.fromPayload(
            id: row['id'] as String,
            createdAt: DateTime.fromMillisecondsSinceEpoch(
              row['created_at'] as int,
            ),
            updatedAt: DateTime.fromMillisecondsSinceEpoch(
              row['updated_at'] as int,
            ),
            payload: payload,
          ),
        );
      } catch (_) {
        skippedRecords++;
      }
    }
    return out;
  }

  Future<void> saveAccount(IdentityAccount account) async {
    final blob = await crypto.encryptJson(account.toPayload(), dek);
    await database.db.insert('identity_accounts', {
      'id': account.id,
      'created_at': account.createdAt.millisecondsSinceEpoch,
      'updated_at': account.updatedAt.millisecondsSinceEpoch,
      'nonce': blob.nonce,
      'mac': blob.mac,
      'ciphertext': blob.ciphertext,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> deleteAccount(String id) async {
    await database.db.delete(
      'identity_accounts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Replaces all items and accounts in one transaction (used by restore).
  Future<void> replaceAll({
    required List<VaultItem> items,
    required List<IdentityAccount> accounts,
  }) async {
    final itemRows = <Map<String, Object?>>[];
    for (final item in items) {
      final blob = await crypto.encryptJson(item.toPayload(), dek);
      itemRows.add({
        'id': item.id,
        'type': item.type.name,
        'favorite': item.favorite ? 1 : 0,
        'created_at': item.createdAt.millisecondsSinceEpoch,
        'updated_at': item.updatedAt.millisecondsSinceEpoch,
        'last_accessed_at': item.lastAccessedAt?.millisecondsSinceEpoch,
        'nonce': blob.nonce,
        'mac': blob.mac,
        'ciphertext': blob.ciphertext,
      });
    }
    final accountRows = <Map<String, Object?>>[];
    for (final account in accounts) {
      final blob = await crypto.encryptJson(account.toPayload(), dek);
      accountRows.add({
        'id': account.id,
        'created_at': account.createdAt.millisecondsSinceEpoch,
        'updated_at': account.updatedAt.millisecondsSinceEpoch,
        'nonce': blob.nonce,
        'mac': blob.mac,
        'ciphertext': blob.ciphertext,
      });
    }
    await database.db.transaction((txn) async {
      await txn.delete('vault_items');
      await txn.delete('identity_accounts');
      for (final row in itemRows) {
        await txn.insert(
          'vault_items',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      for (final row in accountRows) {
        await txn.insert(
          'identity_accounts',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }
}
