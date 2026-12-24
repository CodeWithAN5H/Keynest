import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/services/file_picker_service.dart';
import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../security/backup_service.dart';
import '../../security/key_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_widgets.dart';

class _PasswordInput extends StatefulWidget {
  const _PasswordInput({
    required this.controller,
    required this.label,
    this.hint,
    this.enabled = true,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool enabled;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<_PasswordInput> createState() => _PasswordInputState();
}

class _PasswordInputState extends State<_PasswordInput> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return KnTextField(
      controller: widget.controller,
      label: widget.label,
      hint: widget.hint,
      obscureText: _obscure,
      enabled: widget.enabled,
      autocorrect: false,
      enableSuggestions: false,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      suffixIcon: KnIconButton(
        icon: _obscure
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        tooltip: _obscure ? 'Show' : 'Hide',
        compact: true,
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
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
              message,
              style: KnText.tiny.copyWith(color: KnColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Master password
// ---------------------------------------------------------------------------

Future<bool?> showChangeMasterPasswordDialog(BuildContext context) {
  return showKnDialog<bool>(
    context,
    builder: (ctx) => const _ChangeMasterPasswordDialog(),
  );
}

class _ChangeMasterPasswordDialog extends StatefulWidget {
  const _ChangeMasterPasswordDialog();

  @override
  State<_ChangeMasterPasswordDialog> createState() =>
      _ChangeMasterPasswordDialogState();
}

class _ChangeMasterPasswordDialogState
    extends State<_ChangeMasterPasswordDialog> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_current.text.isEmpty) {
      setState(() => _error = 'Enter your current master password.');
      return;
    }
    if (_next.text.length < 8) {
      setState(
        () => _error = 'Use at least 8 characters for the new master password.',
      );
      return;
    }
    if (_next.text != _confirm.text) {
      setState(() => _error = 'The new passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppController>().changeMasterPassword(
        _current.text,
        _next.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on InvalidMasterPasswordException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (error) {
      setState(() {
        _busy = false;
        _error = 'Could not change the master password: $error';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrength.estimate(_next.text);
    return KnDialogFrame(
      title: 'Change master password',
      description: 'Your vault is re-encrypted with a key derived from the new password. Your recovery key and biometric unlock stay valid.',
      icon: Icons.password_rounded,
      actions: [
        KnButton(
          label: 'Cancel',
          variant: KnButtonVariant.secondary,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        KnButton(
          label: 'Update Password',
          icon: Icons.check_rounded,
          busy: _busy,
          onPressed: _busy ? null : _submit,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          _PasswordInput(
            controller: _current,
            label: 'Current master password',
            enabled: !_busy,
          ),
          const SizedBox(height: 12),
          _PasswordInput(
            controller: _next,
            label: 'New master password',
            hint: 'At least 8 characters',
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          ),
          if (_next.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            KnStrengthMeter(strength: strength),
          ],
          const SizedBox(height: 12),
          _PasswordInput(
            controller: _confirm,
            label: 'Confirm new master password',
            enabled: !_busy,
            onSubmitted: (_) => _busy ? null : _submit(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Recovery key regeneration
// ---------------------------------------------------------------------------

Future<bool?> showRegenerateRecoveryKeyDialog(BuildContext context) {
  return showKnDialog<bool>(
    context,
    builder: (ctx) => const _RegenerateRecoveryKeyDialog(),
  );
}

class _RegenerateRecoveryKeyDialog extends StatefulWidget {
  const _RegenerateRecoveryKeyDialog();

  @override
  State<_RegenerateRecoveryKeyDialog> createState() =>
      _RegenerateRecoveryKeyDialogState();
}

class _RegenerateRecoveryKeyDialogState
    extends State<_RegenerateRecoveryKeyDialog> {
  final _password = TextEditingController();
  bool _busy = false;
  bool _savingFile = false;
  String? _error;
  String? _newKey;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _generate() async {
    if (_password.text.isEmpty) {
      setState(() => _error = 'Enter your master password to continue.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final key = await context.read<AppController>().regenerateRecoveryKey(
        _password.text,
      );
      if (mounted) {
        setState(() {
          _newKey = key;
          _busy = false;
          _password.clear();
        });
      }
    } on InvalidMasterPasswordException catch (e) {
      setState(() {
        _busy = false;
        _error = e.message;
      });
    } catch (error) {
      setState(() {
        _busy = false;
        _error = 'Could not regenerate the recovery key: $error';
      });
    }
  }

  Future<void> _copyKey() async {
    final key = _newKey;
    if (key == null) return;
    await KnClipboard.copy(key, autoClear: false);
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _saveKeyFile() async {
    final key = _newKey;
    if (key == null) return;
    setState(() => _savingFile = true);
    try {
      final bytes = Uint8List.fromList(
        utf8.encode(
          'Keynest recovery key\n\n$key\n\nKeep this key offline and separate from your master password. Anyone with this key can unlock your vault.\n',
        ),
      );
      await FilePickerService.saveBytes(
        fileName: 'Keynest-Recovery-Key.txt',
        bytes: bytes,
        mimeType: 'text/plain',
        dialogTitle: 'Save your recovery key',
      );
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not save the recovery key file.');
      }
    } finally {
      if (mounted) setState(() => _savingFile = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_newKey != null) {
      return KnDialogFrame(
        title: 'New recovery key',
        description: 'Your previous recovery key no longer works. Save this key now — it is shown only once.',
        icon: Icons.key_rounded,
        actions: [
          KnButton(
            label: 'Done',
            icon: Icons.check_rounded,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: KnColors.bgInput,
                borderRadius: BorderRadius.circular(KnDims.radiusMd),
                border: Border.all(color: KnColors.accentBorder),
              ),
              child: SelectableText(
                _newKey!,
                textAlign: TextAlign.center,
                style: KnText.mono.copyWith(
                  fontSize: 15,
                  height: 1.7,
                  letterSpacing: 0.6,
                  color: KnColors.accent,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KnButton(
                    label: 'Copy key',
                    icon: Icons.copy_rounded,
                    variant: KnButtonVariant.secondary,
                    onPressed: _copyKey,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: KnButton(
                    label: 'Save as file',
                    icon: Icons.download_rounded,
                    variant: KnButtonVariant.secondary,
                    busy: _savingFile,
                    onPressed: _savingFile ? null : _saveKeyFile,
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 10),
              _ErrorBanner(_error!),
            ],
          ],
        ),
      );
    }
    return KnDialogFrame(
      title: 'Regenerate recovery key',
      description: 'This replaces your existing recovery key. The old key stops working immediately. Confirm with your master password.',
      icon: Icons.restore_rounded,
      actions: [
        KnButton(
          label: 'Cancel',
          variant: KnButtonVariant.secondary,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        KnButton(
          label: 'Regenerate Key',
          icon: Icons.refresh_rounded,
          busy: _busy,
          onPressed: _busy ? null : _generate,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          _PasswordInput(
            controller: _password,
            label: 'Master password',
            enabled: !_busy,
            onSubmitted: (_) => _busy ? null : _generate(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Encrypted backup
// ---------------------------------------------------------------------------

Future<bool?> showCreateBackupDialog(BuildContext context) {
  return showKnDialog<bool>(
    context,
    builder: (ctx) => const _CreateBackupDialog(),
  );
}

class _CreateBackupDialog extends StatefulWidget {
  const _CreateBackupDialog();

  @override
  State<_CreateBackupDialog> createState() => _CreateBackupDialogState();
}

class _CreateBackupDialogState extends State<_CreateBackupDialog> {
  final _passphrase = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passphrase.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_passphrase.text.length < 8) {
      setState(
        () => _error = 'Use at least 8 characters for the backup passphrase.',
      );
      return;
    }
    if (_passphrase.text != _confirm.text) {
      setState(() => _error = 'The two backup passphrases do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final app = context.read<AppController>();
    app.suppressLock();
    try {
      final bytes = await app.createBackup(_passphrase.text);
      final stamp = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final uri = await FilePickerService.saveBytes(
        fileName: 'Keynest-Backup-$stamp.${BackupService.fileExtension}',
        bytes: bytes,
        mimeType: 'application/json',
        dialogTitle: 'Save encrypted Keynest backup',
      );
      if (uri == null) {
        if (mounted) {
          setState(() {
            _busy = false;
            _error =
                'Backup was not saved because the save dialog was cancelled.';
          });
        }
        return;
      }
      await app.markBackupSaved();
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not create the backup: $error';
        });
      }
    } finally {
      app.releaseLock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final strength = PasswordStrength.estimate(_passphrase.text);
    return KnDialogFrame(
      title: 'Create encrypted backup',
      description:
          'A single encrypted file holds ${pluralize(app.items.length, 'vault entry', 'vault entries')} and ${pluralize(app.accounts.length, 'identity account')}. Choose a backup passphrase. It is separate from your master password and is required to restore.',
      icon: Icons.backup_outlined,
      actions: [
        KnButton(
          label: 'Cancel',
          variant: KnButtonVariant.secondary,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        KnButton(
          label: 'Create Backup',
          icon: Icons.save_alt_rounded,
          busy: _busy,
          onPressed: _busy ? null : _create,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          _PasswordInput(
            controller: _passphrase,
            label: 'Backup passphrase',
            hint: 'At least 8 characters',
            enabled: !_busy,
            onChanged: (_) => setState(() {}),
          ),
          if (_passphrase.text.isNotEmpty) ...[
            const SizedBox(height: 8),
            KnStrengthMeter(strength: strength),
          ],
          const SizedBox(height: 12),
          _PasswordInput(
            controller: _confirm,
            label: 'Confirm backup passphrase',
            enabled: !_busy,
            onSubmitted: (_) => _busy ? null : _create(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Restore from backup
// ---------------------------------------------------------------------------

Future<bool?> showRestoreBackupDialog(BuildContext context) {
  return showKnDialog<bool>(
    context,
    barrierDismissible: false,
    builder: (ctx) => const _RestoreBackupDialog(),
  );
}

class _RestoreBackupDialog extends StatefulWidget {
  const _RestoreBackupDialog();

  @override
  State<_RestoreBackupDialog> createState() => _RestoreBackupDialogState();
}

class _RestoreBackupDialogState extends State<_RestoreBackupDialog> {
  final _passphrase = TextEditingController();
  PickedFileData? _file;
  BackupPayload? _payload;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _passphrase.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final app = context.read<AppController>();
    app.suppressLock();
    try {
      final picked = await FilePickerService.pickFile(
        dialogTitle: 'Select a Keynest backup (.knbackup)',
      );
      if (picked != null && mounted) {
        setState(() {
          _file = picked;
          _error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not open the selected file.');
      }
    } finally {
      app.releaseLock();
    }
  }

  Future<void> _decryptPreview() async {
    final file = _file;
    if (file == null) {
      setState(() => _error = 'Choose a backup file first.');
      return;
    }
    if (_passphrase.text.isEmpty) {
      setState(() => _error = 'Enter the backup passphrase.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final payload = await context.read<AppController>().inspectBackup(
        file.bytes,
        _passphrase.text,
      );
      if (mounted) {
        setState(() {
          _payload = payload;
          _busy = false;
        });
      }
    } on BackupException catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'The backup could not be read.';
        });
      }
    }
  }

  Future<void> _restore() async {
    final payload = _payload;
    if (payload == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppController>().restoreBackup(payload);
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Could not restore the backup: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payload = _payload;
    if (payload != null) {
      return KnDialogFrame(
        title: 'Review backup contents',
        description:
            'Backup created ${payload.exportedAt.millisecondsSinceEpoch > 0 ? formatDateTime(payload.exportedAt) : 'at an unknown time'} from file "${_file?.name ?? ''}".',
        icon: Icons.fact_check_outlined,
        actions: [
          KnButton(
            label: 'Cancel',
            variant: KnButtonVariant.secondary,
            onPressed: _busy ? null : () => Navigator.of(context).pop(),
          ),
          KnButton(
            label: 'Replace Vault',
            icon: Icons.restore_rounded,
            variant: KnButtonVariant.danger,
            busy: _busy,
            onPressed: _busy ? null : _restore,
          ),
        ],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: KnColors.bgInput,
                borderRadius: BorderRadius.circular(KnDims.radiusMd),
                border: Border.all(color: KnColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pluralize(
                      payload.items.length,
                      'vault entry',
                      'vault entries',
                    ),
                    style: KnText.label,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    pluralize(payload.accounts.length, 'identity account'),
                    style: KnText.label,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: KnColors.warningBg,
                borderRadius: BorderRadius.circular(KnDims.radiusMd),
                border: Border.all(color: KnColors.warningBorder),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 16,
                    color: KnColors.warning,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Restoring replaces every vault entry and identity account currently in Keynest on this device. This cannot be undone. Create a backup of your current data first if you need it.',
                      style: KnText.tiny.copyWith(
                        color: KnColors.warning,
                        height: 1.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              _ErrorBanner(_error!),
            ],
          ],
        ),
      );
    }
    return KnDialogFrame(
      title: 'Restore from backup',
      description: 'Select an encrypted Keynest backup file and enter its passphrase. You will see a preview before anything is changed.',
      icon: Icons.settings_backup_restore_rounded,
      actions: [
        KnButton(
          label: 'Cancel',
          variant: KnButtonVariant.secondary,
          onPressed: _busy ? null : () => Navigator.of(context).pop(),
        ),
        KnButton(
          label: 'Decrypt & Preview',
          icon: Icons.lock_open_rounded,
          busy: _busy,
          onPressed: _busy ? null : _decryptPreview,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error != null) ...[
            _ErrorBanner(_error!),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  _file == null
                      ? 'No backup file selected'
                      : '${_file!.name} (${formatBytes(_file!.bytes.length)})',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: KnText.small.copyWith(
                    color: _file == null
                        ? KnColors.textMuted
                        : KnColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              KnButton(
                label: _file == null ? 'Choose File' : 'Change',
                icon: Icons.folder_open_rounded,
                variant: KnButtonVariant.secondary,
                compact: true,
                onPressed: _busy ? null : _pickFile,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _PasswordInput(
            controller: _passphrase,
            label: 'Backup passphrase',
            enabled: !_busy,
            onSubmitted: (_) => _busy ? null : _decryptPreview(),
          ),
        ],
      ),
    );
  }
}
