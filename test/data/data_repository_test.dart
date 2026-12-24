import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/data/data_repository.dart';
import 'package:keynest/data/database_service.dart';
import 'package:keynest/models/identity_account.dart';
import 'package:keynest/models/vault_item.dart';
import 'package:keynest/security/crypto_service.dart';
import 'package:keynest/security/key_utils.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const fastKdf = KdfParams(memoryKb: 256, iterations: 1, parallelism: 1);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DatabaseService db;
  late DataRepository repo;
  late Uint8List dek;

  setUp(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = DatabaseService();
    await db.open(pathOverride: inMemoryDatabasePath);
    dek = SecureRandom.bytes(32);
    repo = DataRepository(
      database: db,
      crypto: CryptoService(kdf: fastKdf),
      dek: dek,
    );
  });

  tearDown(() async {
    await db.close();
  });

  VaultItem sampleItem(String id, {String title = 'GitHub'}) => VaultItem(
    id: id,
    type: VaultItemType.password,
    favorite: true,
    createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000100000),
    lastAccessedAt: DateTime.fromMillisecondsSinceEpoch(1700000200000),
    title: title,
    username: 'alex@example.com',
    secret: 'kN9#vQ2!mX8pL4@zW7',
    url: 'https://github.com',
    notes: 'note text',
    folder: 'Development',
    tags: const ['2FA', 'SSH'],
  );

  test('saves and loads vault items', () async {
    await repo.saveItem(sampleItem('item-1'));
    final items = await repo.listItems();
    expect(items.length, 1);
    final item = items.single;
    expect(item.id, 'item-1');
    expect(item.title, 'GitHub');
    expect(item.secret, 'kN9#vQ2!mX8pL4@zW7');
    expect(item.favorite, isTrue);
    expect(item.folder, 'Development');
    expect(item.tags, ['2FA', 'SSH']);
    expect(item.lastAccessedAt?.millisecondsSinceEpoch, 1700000200000);
    expect(repo.skippedRecords, 0);
  });

  test('updates an existing item in place', () async {
    await repo.saveItem(sampleItem('item-1'));
    await repo.saveItem(sampleItem('item-1', title: 'GitHub Work'));
    final items = await repo.listItems();
    expect(items.length, 1);
    expect(items.single.title, 'GitHub Work');
  });

  test('deletes items and accounts', () async {
    await repo.saveItem(sampleItem('item-1'));
    await repo.saveItem(sampleItem('item-2', title: 'GitLab'));
    await repo.deleteItem('item-1');
    final items = await repo.listItems();
    expect(items.map((e) => e.id), ['item-2']);
  });

  test('stores only ciphertext in SQLite rows', () async {
    await repo.saveItem(sampleItem('item-1'));
    final rows = await db.db.query('vault_items');
    expect(rows.length, 1);
    final row = rows.single;
    final cipherText = String.fromCharCodes(row['ciphertext'] as List<int>);
    expect(cipherText, isNot(contains('GitHub')));
    expect(cipherText, isNot(contains('kN9#vQ2!mX8pL4@zW7')));
    expect(cipherText, isNot(contains('alex@example.com')));
    expect(row['ciphertext'], isA<List<int>>());
    expect((row['nonce'] as List<int>).length, 12);
    expect((row['mac'] as List<int>).length, 16);
  });

  test('skips records that cannot be decrypted with this key', () async {
    await repo.saveItem(sampleItem('item-1'));
    await repo.saveItem(sampleItem('item-2', title: 'GitLab'));

    // Simulate a record written with a different vault key.
    final otherKey = SecureRandom.bytes(32);
    final otherBlob = await CryptoService(kdf: fastKdf)
        .encryptJson({'title': 'Alien'}, otherKey);
    await db.db.insert('vault_items', {
      'id': 'alien',
      'type': 'password',
      'favorite': 0,
      'created_at': 1,
      'updated_at': 2,
      'last_accessed_at': null,
      'nonce': otherBlob.nonce,
      'mac': otherBlob.mac,
      'ciphertext': otherBlob.ciphertext,
    });

    final items = await repo.listItems();
    expect(items.map((e) => e.id).toSet(), {'item-1', 'item-2'});
    expect(repo.skippedRecords, 1);
  });

  test('saves, loads and deletes identity accounts', () async {
    final account = IdentityAccount(
      id: 'acc-1',
      createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000300000),
      serviceName: 'GitHub',
      username: 'alex@example.com',
      category: IdentityCategory.developer,
      status: AccountStatus.active,
      linkedVaultIds: const ['item-1'],
      emails: const ['alex@example.com'],
      twoFactorEnabled: true,
      twoFactorMethod: 'Hardware key + TOTP',
      recoveryEmail: 'recovery@example.com',
      recoveryMethods: const ['Backup codes'],
      backupCodes: '1111-2222 3333-4444',
    );
    await repo.saveAccount(account);
    final accounts = await repo.listAccounts();
    expect(accounts.single.serviceName, 'GitHub');
    expect(accounts.single.twoFactorEnabled, isTrue);
    expect(accounts.single.linkedVaultIds, ['item-1']);
    expect(accounts.single.backupCodes, '1111-2222 3333-4444');

    final rows = await db.db.query('identity_accounts');
    final cipherText = String.fromCharCodes(
      rows.single['ciphertext'] as List<int>,
    );
    expect(cipherText, isNot(contains('GitHub')));
    expect(cipherText, isNot(contains('recovery@example.com')));

    await repo.deleteAccount('acc-1');
    expect(await repo.listAccounts(), isEmpty);
  });

  test('replaceAll swaps items and accounts atomically for restore', () async {
    await repo.saveItem(sampleItem('old-item'));
    await repo.replaceAll(
      items: [sampleItem('new-item', title: 'Restored')],
      accounts: [
        IdentityAccount(
          id: 'new-acc',
          createdAt: DateTime.fromMillisecondsSinceEpoch(1),
          updatedAt: DateTime.fromMillisecondsSinceEpoch(2),
          serviceName: 'Restored Service',
        ),
      ],
    );
    final items = await repo.listItems();
    expect(items.map((e) => e.id), ['new-item']);
    expect(items.single.title, 'Restored');
    final accounts = await repo.listAccounts();
    expect(accounts.single.serviceName, 'Restored Service');
  });

  test('metadata is stored and read back', () async {
    await db.setMeta('kdf_salt', 'abc');
    expect(await db.getMeta('kdf_salt'), 'abc');
    expect(await db.getMeta('missing'), isNull);
    await db.setMeta('kdf_salt', 'def');
    expect(await db.getMeta('kdf_salt'), 'def');
  });
}
