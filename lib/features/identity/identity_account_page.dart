import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/utils/ui_actions.dart';
import '../../models/identity_account.dart';
import '../../models/vault_item.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_page.dart';
import '../../widgets/kn_widgets.dart';

/// Read-only detail page for an identity account.
class IdentityAccountPage extends StatelessWidget {
  const IdentityAccountPage({super.key, required this.accountId});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    IdentityAccount? account;
    for (final entry in app.accounts) {
      if (entry.id == accountId) {
        account = entry;
        break;
      }
    }
    final current = account;
    if (current == null) {
      return const KnPageScaffold(
        title: 'Account',
        child: KnEmptyState(
          icon: Icons.search_off_rounded,
          title: 'Account not found',
          message: 'This account was deleted.',
        ),
      );
    }
    final linkedItems = app.items
        .where((item) => current.linkedVaultIds.contains(item.id))
        .toList();
    return KnPageScaffold(
      title: current.serviceName,
      subtitle: current.username.isEmpty ? null : current.username,
      maxWidth: 760,
      actions: [
        KnButton(
          label: 'Edit',
          icon: Icons.edit_outlined,
          variant: KnButtonVariant.secondary,
          compact: true,
          onPressed: () => _openEditor(context, current),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KnCard(
            radius: KnDims.radiusXl,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    KnAvatar(initials: current.initials, size: 44),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(current.serviceName, style: KnText.h3),
                          if (current.username.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(current.username, style: KnText.small),
                          ],
                        ],
                      ),
                    ),
                    KnBadge(
                      label: current.status.label,
                      tone: switch (current.status) {
                        AccountStatus.active => KnTone.success,
                        AccountStatus.needsReview => KnTone.warning,
                        AccountStatus.dormant => KnTone.warning,
                        AccountStatus.closed => KnTone.neutral,
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    KnBadge(
                      label: current.category.label,
                      tone: KnTone.neutral,
                    ),
                    KnBadge(
                      label: current.twoFactorEnabled
                          ? '2FA recorded'
                          : 'No 2FA recorded',
                      tone: current.twoFactorEnabled
                          ? KnTone.success
                          : KnTone.warning,
                    ),
                    if (!current.hasRecoveryInfo)
                      const KnBadge(
                        label: 'Missing recovery info',
                        tone: KnTone.warning,
                      ),
                    if (!current.hasBackupCodes)
                      const KnBadge(
                        label: 'No backup codes',
                        tone: KnTone.neutral,
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KnButton(
                      label: 'Edit Account',
                      icon: Icons.edit_outlined,
                      variant: KnButtonVariant.secondary,
                      compact: true,
                      onPressed: () => _openEditor(context, current),
                    ),
                    KnButton(
                      label: 'Delete',
                      icon: Icons.delete_outline_rounded,
                      variant: KnButtonVariant.danger,
                      compact: true,
                      onPressed: () => _delete(context, current),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Contact & Recovery', style: KnText.cardTitle),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Associated emails',
                  value: current.emails.isEmpty
                      ? 'Not recorded'
                      : current.emails.join('\n'),
                ),
                _DetailRow(
                  label: 'Phone numbers',
                  value: current.phones.isEmpty
                      ? 'Not recorded'
                      : current.phones.join('\n'),
                ),
                _DetailRow(
                  label: 'Recovery email',
                  value: current.recoveryEmail.isEmpty
                      ? 'Not recorded'
                      : current.recoveryEmail,
                ),
                _DetailRow(
                  label: 'Recovery phone',
                  value: current.recoveryPhone.isEmpty
                      ? 'Not recorded'
                      : current.recoveryPhone,
                ),
                _DetailRow(
                  label: 'Recovery methods',
                  value: current.recoveryMethods.isEmpty
                      ? 'Not recorded'
                      : current.recoveryMethods.join(', '),
                  isLast: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Security', style: KnText.cardTitle),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Two-factor authentication',
                  value: current.twoFactorEnabled
                      ? (current.twoFactorMethod.isEmpty
                            ? 'Enabled'
                            : 'Enabled • ${current.twoFactorMethod}')
                      : 'Not recorded',
                ),
                _DetailRow(
                  label: 'Backup codes',
                  value: current.hasBackupCodes
                      ? '${current.backupCodeCount} codes stored (hidden by default)'
                      : 'None stored',
                  isLast: true,
                ),
                if (current.hasBackupCodes) ...[
                  const SizedBox(height: 10),
                  _BackupCodesBox(codes: current.backupCodes),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Account', style: KnText.cardTitle),
                const SizedBox(height: 12),
                _DetailRow(
                  label: 'Linked vault credential',
                  value: linkedItems.isEmpty
                      ? 'Not linked'
                      : linkedItems
                            .map((e) => '${e.title} (${e.type.label})')
                            .join(', '),
                ),
                _DetailRow(
                  label: 'Subscription',
                  value: current.subscription.isEmpty
                      ? 'Not recorded'
                      : current.subscription,
                ),
                _DetailRow(
                  label: 'Connected services',
                  value: current.connectedServices.isEmpty
                      ? 'Not recorded'
                      : current.connectedServices.join(', '),
                ),
                _DetailRow(
                  label: 'Notes',
                  value: current.notes.isEmpty
                      ? 'No notes added'
                      : current.notes,
                  isLast: true,
                ),
                const SizedBox(height: 10),
                Text(
                  'Added ${formatDateTime(current.createdAt)} • Updated ${formatRelativeTime(current.updatedAt)}',
                  style: KnText.tinyMuted,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _openEditor(BuildContext context, IdentityAccount account) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => IdentityEditorScreen(account: account)),
    );
  }

  Future<void> _delete(BuildContext context, IdentityAccount account) async {
    final app = context.read<AppController>();
    final ok = await showKnConfirm(
      context,
      title: 'Delete this account?',
      message:
          '"${account.serviceName}" and its recorded recovery details will be permanently removed. Your vault entries stay unchanged.',
      confirmLabel: 'Delete account',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok || !context.mounted) return;
    await app.deleteAccount(account.id);
    if (context.mounted) {
      showKnToast(context, 'Account deleted');
      Navigator.of(context).pop();
    }
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KnText.tinyMuted),
          const SizedBox(height: 2),
          Text(
            value,
            style: KnText.small.copyWith(color: KnColors.textPrimary),
          ),
        ],
      ),
    );
  }
}

class _BackupCodesBox extends StatefulWidget {
  const _BackupCodesBox({required this.codes});

  final String codes;

  @override
  State<_BackupCodesBox> createState() => _BackupCodesBoxState();
}

class _BackupCodesBoxState extends State<_BackupCodesBox> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    return KnSecretBox(
      displayText: widget.codes,
      revealed: _revealed,
      maskedText: '••••••••••••••••',
      wrapText: true,
      valueStyle: KnText.mono,
      onToggleReveal: () => setState(() => _revealed = !_revealed),
      onCopy: () =>
          knCopy(context, widget.codes, message: 'Backup codes copied'),
    );
  }
}

/// Create or edit an identity account.
class IdentityEditorScreen extends StatefulWidget {
  const IdentityEditorScreen({super.key, this.account});

  final IdentityAccount? account;

  @override
  State<IdentityEditorScreen> createState() => _IdentityEditorScreenState();
}

class _IdentityEditorScreenState extends State<IdentityEditorScreen> {
  late final TextEditingController _serviceName;
  late final TextEditingController _username;
  late final TextEditingController _emails;
  late final TextEditingController _phones;
  late final TextEditingController _twoFactorMethod;
  late final TextEditingController _recoveryEmail;
  late final TextEditingController _recoveryPhone;
  late final TextEditingController _recoveryMethods;
  late final TextEditingController _backupCodes;
  late final TextEditingController _subscription;
  late final TextEditingController _connectedServices;
  late final TextEditingController _notes;

  IdentityCategory _category = IdentityCategory.other;
  AccountStatus _status = AccountStatus.active;
  bool _twoFactorEnabled = false;
  String? _linkedVaultId;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final account = widget.account;
    _serviceName = TextEditingController(text: account?.serviceName ?? '');
    _username = TextEditingController(text: account?.username ?? '');
    _emails = TextEditingController(text: account?.emails.join('\n') ?? '');
    _phones = TextEditingController(text: account?.phones.join('\n') ?? '');
    _twoFactorMethod = TextEditingController(
      text: account?.twoFactorMethod ?? '',
    );
    _recoveryEmail = TextEditingController(text: account?.recoveryEmail ?? '');
    _recoveryPhone = TextEditingController(text: account?.recoveryPhone ?? '');
    _recoveryMethods = TextEditingController(
      text: account?.recoveryMethods.join(', ') ?? '',
    );
    _backupCodes = TextEditingController(text: account?.backupCodes ?? '');
    _subscription = TextEditingController(text: account?.subscription ?? '');
    _connectedServices = TextEditingController(
      text: account?.connectedServices.join(', ') ?? '',
    );
    _notes = TextEditingController(text: account?.notes ?? '');
    _category = account?.category ?? IdentityCategory.other;
    _status = account?.status ?? AccountStatus.active;
    _twoFactorEnabled = account?.twoFactorEnabled ?? false;
    _linkedVaultId = account?.linkedVaultIds.isNotEmpty == true
        ? account!.linkedVaultIds.first
        : null;
  }

  @override
  void dispose() {
    _serviceName.dispose();
    _username.dispose();
    _emails.dispose();
    _phones.dispose();
    _twoFactorMethod.dispose();
    _recoveryEmail.dispose();
    _recoveryPhone.dispose();
    _recoveryMethods.dispose();
    _backupCodes.dispose();
    _subscription.dispose();
    _connectedServices.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _serviceName.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Enter the platform or service name.');
      return;
    }
    final now = DateTime.now();
    final base = widget.account;
    final account = IdentityAccount(
      id: base?.id ?? const Uuid().v4(),
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
      serviceName: name,
      username: _username.text.trim(),
      category: _category,
      status: _status,
      linkedVaultIds: _linkedVaultId == null ? const [] : [_linkedVaultId!],
      emails: parseListInput(_emails.text),
      phones: parseListInput(_phones.text),
      twoFactorEnabled: _twoFactorEnabled,
      twoFactorMethod: _twoFactorMethod.text.trim(),
      recoveryEmail: _recoveryEmail.text.trim(),
      recoveryPhone: _recoveryPhone.text.trim(),
      recoveryMethods: parseListInput(_recoveryMethods.text),
      backupCodes: _backupCodes.text.trim(),
      subscription: _subscription.text.trim(),
      notes: _notes.text.trim(),
      connectedServices: parseListInput(_connectedServices.text),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppController>().saveAccount(account);
      if (!mounted) return;
      showKnToast(context, base == null ? 'Account added' : 'Account updated');
      Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save this account: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final vaultItems =
        app.items.where((e) => e.type == VaultItemType.password).toList()..sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
    final existing = widget.account;

    return KnPageScaffold(
      title: existing == null ? 'Add Account' : 'Edit Account',
      subtitle: 'Identity Center',
      maxWidth: 760,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KnCard(
            radius: KnDims.radiusXl,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KnSectionLabel('Account'),
                KnTextField(
                  controller: _serviceName,
                  label: 'Platform / Service name',
                  hint: 'e.g. GitHub, Proton Mail, your bank',
                  enabled: !_saving,
                  autofocus: existing == null,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _username,
                  label: 'Username / Email used to sign in',
                  hint: 'name@example.com',
                  enabled: !_saving,
                  autocorrect: false,
                ),
                const SizedBox(height: 14),
                const Text('Category', style: KnText.label),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final category in IdentityCategory.values)
                      KnChipButton(
                        label: category.label,
                        selected: _category == category,
                        onTap: () => setState(() => _category = category),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Account status', style: KnText.label),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final status in AccountStatus.values)
                      KnChipButton(
                        label: status.label,
                        selected: _status == status,
                        onTap: () => setState(() => _status = status),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text('Linked Vault credential', style: KnText.label),
                const SizedBox(height: 6),
                if (vaultItems.isEmpty)
                  const Text(
                    'No password entries in the Vault yet. Add one to link it here.',
                    style: KnText.tiny,
                  )
                else
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      KnChipButton(
                        label: 'None',
                        selected: _linkedVaultId == null,
                        onTap: () => setState(() => _linkedVaultId = null),
                      ),
                      for (final item in vaultItems)
                        KnChipButton(
                          label: item.title,
                          selected: _linkedVaultId == item.id,
                          onTap: () => setState(() => _linkedVaultId = item.id),
                        ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusXl,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KnSectionLabel('Contact & Recovery'),
                KnTextField(
                  controller: _emails,
                  label: 'Associated email addresses (one per line)',
                  hint: 'name@example.com',
                  maxLines: 2,
                  minLines: 1,
                  enabled: !_saving,
                  autocorrect: false,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _phones,
                  label: 'Phone numbers (one per line)',
                  hint: '+1 555 0100',
                  maxLines: 2,
                  minLines: 1,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _recoveryEmail,
                  label: 'Recovery email',
                  hint: 'recovery@example.com',
                  enabled: !_saving,
                  autocorrect: false,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _recoveryPhone,
                  label: 'Recovery phone',
                  hint: '+1 555 0100',
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _recoveryMethods,
                  label: 'Recovery methods (comma separated)',
                  hint: 'Security key, backup email, support call-back',
                  enabled: !_saving,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusXl,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KnSectionLabel('Security'),
                Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Two-factor authentication enabled',
                            style: KnText.label,
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Record whether 2FA is active for this account',
                            style: KnText.tiny,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    KnSwitch(
                      value: _twoFactorEnabled,
                      semanticLabel: 'Two-factor authentication enabled',
                      onChanged: (value) =>
                          setState(() => _twoFactorEnabled = value),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _twoFactorMethod,
                  label: '2FA method (optional)',
                  hint: 'Authenticator app, hardware key, SMS',
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _backupCodes,
                  label: 'Backup codes (stored encrypted)',
                  hint: 'Paste backup codes, one per line or space separated',
                  maxLines: 4,
                  minLines: 2,
                  mono: true,
                  enabled: !_saving,
                  autocorrect: false,
                  enableSuggestions: false,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          KnCard(
            radius: KnDims.radiusXl,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const KnSectionLabel('Subscription & Notes'),
                KnTextField(
                  controller: _subscription,
                  label: 'Subscription information (optional)',
                  hint: 'e.g. Pro plan, \$4/month, renews Mar 1',
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _connectedServices,
                  label: 'Connected services recorded by you (comma separated)',
                  hint: 'e.g. GitHub, Cloudflare',
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _notes,
                  label: 'Account notes',
                  hint: 'Support PIN, renewal reminders, anything useful',
                  maxLines: 4,
                  minLines: 2,
                  enabled: !_saving,
                ),
                if (_error != null) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: KnColors.dangerBg,
                      borderRadius: BorderRadius.circular(KnDims.radiusMd),
                      border: Border.all(color: KnColors.dangerBorder),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          size: 16,
                          color: KnColors.danger,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _error!,
                            style: KnText.tiny.copyWith(color: KnColors.danger),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KnButton(
                      label: 'Cancel',
                      variant: KnButtonVariant.secondary,
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                    KnButton(
                      label: existing == null ? 'Save Account' : 'Save Changes',
                      icon: Icons.check_rounded,
                      busy: _saving,
                      onPressed: _saving ? null : _save,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
