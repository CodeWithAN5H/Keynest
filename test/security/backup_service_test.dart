import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/models/identity_account.dart';
import 'package:keynest/models/vault_item.dart';
import 'package:keynest/security/backup_service.dart';
import 'package:keynest/security/crypto_service.dart';

const fastKdf = KdfParams(memoryKb: 256, iterations: 1, parallelism: 1);

void main() {
  final service = BackupService(CryptoService(kdf: fastKdf));

  final items = [
    VaultItem(
      id: 'item-1',
      type: VaultItemType.password,
      favorite: true,
      createdAt: DateTime.fromMillisecondsSinceEpoch(1700000000000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000100000),
      title: 'GitHub',
      username: 'alex@example.com',
      secret: 'kN9#vQ2!mX8pL4@zW7',
      url: 'https://github.com',
      notes: 'Recovery codes in vault',
      folder: 'Development',
      tags: const ['2FA', 'SSH'],
    ),
    VaultItem(
      id: 'item-2',
      type: VaultItemType.note,
      createdAt: DateTime.fromMillisecondsSinceEpoch(1700000200000),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(1700000200000),
      title: 'NAS passphrase',
      secret: 'vault-nas-8841',
      folder: 'Infrastructure',
    ),
  ];

  final accounts = [
    IdentityAccount(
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
    ),
  ];

  test('creates an encrypted backup and restores it', () async {
    final bytes = await service.createBackup(
      items: items,
      accounts: accounts,
      passphrase: 'backup-passphrase-1',
    );
    final text = utf8.decode(bytes);
    expect(text, contains('keynest-backup'));
    expect(text, isNot(contains('kN9#vQ2!mX8pL4@zW7')));
    expect(text, isNot(contains('NAS passphrase')));
    expect(text, isNot(contains('alex@example.com')));

    final payload = await service.readBackup(bytes, 'backup-passphrase-1');
    expect(payload.items.length, 2);
    expect(payload.accounts.length, 1);
    final github = payload.items.firstWhere((e) => e.id == 'item-1');
    expect(github.title, 'GitHub');
    expect(github.secret, 'kN9#vQ2!mX8pL4@zW7');
    expect(github.favorite, isTrue);
    expect(github.tags, ['2FA', 'SSH']);
    expect(github.folder, 'Development');
    expect(github.updatedAt.millisecondsSinceEpoch, 1700000100000);
    final account = payload.accounts.single;
    expect(account.serviceName, 'GitHub');
    expect(account.twoFactorEnabled, isTrue);
    expect(account.linkedVaultIds, ['item-1']);
    expect(account.backupCodes, '1111-2222 3333-4444');
  });

  test('rejects a wrong backup passphrase', () async {
    final bytes = await service.createBackup(
      items: items,
      accounts: accounts,
      passphrase: 'backup-passphrase-1',
    );
    expect(
      () => service.readBackup(bytes, 'wrong-passphrase'),
      throwsA(isA<BackupException>()),
    );
  });

  test('rejects files that are not Keynest backups', () async {
    expect(
      () => service.readBackup(
        Uint8List.fromList(utf8.encode('hello world')),
        'x',
      ),
      throwsA(isA<BackupException>()),
    );
    expect(
      () => service.readBackup(
        Uint8List.fromList(utf8.encode(jsonEncode({'format': 'other'}))),
        'x',
      ),
      throwsA(isA<BackupException>()),
    );
  });

  test('rejects tampered backup ciphertext', () async {
    final bytes = await service.createBackup(
      items: items,
      accounts: accounts,
      passphrase: 'backup-passphrase-1',
    );
    final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    final cipher = base64Decode(envelope['ciphertext'] as String);
    cipher[0] = cipher[0] ^ 0xFF;
    envelope['ciphertext'] = base64Encode(cipher);
    final tampered = Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
    expect(
      () => service.readBackup(tampered, 'backup-passphrase-1'),
      throwsA(isA<BackupException>()),
    );
  });

  test('rejects unsupported backup versions', () async {
    final bytes = await service.createBackup(
      items: items,
      accounts: accounts,
      passphrase: 'backup-passphrase-1',
    );
    final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    envelope['version'] = 99;
    final modified = Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
    expect(
      () => service.readBackup(modified, 'backup-passphrase-1'),
      throwsA(isA<BackupException>()),
    );
  });

  test('rejects dangerous KDF parameters in a tampered file', () async {
    final bytes = await service.createBackup(
      items: items,
      accounts: accounts,
      passphrase: 'backup-passphrase-1',
    );
    final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    (envelope['kdf'] as Map<String, dynamic>)['memoryKb'] = 10 * 1024 * 1024;
    final modified = Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
    expect(
      () => service.readBackup(modified, 'backup-passphrase-1'),
      throwsA(isA<BackupException>()),
    );
  });

  test('handles an empty vault backup', () async {
    final bytes = await service.createBackup(
      items: const [],
      accounts: const [],
      passphrase: 'backup-passphrase-1',
    );
    final payload = await service.readBackup(bytes, 'backup-passphrase-1');
    expect(payload.items, isEmpty);
    expect(payload.accounts, isEmpty);
  });
}
