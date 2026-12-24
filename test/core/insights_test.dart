import 'package:flutter_test/flutter_test.dart';
import 'package:keynest/core/insights.dart';
import 'package:keynest/models/identity_account.dart';
import 'package:keynest/models/vault_item.dart';

void main() {
  final now = DateTime(2026, 12, 24);

  VaultItem password(String id, String secret) => VaultItem(
    id: id,
    type: VaultItemType.password,
    createdAt: now,
    updatedAt: now,
    title: 'Entry $id',
    secret: secret,
  );

  IdentityAccount account(
    String id, {
    bool twoFactor = true,
    String recovery = 'backup@example.com',
    String backupCodes = '1111 2222',
    AccountStatus status = AccountStatus.active,
    List<String> linked = const [],
  }) => IdentityAccount(
    id: id,
    createdAt: now,
    updatedAt: now,
    serviceName: 'Service $id',
    twoFactorEnabled: twoFactor,
    recoveryEmail: recovery,
    backupCodes: backupCodes,
    status: status,
    linkedVaultIds: linked,
  );

  test('empty vault has a perfect score and no reminders', () {
    final insights = SecurityInsights.compute(
      items: const [],
      accounts: const [],
      hasBackup: false,
    );
    expect(insights.score, 100);
    expect(insights.reminders, isEmpty);
    expect(insights.healthLabel, 'Healthy');
  });

  test('detects weak and reused passwords', () {
    final insights = SecurityInsights.compute(
      items: [
        password('a', 'password1'),
        password('b', 'Xk9#mP2!vQ7@zL4\$wR8&'),
        password('c', 'Xk9#mP2!vQ7@zL4\$wR8&'),
      ],
      accounts: const [],
      hasBackup: false,
    );
    expect(insights.weakPasswords, 1);
    expect(insights.reusedPasswords, 2);
    expect(insights.hasVaultIssues, isTrue);
    expect(insights.score, lessThan(100));
    expect(insights.reminders.any((r) => r.contains('weak')), isTrue);
    expect(insights.reminders.any((r) => r.contains('reuse')), isTrue);
  });

  test('detects accounts missing 2FA, recovery and backup codes', () {
    final insights = SecurityInsights.compute(
      items: const [],
      accounts: [
        account('1', twoFactor: false, recovery: '', backupCodes: ''),
        account('2'),
      ],
      hasBackup: true,
    );
    expect(insights.accountsWithout2fa, 1);
    expect(insights.accountsMissingRecovery, 1);
    expect(insights.accountsWithoutBackupCodes, 1);
    expect(insights.accountsNeedingReview, 0);
    expect(insights.hasIdentityIssues, isTrue);
  });

  test('closed accounts are ignored in insights', () {
    final insights = SecurityInsights.compute(
      items: const [],
      accounts: [
        account(
          '1',
          twoFactor: false,
          recovery: '',
          backupCodes: '',
          status: AccountStatus.closed,
        ),
      ],
      hasBackup: true,
    );
    expect(insights.accountsWithout2fa, 0);
    expect(insights.accountsMissingRecovery, 0);
    expect(insights.score, 100);
  });

  test('flags accounts linked to weak or reused passwords', () {
    final insights = SecurityInsights.compute(
      items: [
        password('a', 'abc123'),
        password('b', 'Reused#Passw0rd!2026'),
        password('c', 'Reused#Passw0rd!2026'),
      ],
      accounts: [
        account('1', linked: ['a']),
        account('2', linked: ['b']),
        account('3', linked: ['c']),
      ],
      hasBackup: true,
    );
    expect(insights.accountsWithWeakLinkedPassword, 3);
  });

  test('suggests creating a backup when there is data but no backup', () {
    final insights = SecurityInsights.compute(
      items: [password('a', 'Xk9#mP2!vQ7@zL4\$wR8&')],
      accounts: const [],
      hasBackup: false,
    );
    expect(insights.reminders.any((r) => r.contains('backup')), isTrue);
  });

  test('score stays within 0..100', () {
    final insights = SecurityInsights.compute(
      items: List.generate(20, (i) => password('$i', 'weak')),
      accounts: List.generate(
        20,
        (i) => account(
          '$i',
          twoFactor: false,
          recovery: '',
          backupCodes: '',
          status: AccountStatus.needsReview,
          linked: ['$i'],
        ),
      ),
      hasBackup: false,
    );
    expect(insights.score, inInclusiveRange(0, 100));
    expect(insights.score, 0);
    expect(insights.healthLabel, 'Needs attention');
  });
}
