import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/utils/ui_actions.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_widgets.dart';
import 'settings_dialogs.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= KnDims.desktopBreakpoint;
    final padding = desktop
        ? const EdgeInsets.fromLTRB(24, 20, 24, 24)
        : const EdgeInsets.fromLTRB(16, 12, 16, 96);

    final securityCard = _SecurityCard(app: app);
    final privacyCard = _PrivacyCard(app: app);
    final backupCard = _BackupCard(app: app);
    final appearanceCard = _AppearanceCard(app: app);
    final aboutCard = _AboutCard(app: app);

    return SingleChildScrollView(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1040),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (desktop) ...[
                const Text('Settings & Security', style: KnText.h2),
                const SizedBox(height: 4),
                const Text(
                  'Manage your master password, unlock methods, backups, privacy and appearance.',
                  style: KnText.small,
                ),
                const SizedBox(height: 18),
              ],
              if (desktop && width >= 1240)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 11,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          securityCard,
                          const SizedBox(height: 16),
                          appearanceCard,
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      flex: 10,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          privacyCard,
                          const SizedBox(height: 16),
                          backupCard,
                          const SizedBox(height: 16),
                          aboutCard,
                        ],
                      ),
                    ),
                  ],
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    securityCard,
                    const SizedBox(height: 16),
                    privacyCard,
                    const SizedBox(height: 16),
                    backupCard,
                    const SizedBox(height: 16),
                    appearanceCard,
                    const SizedBox(height: 16),
                    aboutCard,
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchTile extends StatelessWidget {
  const _SwitchTile({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: KnText.label),
                const SizedBox(height: 2),
                Text(subtitle, style: KnText.tiny),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Opacity(
            opacity: onChanged == null ? 0.5 : 1,
            child: KnSwitch(
              value: value,
              semanticLabel: title,
              onChanged: onChanged ?? (_) {},
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.title,
    required this.subtitle,
    required this.action,
  });

  final String title;
  final String subtitle;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: KnText.label),
                const SizedBox(height: 2),
                Text(subtitle, style: KnText.tiny),
              ],
            ),
          ),
          const SizedBox(width: 12),
          action,
        ],
      ),
    );
  }
}

class _SecurityCard extends StatelessWidget {
  const _SecurityCard({required this.app});

  final AppController app;

  Future<void> _toggleBiometric(BuildContext context, bool enable) async {
    if (enable) {
      final ok = await app.enableBiometric();
      if (!ok && context.mounted) {
        showKnToast(context, 'Biometric unlock was not enabled', error: true);
      } else if (context.mounted) {
        showKnToast(context, 'Biometric unlock enabled');
      }
    } else {
      await app.disableBiometric();
      if (context.mounted) {
        showKnToast(context, 'Biometric unlock disabled');
      }
    }
  }

  Future<void> _regenerate(BuildContext context) async {
    final changed = await showRegenerateRecoveryKeyDialog(context);
    if (changed == true && context.mounted) {
      showKnToast(context, 'Recovery key regenerated');
    }
  }

  Future<void> _lockNow(BuildContext context) async {
    final ok = await showKnConfirm(
      context,
      title: 'Lock Keynest now?',
      message: 'All revealed secrets will be cleared from memory. You will need your master password or biometrics to unlock again.',
      confirmLabel: 'Lock vault',
      destructive: true,
      icon: Icons.lock_outline_rounded,
    );
    if (ok) await app.lock();
  }

  @override
  Widget build(BuildContext context) {
    final biometricLabel = isAndroidPlatform
        ? 'Biometric unlock'
        : 'Biometric / Windows Hello unlock';
    final biometricSubtitle = app.biometricAvailable
        ? (isAndroidPlatform
              ? 'Use your fingerprint or face to unlock the vault'
              : 'Use Windows Hello (face, fingerprint or PIN) to unlock')
        : 'Not available on this device';

    return KnCard(
      radius: KnDims.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(
            icon: Icons.shield_outlined,
            title: 'Security & Unlock',
          ),
          _ActionTile(
            title: 'Master password',
            subtitle: 'The password that derives your vault encryption key',
            action: KnButton(
              label: 'Change',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () async {
                final changed = await showChangeMasterPasswordDialog(context);
                if (changed == true && context.mounted) {
                  showKnToast(context, 'Master password updated');
                }
              },
            ),
          ),
          const KnDivider(height: 12),
          _SwitchTile(
            title: biometricLabel,
            subtitle: biometricSubtitle,
            value: app.biometricAvailable && app.settings.biometricEnabled,
            onChanged: app.biometricAvailable
                ? (value) => _toggleBiometric(context, value)
                : null,
          ),
          const KnDivider(height: 12),
          _SwitchTile(
            title: 'Lock when app goes to background',
            subtitle: 'Lock automatically when you switch away from Keynest',
            value: app.settings.lockOnBackground,
            onChanged: (value) => app.updateSettings(
              app.settings.copyWith(lockOnBackground: value),
            ),
          ),
          const KnDivider(height: 12),
          const Text('Auto-lock timer', style: KnText.label),
          const SizedBox(height: 2),
          const Text(
            'Lock after a period without activity',
            style: KnText.tiny,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final minutes in AppSettingsChoices.values)
                KnChipButton(
                  label: minutes == 1 ? '1 minute' : '$minutes minutes',
                  selected: app.settings.autoLockMinutes == minutes,
                  onTap: () => app.updateSettings(
                    app.settings.copyWith(autoLockMinutes: minutes),
                  ),
                ),
            ],
          ),
          const KnDivider(height: 12),
          _ActionTile(
            title: 'Recovery key',
            subtitle: app.hasRecoveryKey
                ? 'Configured. Regenerating replaces the old key immediately.'
                : 'No recovery key is configured for this vault.',
            action: KnButton(
              label: 'Regenerate',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _regenerate(context),
            ),
          ),
          const KnDivider(height: 12),
          _ActionTile(
            title: 'Lock vault now',
            subtitle: 'Clear decrypted data from memory immediately',
            action: KnButton(
              label: 'Lock Vault',
              variant: KnButtonVariant.danger,
              compact: true,
              onPressed: () => _lockNow(context),
            ),
          ),
        ],
      ),
    );
  }
}

class AppSettingsChoices {
  static const values = [1, 5, 15, 30];
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({required this.icon, required this.title, this.trailing});

  final IconData icon;
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 17, color: KnColors.accent),
          const SizedBox(width: 8),
          Expanded(child: Text(title, style: KnText.cardTitle)),
          ?trailing,
        ],
      ),
    );
  }
}

class _PrivacyCard extends StatelessWidget {
  const _PrivacyCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final privacyTitle = isAndroidPlatform
        ? 'Hide in app switcher'
        : 'Privacy shield on focus loss';
    final privacySubtitle = isAndroidPlatform
        ? 'Block screenshots and hide content in recent apps'
        : 'Mask the window content when Keynest is not focused';

    return KnCard(
      radius: KnDims.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(
            icon: Icons.visibility_off_outlined,
            title: 'Privacy',
          ),
          _SwitchTile(
            title: privacyTitle,
            subtitle: privacySubtitle,
            value: app.settings.privacySwitcher,
            onChanged: (value) => app.updateSettings(
              app.settings.copyWith(privacySwitcher: value),
            ),
          ),
          const KnDivider(height: 12),
          _SwitchTile(
            title: 'Clear clipboard automatically',
            subtitle:
                'Remove copied secrets from the clipboard after 30 seconds',
            value: app.settings.clearClipboard,
            onChanged: (value) => app.updateSettings(
              app.settings.copyWith(clearClipboard: value),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Secrets are hidden by default, never written to logs, and excluded from Android cloud backups and device transfers.',
            style: KnText.tinyMuted,
          ),
        ],
      ),
    );
  }
}

class _BackupCard extends StatelessWidget {
  const _BackupCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    final lastBackup = app.settings.lastBackupAt;
    return KnCard(
      radius: KnDims.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.backup_outlined,
            title: 'Backup & Restore',
            trailing: KnBadge(
              label: lastBackup == null
                  ? 'No backup yet'
                  : 'Backup: ${formatRelativeTime(lastBackup)}',
              tone: lastBackup == null ? KnTone.warning : KnTone.success,
            ),
          ),
          const Text(
            'Backups are encrypted files protected by a passphrase you choose. The backup passphrase is separate from your master password. Nothing is uploaded anywhere.',
            style: KnText.small,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              KnButton(
                label: 'Create Encrypted Backup',
                icon: Icons.save_alt_rounded,
                onPressed: () async {
                  final saved = await showCreateBackupDialog(context);
                  if (saved == true && context.mounted) {
                    showKnToast(context, 'Encrypted backup saved');
                  }
                },
              ),
              KnButton(
                label: 'Restore from Backup',
                icon: Icons.settings_backup_restore_rounded,
                variant: KnButtonVariant.secondary,
                onPressed: () async {
                  final restored = await showRestoreBackupDialog(context);
                  if (restored == true && context.mounted) {
                    showKnToast(context, 'Vault restored from backup');
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    return KnCard(
      radius: KnDims.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(icon: Icons.palette_outlined, title: 'Appearance'),
          _SwitchTile(
            title: 'Reduce motion',
            subtitle: 'Shorten or remove animations across the app',
            value: app.settings.reduceMotion,
            onChanged: (value) =>
                app.updateSettings(app.settings.copyWith(reduceMotion: value)),
          ),
          const KnDivider(height: 12),
          const Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme', style: KnText.label),
                    SizedBox(height: 2),
                    Text(
                      'Dark-first visual identity with ice-blue accents',
                      style: KnText.tiny,
                    ),
                  ],
                ),
              ),
              KnBadge(label: 'Dark', tone: KnTone.ice),
            ],
          ),
        ],
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  const _AboutCard({required this.app});

  final AppController app;

  @override
  Widget build(BuildContext context) {
    return KnCard(
      radius: KnDims.radiusXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _CardHeader(
            icon: Icons.info_outline_rounded,
            title: 'Device & About',
          ),
          _InfoRow(label: 'Application', value: 'Keynest 1.0.0 (build 1)'),
          _InfoRow(label: 'Platform', value: friendlyPlatform()),
          _InfoRow(label: 'System', value: platformVersionSummary()),
          _InfoRow(
            label: 'Local database',
            value: app.databasePath.isEmpty ? 'Unavailable' : app.databasePath,
          ),
          const KnDivider(height: 12),
          const Text('Updates', style: KnText.label),
          const SizedBox(height: 2),
          const Text(
            'Keynest V1 is offline-first and does not check for updates automatically. New versions are published on the GitHub releases page.',
            style: KnText.tiny,
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: KnButton(
              label: 'Copy releases link',
              icon: Icons.link_rounded,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => knCopy(
                context,
                'https://github.com/CodeWithAN5H/Keynest/releases',
                message: 'Releases link copied',
              ),
            ),
          ),
          const KnDivider(height: 12),
          const Text(
            'Keynest protects data with Argon2id-derived keys and AES-256-GCM authenticated encryption. No software can protect a device that is already compromised.',
            style: KnText.tinyMuted,
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 112, child: Text(label, style: KnText.tiny)),
          Expanded(
            child: SelectableText(
              value,
              style: KnText.tiny.copyWith(
                color: KnColors.textPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
