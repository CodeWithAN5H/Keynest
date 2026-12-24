import '../models/identity_account.dart';
import '../models/vault_item.dart';
import '../security/key_utils.dart';
import 'utils/format_utils.dart';

/// Security analysis computed from the real vault and identity data.
class SecurityInsights {
  final int score;
  final int totalItems;
  final int totalAccounts;
  final int weakPasswords;
  final int reusedPasswords;
  final int accountsWithout2fa;
  final int accountsWithoutBackupCodes;
  final int accountsMissingRecovery;
  final int accountsNeedingReview;
  final int accountsWithWeakLinkedPassword;
  final List<String> reminders;

  const SecurityInsights({
    required this.score,
    required this.totalItems,
    required this.totalAccounts,
    required this.weakPasswords,
    required this.reusedPasswords,
    required this.accountsWithout2fa,
    required this.accountsWithoutBackupCodes,
    required this.accountsMissingRecovery,
    required this.accountsNeedingReview,
    required this.accountsWithWeakLinkedPassword,
    required this.reminders,
  });

  bool get hasIdentityIssues =>
      accountsWithout2fa +
          accountsWithoutBackupCodes +
          accountsMissingRecovery +
          accountsNeedingReview +
          accountsWithWeakLinkedPassword >
      0;

  bool get hasVaultIssues => weakPasswords + reusedPasswords > 0;

  String get healthLabel {
    if (score >= 85) return 'Healthy';
    if (score >= 60) return 'Fair';
    return 'Needs attention';
  }

  static SecurityInsights compute({
    required List<VaultItem> items,
    required List<IdentityAccount> accounts,
    required bool hasBackup,
  }) {
    final passwords = items
        .where((e) => e.type == VaultItemType.password && e.secret.isNotEmpty)
        .toList();
    final secretCounts = <String, int>{};
    for (final entry in passwords) {
      secretCounts[entry.secret] = (secretCounts[entry.secret] ?? 0) + 1;
    }
    final weakIds = <String>{};
    final reusedIds = <String>{};
    for (final entry in passwords) {
      if (PasswordStrength.estimate(entry.secret).isWeak) {
        weakIds.add(entry.id);
      }
      if ((secretCounts[entry.secret] ?? 0) > 1) {
        reusedIds.add(entry.id);
      }
    }

    final activeAccounts = accounts
        .where((a) => a.status != AccountStatus.closed)
        .toList();
    final without2fa = activeAccounts
        .where((a) => !a.twoFactorEnabled)
        .toList();
    final withoutBackup = activeAccounts
        .where((a) => !a.hasBackupCodes)
        .toList();
    final missingRecovery = activeAccounts
        .where((a) => !a.hasRecoveryInfo)
        .toList();
    final needsReview = activeAccounts
        .where(
          (a) =>
              a.status == AccountStatus.needsReview ||
              a.status == AccountStatus.dormant,
        )
        .toList();
    final itemById = {for (final item in items) item.id: item};
    final weakLinked = <IdentityAccount>[];
    for (final account in activeAccounts) {
      final linked = account.linkedVaultIds
          .map((id) => itemById[id])
          .whereType<VaultItem>()
          .toList();
      if (linked.any(
        (item) => weakIds.contains(item.id) || reusedIds.contains(item.id),
      )) {
        weakLinked.add(account);
      }
    }

    var score = 100;
    score -= weakIds.length * 8;
    score -= reusedIds.length * 8;
    score -= without2fa.length * 5;
    score -= missingRecovery.length * 4;
    score -= withoutBackup.length * 2;
    score -= needsReview.length * 3;
    score -= weakLinked.length * 6;
    if (!hasBackup && (items.isNotEmpty || accounts.isNotEmpty)) {
      score -= 5;
    }
    if (score < 0) score = 0;
    if (score > 100) score = 100;

    final reminders = <String>[];
    if (weakIds.isNotEmpty) {
      reminders.add(
        '${pluralize(weakIds.length, 'password')} in your vault ${weakIds.length == 1 ? 'is' : 'are'} weak.',
      );
    }
    if (reusedIds.isNotEmpty) {
      reminders.add(
        '${pluralize(reusedIds.length, 'vault entry', 'vault entries')} reuse the same password.',
      );
    }
    if (without2fa.isNotEmpty) {
      reminders.add(
        '${pluralize(without2fa.length, 'account')} without 2FA recorded.',
      );
    }
    if (missingRecovery.isNotEmpty) {
      reminders.add(
        '${pluralize(missingRecovery.length, 'account')} missing recovery information.',
      );
    }
    if (withoutBackup.isNotEmpty) {
      reminders.add(
        '${pluralize(withoutBackup.length, 'account')} without backup codes saved.',
      );
    }
    if (weakLinked.isNotEmpty) {
      reminders.add(
        '${pluralize(weakLinked.length, 'account')} linked to a weak or reused password.',
      );
    }
    if (needsReview.isNotEmpty) {
      reminders.add(
        '${pluralize(needsReview.length, 'account')} ${needsReview.length == 1 ? 'needs' : 'need'} review.',
      );
    }
    if (!hasBackup && (items.isNotEmpty || accounts.isNotEmpty)) {
      reminders.add('No encrypted backup has been created yet.');
    }

    return SecurityInsights(
      score: score,
      totalItems: items.length,
      totalAccounts: accounts.length,
      weakPasswords: weakIds.length,
      reusedPasswords: reusedIds.length,
      accountsWithout2fa: without2fa.length,
      accountsWithoutBackupCodes: withoutBackup.length,
      accountsMissingRecovery: missingRecovery.length,
      accountsNeedingReview: needsReview.length,
      accountsWithWeakLinkedPassword: weakLinked.length,
      reminders: reminders,
    );
  }
}
