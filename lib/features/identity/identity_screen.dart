import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/insights.dart';
import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../models/identity_account.dart';
import '../../models/vault_item.dart';
import '../../security/key_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_widgets.dart';
import 'identity_account_page.dart';

class IdentityScreen extends StatefulWidget {
  const IdentityScreen({super.key});

  @override
  State<IdentityScreen> createState() => _IdentityScreenState();
}

class _IdentityScreenState extends State<IdentityScreen> {
  final _searchController = TextEditingController();
  IdentityCategory? _category;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<IdentityAccount> _filtered(AppController app) {
    final query = _searchController.text.trim().toLowerCase();
    final list = app.accounts.where((account) {
      final matchCategory = _category == null || account.category == _category;
      final matchQuery =
          query.isEmpty ||
          account.serviceName.toLowerCase().contains(query) ||
          account.username.toLowerCase().contains(query) ||
          account.emails.any((e) => e.toLowerCase().contains(query)) ||
          account.recoveryEmail.toLowerCase().contains(query);
      return matchCategory && matchQuery;
    }).toList();
    list.sort(
      (a, b) =>
          a.serviceName.toLowerCase().compareTo(b.serviceName.toLowerCase()),
    );
    return list;
  }

  Future<void> _addAccount() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => const IdentityEditorScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final insights = app.insights;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= KnDims.desktopBreakpoint;
    final padding = desktop
        ? const EdgeInsets.fromLTRB(24, 20, 24, 24)
        : const EdgeInsets.fromLTRB(16, 12, 16, 96);
    final filtered = _filtered(app);

    final categories = <IdentityCategory>[];
    for (final account in app.accounts) {
      if (!categories.contains(account.category)) {
        categories.add(account.category);
      }
    }

    final itemById = {for (final item in app.items) item.id: item};

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (desktop)
                      const Text(
                        'Identity Center',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: KnColors.textPrimary,
                          height: 1.3,
                        ),
                      ),
                    if (desktop) const SizedBox(height: 4),
                    Text(
                      'Track your online accounts, recovery options and linked credentials manually. Keynest does not scan websites or connect to external services.',
                      style: KnText.small,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              KnButton(
                label: 'Add Account',
                icon: Icons.add_rounded,
                onPressed: _addAccount,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _IdentityInsightsCard(insights: insights, accounts: app.accounts),
          const SizedBox(height: 16),
          if (app.accounts.isEmpty)
            KnCard(
              radius: KnDims.radiusXl,
              child: KnEmptyState(
                icon: Icons.person_add_alt_1_rounded,
                title: 'No accounts tracked yet',
                message: 'Add a service you use, record its 2FA and recovery details, and link it to a vault credential. This gives you one clear place to review account security.',
                action: KnButton(
                  label: 'Add your first account',
                  icon: Icons.add_rounded,
                  onPressed: _addAccount,
                ),
              ),
            )
          else ...[
            KnSearchField(
              controller: _searchController,
              hint: 'Search services, usernames, recovery email…',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  KnChipButton(
                    label: 'All',
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  const SizedBox(width: 6),
                  for (final category in categories) ...[
                    KnChipButton(
                      label: category.label,
                      selected: _category == category,
                      onTap: () => setState(() => _category = category),
                    ),
                    const SizedBox(width: 6),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              KnCard(
                radius: KnDims.radiusXl,
                child: KnEmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'No matching accounts',
                  message: 'Try a different search or category.',
                  action: KnButton(
                    label: 'Clear filters',
                    variant: KnButtonVariant.secondary,
                    compact: true,
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _category = null);
                    },
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 1150
                      ? 3
                      : constraints.maxWidth >= 640
                      ? 2
                      : 1;
                  final spacing = 14.0;
                  final itemWidth =
                      (constraints.maxWidth - spacing * (columns - 1)) /
                      columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: spacing,
                    children: [
                      for (final account in filtered)
                        SizedBox(
                          width: itemWidth,
                          child: _AccountCard(
                            account: account,
                            linkedItem: _firstLinkedItem(account, itemById),
                            weakLinkedIds: _weakOrReusedPasswordIds(app.items),
                            onTap: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) =>
                                    IdentityAccountPage(accountId: account.id),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
          ],
        ],
      ),
    );
  }
}

VaultItem? _firstLinkedItem(
  IdentityAccount account,
  Map<String, VaultItem> itemById,
) {
  for (final id in account.linkedVaultIds) {
    final item = itemById[id];
    if (item != null) return item;
  }
  return null;
}

Set<String> _weakOrReusedPasswordIds(List<VaultItem> items) {
  final counts = <String, int>{};
  for (final item in items) {
    if (item.type == VaultItemType.password && item.secret.isNotEmpty) {
      counts[item.secret] = (counts[item.secret] ?? 0) + 1;
    }
  }
  final result = <String>{};
  for (final item in items) {
    if (item.type != VaultItemType.password || item.secret.isEmpty) continue;
    final weak = PasswordStrength.estimate(item.secret).isWeak;
    if (weak || (counts[item.secret] ?? 0) > 1) result.add(item.id);
  }
  return result;
}

class _IdentityInsightsCard extends StatelessWidget {
  const _IdentityInsightsCard({required this.insights, required this.accounts});

  final SecurityInsights insights;
  final List<IdentityAccount> accounts;

  @override
  Widget build(BuildContext context) {
    final rows = <(String, IconData, Color)>[];
    if (insights.accountsWithout2fa > 0) {
      rows.add((
        '${pluralize(insights.accountsWithout2fa, 'account')} without 2FA recorded',
        Icons.gpp_maybe_outlined,
        KnColors.warning,
      ));
    }
    if (insights.accountsMissingRecovery > 0) {
      rows.add((
        '${pluralize(insights.accountsMissingRecovery, 'account')} missing recovery information',
        Icons.contact_support_outlined,
        KnColors.warning,
      ));
    }
    if (insights.accountsWithoutBackupCodes > 0) {
      rows.add((
        '${pluralize(insights.accountsWithoutBackupCodes, 'account')} without backup codes saved',
        Icons.receipt_long_outlined,
        KnColors.textSecondary,
      ));
    }
    if (insights.accountsWithWeakLinkedPassword > 0) {
      rows.add((
        '${pluralize(insights.accountsWithWeakLinkedPassword, 'account')} linked to a weak or reused password',
        Icons.key_off_outlined,
        KnColors.danger,
      ));
    }
    if (insights.accountsNeedingReview > 0) {
      rows.add((
        '${pluralize(insights.accountsNeedingReview, 'account')} ${insights.accountsNeedingReview == 1 ? 'needs' : 'need'} review',
        Icons.rate_review_outlined,
        KnColors.warning,
      ));
    }
    if (rows.isEmpty) {
      return KnCard(
        child: Row(
          children: [
            const Icon(
              Icons.verified_user_outlined,
              size: 18,
              color: KnColors.success,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                accounts.isEmpty
                    ? 'Security insights appear here once you add accounts. Keynest checks your recorded 2FA, recovery details and linked passwords locally.'
                    : 'No identity reminders. Every tracked account has 2FA, recovery details and backup codes recorded.',
                style: KnText.small,
              ),
            ),
          ],
        ),
      );
    }
    return KnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Security Insights', style: KnText.cardTitle),
              ),
              KnBadge(
                label: pluralize(rows.length, 'insight'),
                tone: KnTone.warning,
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1),
                    child: Icon(row.$2, size: 15, color: row.$3),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(row.$1, style: KnText.small)),
                ],
              ),
            ),
          const SizedBox(height: 2),
          Text(
            'Insights are calculated from the details you record. Keynest never discovers accounts automatically.',
            style: KnText.tinyMuted,
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.account,
    required this.linkedItem,
    required this.weakLinkedIds,
    required this.onTap,
  });

  final IdentityAccount account;
  final VaultItem? linkedItem;
  final Set<String> weakLinkedIds;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final active = account.status != AccountStatus.closed;
    final flags = <Widget>[];
    if (active && !account.twoFactorEnabled) {
      flags.add(const KnBadge(label: 'No 2FA', tone: KnTone.warning));
    }
    if (active && !account.hasRecoveryInfo) {
      flags.add(const KnBadge(label: 'No recovery info', tone: KnTone.warning));
    }
    if (active &&
        account.linkedVaultIds.any((id) => weakLinkedIds.contains(id))) {
      flags.add(
        const KnBadge(label: 'Weak / reused password', tone: KnTone.danger),
      );
    }
    if (account.status == AccountStatus.needsReview ||
        account.status == AccountStatus.dormant) {
      flags.add(const KnBadge(label: 'Needs review', tone: KnTone.warning));
    }

    return KnCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KnAvatar(initials: account.initials, size: 40),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.serviceName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.cardTitle,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      account.username.isEmpty
                          ? account.category.label
                          : account.username,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.tiny,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              KnBadge(
                label: account.status.label,
                tone: switch (account.status) {
                  AccountStatus.active => KnTone.success,
                  AccountStatus.needsReview => KnTone.warning,
                  AccountStatus.dormant => KnTone.warning,
                  AccountStatus.closed => KnTone.neutral,
                },
              ),
            ],
          ),
          if (flags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: flags),
          ],
          const KnDivider(height: 20),
          _MiniRow(
            label: '2FA',
            value: account.twoFactorEnabled
                ? (account.twoFactorMethod.isEmpty
                      ? 'Enabled'
                      : account.twoFactorMethod)
                : 'Not recorded',
          ),
          const SizedBox(height: 4),
          _MiniRow(
            label: 'Recovery',
            value: account.hasRecoveryInfo
                ? [
                    if (account.recoveryEmail.isNotEmpty) account.recoveryEmail,
                    if (account.recoveryPhone.isNotEmpty) account.recoveryPhone,
                    ...account.recoveryMethods,
                  ].join(', ')
                : 'Not recorded',
          ),
          const SizedBox(height: 4),
          _MiniRow(
            label: 'Backup codes',
            value: account.hasBackupCodes
                ? 'Stored (${account.backupCodeCount} codes)'
                : 'None',
          ),
          if (account.subscription.isNotEmpty) ...[
            const SizedBox(height: 4),
            _MiniRow(label: 'Subscription', value: account.subscription),
          ],
          if (linkedItem != null ||
              account.category != IdentityCategory.other) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                KnBadge(label: account.category.label, tone: KnTone.neutral),
                if (linkedItem != null)
                  KnBadge(
                    label: 'Linked: ${linkedItem!.title}',
                    tone: KnTone.ice,
                    icon: Icons.link_rounded,
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniRow extends StatelessWidget {
  const _MiniRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(width: 88, child: Text(label, style: KnText.tinyMuted)),
        Expanded(
          child: Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: KnText.tiny.copyWith(color: KnColors.textSecondary),
          ),
        ),
      ],
    );
  }
}
