import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';

import '../../core/theme/kn_theme.dart';
import '../../models/vault_item.dart';
import '../../security/key_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_page.dart';
import '../../widgets/kn_widgets.dart';
import 'password_generator.dart';

class VaultEditorScreen extends StatefulWidget {
  const VaultEditorScreen({
    super.key,
    this.item,
    this.initialType = VaultItemType.password,
  });

  final VaultItem? item;
  final VaultItemType initialType;

  @override
  State<VaultEditorScreen> createState() => _VaultEditorScreenState();
}

class _VaultEditorScreenState extends State<VaultEditorScreen> {
  late VaultItemType _type;
  late final TextEditingController _title;
  late final TextEditingController _username;
  late final TextEditingController _secret;
  late final TextEditingController _url;
  late final TextEditingController _totp;
  late final TextEditingController _folder;
  late final TextEditingController _tags;
  late final TextEditingController _notes;

  bool _revealSecret = false;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _type = item?.type ?? widget.initialType;
    _title = TextEditingController(text: item?.title ?? '');
    _username = TextEditingController(text: item?.username ?? '');
    _secret = TextEditingController(text: item?.secret ?? '');
    _url = TextEditingController(text: item?.url ?? '');
    _totp = TextEditingController(text: item?.totpSecret ?? '');
    _folder = TextEditingController(text: item?.folder ?? 'General');
    _tags = TextEditingController(text: item?.tags.join(', ') ?? '');
    _notes = TextEditingController(text: item?.notes ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _username.dispose();
    _secret.dispose();
    _url.dispose();
    _totp.dispose();
    _folder.dispose();
    _tags.dispose();
    _notes.dispose();
    super.dispose();
  }

  Future<void> _generatePassword() async {
    final value = await showPasswordGenerator(
      context,
      actionLabel: 'Use Password',
    );
    if (value != null && mounted) {
      setState(() => _secret.text = value);
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Give this entry a title.');
      return;
    }
    final secret = _secret.text;
    if (_type == VaultItemType.password && secret.isEmpty) {
      setState(() => _error = 'Enter or generate a password.');
      return;
    }
    final totp = _totp.text.trim();
    if (totp.isNotEmpty) {
      try {
        base32Decode(totp);
      } catch (_) {
        setState(() => _error = 'The 2FA secret must be valid Base32 text.');
        return;
      }
    }
    final folder = _folder.text.trim().isEmpty
        ? 'General'
        : _folder.text.trim();
    final now = DateTime.now();
    final base = widget.item;
    final item = VaultItem(
      id: base?.id ?? const Uuid().v4(),
      type: _type,
      favorite: base?.favorite ?? false,
      createdAt: base?.createdAt ?? now,
      updatedAt: now,
      lastAccessedAt: base?.lastAccessedAt,
      title: title,
      username: _username.text.trim(),
      secret: secret,
      url: _url.text.trim(),
      totpSecret: totp,
      notes: _notes.text.trim(),
      folder: folder,
      tags: parseTags(_tags.text),
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await context.read<AppController>().saveItem(item);
      if (!mounted) return;
      showKnToast(
        context,
        base == null ? 'Entry added to vault' : 'Entry updated',
      );
      Navigator.of(context).pop(item);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Could not save this entry: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final folders = <String>{'General'};
    for (final entry in app.items) {
      folders.add(entry.folder);
    }
    final folderList = folders.toList()..sort();
    final existing = widget.item;
    final strength = PasswordStrength.estimate(_secret.text);
    final isPassword = _type == VaultItemType.password;

    return KnPageScaffold(
      title: existing == null ? 'New Entry' : 'Edit Entry',
      subtitle: _type.label,
      maxWidth: 720,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KnCard(
            padding: const EdgeInsets.all(18),
            radius: KnDims.radiusXl,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Entry Type', style: KnText.tinyMuted),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final type in VaultItemType.values)
                      KnChipButton(
                        label: type.label,
                        selected: _type == type,
                        onTap: () => setState(() => _type = type),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                KnTextField(
                  controller: _title,
                  label: 'Title',
                  hint: 'e.g. GitHub, Home Wi-Fi, Passport',
                  enabled: !_saving,
                  autofocus: existing == null,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _username,
                  label: isPassword
                      ? 'Username / Email'
                      : '${_type.usernameLabel} (optional)',
                  hint: isPassword ? 'name@example.com' : 'Optional',
                  enabled: !_saving,
                  autocorrect: false,
                ),
                const SizedBox(height: 14),
                if (isPassword) ...[
                  KnTextField(
                    controller: _secret,
                    label: 'Password',
                    hint: 'Enter or generate a password',
                    obscureText: !_revealSecret,
                    mono: true,
                    enabled: !_saving,
                    autocorrect: false,
                    enableSuggestions: false,
                    onChanged: (_) => setState(() {}),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KnIconButton(
                          icon: _revealSecret
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          tooltip: _revealSecret ? 'Hide' : 'Reveal',
                          compact: true,
                          onPressed: () =>
                              setState(() => _revealSecret = !_revealSecret),
                        ),
                        KnIconButton(
                          icon: Icons.auto_awesome_rounded,
                          tooltip: 'Generate password',
                          compact: true,
                          onPressed: _saving ? null : _generatePassword,
                        ),
                      ],
                    ),
                  ),
                  if (_secret.text.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    KnStrengthMeter(strength: strength),
                  ],
                ] else ...[
                  KnTextField(
                    controller: _secret,
                    label: _type.secretLabel,
                    hint: _type == VaultItemType.note
                        ? 'Write your secure note'
                        : _type == VaultItemType.recovery
                        ? 'Paste recovery codes, one per line'
                        : 'Enter identity details',
                    maxLines: 4,
                    minLines: 3,
                    mono: _type == VaultItemType.recovery,
                    enabled: !_saving,
                    autocorrect: false,
                  ),
                ],
                if (isPassword) ...[
                  const SizedBox(height: 14),
                  KnTextField(
                    controller: _totp,
                    label: '2FA Secret (TOTP, Base32, optional)',
                    hint: 'e.g. JBSWY3DPEHPK3PXP',
                    mono: true,
                    enabled: !_saving,
                    autocorrect: false,
                    enableSuggestions: false,
                  ),
                ],
                const SizedBox(height: 14),
                KnTextField(
                  controller: _url,
                  label: 'Link / URL (optional)',
                  hint: 'https://example.com',
                  enabled: !_saving,
                  autocorrect: false,
                  enableSuggestions: false,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _folder,
                  label: 'Folder',
                  hint: 'General',
                  enabled: !_saving,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final folder in folderList)
                      KnChipButton(
                        label: folder,
                        selected:
                            _folder.text.trim().toLowerCase() ==
                            folder.toLowerCase(),
                        onTap: () => setState(() => _folder.text = folder),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _tags,
                  label: 'Tags (comma separated, optional)',
                  hint: 'work, 2fa, finance',
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                KnTextField(
                  controller: _notes,
                  label: 'Notes (optional)',
                  hint: 'Additional details, recovery hints or reminders',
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
                      label: existing == null ? 'Save Entry' : 'Save Changes',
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
