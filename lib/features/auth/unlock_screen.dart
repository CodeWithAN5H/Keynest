import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/services/file_picker_service.dart';
import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../security/key_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_page.dart';
import '../../widgets/kn_widgets.dart';

enum _AuthMode { unlock, setup, recoveryKey, recovery }

class UnlockScreen extends StatefulWidget {
  const UnlockScreen({super.key, this.startInSetup = false});

  final bool startInSetup;

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen> {
  late _AuthMode _mode;
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  final _recoveryKeyController = TextEditingController();
  final _recoveryPasswordController = TextEditingController();
  final _recoveryConfirmController = TextEditingController();

  bool _busy = false;
  String? _error;
  String? _newRecoveryKey;
  bool _recoveryKeyCopied = false;

  @override
  void initState() {
    super.initState();
    _mode = widget.startInSetup ? _AuthMode.setup : _AuthMode.unlock;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmController.dispose();
    _recoveryKeyController.dispose();
    _recoveryPasswordController.dispose();
    _recoveryConfirmController.dispose();
    super.dispose();
  }

  void _setError(String? message) {
    if (!mounted) return;
    setState(() => _error = message);
  }

  Future<void> _createVault() async {
    final password = _passwordController.text;
    final confirm = _confirmController.text;
    if (password.length < 8) {
      _setError('Use at least 8 characters for your master password.');
      return;
    }
    if (password != confirm) {
      _setError('The two passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final recoveryKey = await context.read<AppController>().createVault(
        password,
      );
      if (!mounted) return;
      setState(() {
        _newRecoveryKey = recoveryKey;
        _mode = _AuthMode.recoveryKey;
        _busy = false;
        _passwordController.clear();
        _confirmController.clear();
      });
    } catch (error) {
      _setError('Could not create the vault: $error');
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _finishSetup() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppController>().finishSetup();
    } catch (error) {
      _setError('Could not open the vault: $error');
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlock() async {
    final password = _passwordController.text;
    if (password.isEmpty) {
      _setError('Enter your master password.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppController>().unlock(password);
    } on InvalidMasterPasswordException catch (e) {
      _setError(e.message);
    } catch (error) {
      _setError('Unlock failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _unlockWithBiometric() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final ok = await context.read<AppController>().unlockWithBiometric();
      if (!ok && mounted) {
        _setError(
          'Biometric unlock was cancelled or could not verify your identity.',
        );
      }
    } catch (_) {
      _setError('Biometric unlock failed. Use your master password.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetWithRecovery() async {
    final key = _recoveryKeyController.text;
    final password = _recoveryPasswordController.text;
    final confirm = _recoveryConfirmController.text;
    if (!isValidRecoveryKey(key)) {
      _setError(
        'Enter all 32 characters of your recovery key (letters and digits 2-9).',
      );
      return;
    }
    if (password.length < 8) {
      _setError('Use at least 8 characters for your new master password.');
      return;
    }
    if (password != confirm) {
      _setError('The two passwords do not match.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppController>().resetWithRecovery(key, password);
    } on RecoveryKeyException catch (e) {
      _setError(e.message);
    } catch (error) {
      _setError('Reset failed: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyRecoveryKey() async {
    final key = _newRecoveryKey;
    if (key == null) return;
    await KnClipboard.copy(key, autoClear: false);
    if (mounted) {
      setState(() => _recoveryKeyCopied = true);
      showKnToast(context, 'Recovery key copied to clipboard');
    }
  }

  Future<void> _saveRecoveryKeyFile() async {
    final key = _newRecoveryKey;
    if (key == null) return;
    try {
      final bytes = Uint8List.fromList(
        utf8.encode(
          'Keynest recovery key\n\n$key\n\nKeep this key offline and separate from your master password. Anyone with this key can unlock your vault.\n',
        ),
      );
      final uri = await FilePickerService.saveBytes(
        fileName: 'Keynest-Recovery-Key.txt',
        bytes: bytes,
        mimeType: 'text/plain',
        dialogTitle: 'Save your recovery key',
      );
      if (uri != null && mounted) {
        showKnToast(context, 'Recovery key saved');
      }
    } catch (_) {
      if (mounted) {
        showKnToast(
          context,
          'Could not save the recovery key file',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    return Scaffold(
      backgroundColor: KnColors.bgPrimary,
      body: SafeArea(
        child: KnCenteredScroll(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Column(
                  children: [
                    const KnLogo(size: 60),
                    const SizedBox(height: 12),
                    const Text(
                      'Keynest',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.44,
                        color: KnColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'A secure home for your digital life.',
                      style: KnText.small,
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
              KnCard(
                padding: const EdgeInsets.all(20),
                radius: KnDims.radiusXl,
                child: AnimatedSize(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOut,
                  alignment: Alignment.topCenter,
                  child: _buildBody(app),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: KnColors.textMuted,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Encrypted on this device. No account or cloud required.',
                      style: KnText.tinyMuted,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody(AppController app) {
    switch (_mode) {
      case _AuthMode.unlock:
        return _buildUnlock(app);
      case _AuthMode.setup:
        return _buildSetup();
      case _AuthMode.recoveryKey:
        return _buildRecoveryKeyScreen();
      case _AuthMode.recovery:
        return _buildRecovery();
    }
  }

  Widget _buildError() {
    if (_error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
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
                _error!,
                style: KnText.tiny.copyWith(color: KnColors.danger),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnlock(AppController app) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Unlock your vault', style: KnText.h3),
        const SizedBox(height: 6),
        const Text(
          'Enter your master password to decrypt your local vault.',
          style: KnText.small,
        ),
        const SizedBox(height: 16),
        _buildError(),
        _PasswordField(
          controller: _passwordController,
          label: 'Master password',
          hint: 'Enter master password',
          onSubmitted: (_) => _busy ? null : _unlock(),
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        KnButton(
          label: 'Unlock',
          icon: Icons.lock_open_rounded,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _unlock,
        ),
        if (app.canUseBiometrics) ...[
          const SizedBox(height: 10),
          KnButton(
            label: 'Unlock with biometrics',
            icon: Icons.fingerprint_rounded,
            variant: KnButtonVariant.secondary,
            expand: true,
            onPressed: _busy ? null : _unlockWithBiometric,
          ),
        ],
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: _busy
                ? null
                : () {
                    setState(() {
                      _mode = _AuthMode.recovery;
                      _error = null;
                    });
                  },
            child: const Text('Forgot password? Use recovery key'),
          ),
        ),
      ],
    );
  }

  Widget _buildSetup() {
    final strength = PasswordStrength.estimate(_passwordController.text);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Create your vault', style: KnText.h3),
        const SizedBox(height: 6),
        const Text(
          'Choose a strong master password. It encrypts your vault on this device only and cannot be recovered if you forget it.',
          style: KnText.small,
        ),
        const SizedBox(height: 16),
        _buildError(),
        _PasswordField(
          controller: _passwordController,
          label: 'Master password',
          hint: 'At least 8 characters',
          onChanged: (_) => setState(() {}),
          enabled: !_busy,
        ),
        if (_passwordController.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          KnStrengthMeter(strength: strength),
        ],
        const SizedBox(height: 12),
        _PasswordField(
          controller: _confirmController,
          label: 'Confirm master password',
          hint: 'Repeat master password',
          onSubmitted: (_) => _busy ? null : _createVault(),
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        KnButton(
          label: 'Create encrypted vault',
          icon: Icons.shield_outlined,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _createVault,
        ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              size: 14,
              color: KnColors.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                'Keynest derives an encryption key with Argon2id and protects your data with AES-256-GCM. Next, you will save a separate recovery key.',
                style: KnText.tinyMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecoveryKeyScreen() {
    final key = _newRecoveryKey ?? '';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(Icons.key_rounded, size: 18, color: KnColors.accent),
            SizedBox(width: 8),
            Expanded(child: Text('Save your recovery key', style: KnText.h3)),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'This key is shown once. It is separate from your master password and is the only way to regain access if you forget it. Keep it offline.',
          style: KnText.small,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: KnColors.bgInput,
            borderRadius: BorderRadius.circular(KnDims.radiusMd),
            border: Border.all(color: KnColors.accentBorder),
          ),
          child: SelectableText(
            key,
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
                label: _recoveryKeyCopied ? 'Copied' : 'Copy key',
                icon: _recoveryKeyCopied
                    ? Icons.check_rounded
                    : Icons.copy_rounded,
                variant: KnButtonVariant.secondary,
                onPressed: _copyRecoveryKey,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: KnButton(
                label: 'Save as file',
                icon: Icons.download_rounded,
                variant: KnButtonVariant.secondary,
                onPressed: _saveRecoveryKeyFile,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildError(),
        KnButton(
          label: 'I have saved my recovery key',
          icon: Icons.arrow_forward_rounded,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _finishSetup,
        ),
      ],
    );
  }

  Widget _buildRecovery() {
    final strength = PasswordStrength.estimate(
      _recoveryPasswordController.text,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Reset with recovery key', style: KnText.h3),
        const SizedBox(height: 6),
        const Text(
          'Enter your 32-character recovery key and choose a new master password. Your vault data stays unchanged.',
          style: KnText.small,
        ),
        const SizedBox(height: 16),
        _buildError(),
        KnTextField(
          controller: _recoveryKeyController,
          label: 'Recovery key',
          hint: 'XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX-XXXX',
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !_busy,
        ),
        const SizedBox(height: 12),
        _PasswordField(
          controller: _recoveryPasswordController,
          label: 'New master password',
          hint: 'At least 8 characters',
          onChanged: (_) => setState(() {}),
          enabled: !_busy,
        ),
        if (_recoveryPasswordController.text.isNotEmpty) ...[
          const SizedBox(height: 8),
          KnStrengthMeter(strength: strength),
        ],
        const SizedBox(height: 12),
        _PasswordField(
          controller: _recoveryConfirmController,
          label: 'Confirm new master password',
          hint: 'Repeat new password',
          onSubmitted: (_) => _busy ? null : _resetWithRecovery(),
          enabled: !_busy,
        ),
        const SizedBox(height: 16),
        KnButton(
          label: 'Reset master password',
          icon: Icons.restore_rounded,
          expand: true,
          busy: _busy,
          onPressed: _busy ? null : _resetWithRecovery,
        ),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: _busy
                ? null
                : () {
                    setState(() {
                      _mode = _AuthMode.unlock;
                      _error = null;
                    });
                  },
            child: const Text('Back to unlock'),
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.controller,
    required this.label,
    this.hint,
    this.onChanged,
    this.onSubmitted,
    this.enabled = true,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final bool enabled;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return KnTextField(
      controller: widget.controller,
      label: widget.label,
      hint: widget.hint,
      obscureText: _obscure,
      enabled: widget.enabled,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      autocorrect: false,
      enableSuggestions: false,
      textInputAction: TextInputAction.done,
      suffixIcon: KnIconButton(
        icon: _obscure
            ? Icons.visibility_outlined
            : Icons.visibility_off_outlined,
        tooltip: _obscure ? 'Show password' : 'Hide password',
        compact: true,
        onPressed: () => setState(() => _obscure = !_obscure),
      ),
    );
  }
}
