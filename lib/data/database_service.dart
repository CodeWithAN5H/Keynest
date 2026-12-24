import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart'
    show databaseFactory, Database, ConflictAlgorithm, OpenDatabaseOptions;
import 'package:sqflite_common_ffi/sqflite_ffi.dart'
    show sqfliteFfiInit, databaseFactoryFfi;

/// Opens and owns the local SQLite database.
///
/// SQLite stores only encrypted payloads for vault entries and identity
/// accounts. It is never treated as an encrypted database by itself.
class DatabaseService {
  Database? _database;
  String path = '';

  Database get db {
    final database = _database;
    if (database == null) throw StateError('Database is not open');
    return database;
  }

  bool get isOpen => _database != null;

  Future<void> open({String? pathOverride}) async {
    if (_database != null) return;
    if (!kIsWeb &&
        (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }
    if (pathOverride != null) {
      path = pathOverride;
    } else {
      final dir = await getApplicationSupportDirectory();
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      path = p.join(dir.path, 'keynest.db');
    }
    _database = await databaseFactory.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: _onCreate),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute(
      'CREATE TABLE kv_meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE vault_items ('
      'id TEXT PRIMARY KEY, '
      'type TEXT NOT NULL, '
      'favorite INTEGER NOT NULL DEFAULT 0, '
      'created_at INTEGER NOT NULL, '
      'updated_at INTEGER NOT NULL, '
      'last_accessed_at INTEGER, '
      'nonce BLOB NOT NULL, '
      'mac BLOB NOT NULL, '
      'ciphertext BLOB NOT NULL)',
    );
    await db.execute(
      'CREATE TABLE identity_accounts ('
      'id TEXT PRIMARY KEY, '
      'created_at INTEGER NOT NULL, '
      'updated_at INTEGER NOT NULL, '
      'nonce BLOB NOT NULL, '
      'mac BLOB NOT NULL, '
      'ciphertext BLOB NOT NULL)',
    );
  }

  Future<String?> getMeta(String key) async {
    final rows = await db.query(
      'kv_meta',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setMeta(String key, String value) async {
    await db.insert('kv_meta', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> close() async {
    await _database?.close();
    _database = null;
  }
}
