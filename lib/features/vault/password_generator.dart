import 'package:material_ui/material_ui.dart';

import '../../core/theme/kn_theme.dart';
import '../../core/utils/ui_actions.dart';
import '../../security/key_utils.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_widgets.dart';

/// Opens the password generator in a dialog. When [allowUse] is true, returns
/// the chosen password (or null).
Future<String?> showPasswordGenerator(
  BuildContext context, {
  String title = 'Password Generator',
  String actionLabel = 'Use Password',
  bool allowUse = true,
}) {
  final hostContext = context;
  return showKnDialog<String>(
    context,
    builder: (ctx) => KnDialogFrame(
      title: title,
      icon: Icons.key_rounded,
      actions: const [],
      child: PasswordGeneratorPanel(
        hostContext: hostContext,
        onUse: allowUse ? (value) => Navigator.of(ctx).pop(value) : null,
        actionLabel: actionLabel,
        onClose: allowUse ? () => Navigator.of(ctx).pop() : null,
      ),
    ),
  );
}

/// Reusable generator panel used by both the dialog and the Toolbox tool.
class PasswordGeneratorPanel extends StatefulWidget {
  const PasswordGeneratorPanel({
    super.key,
    this.hostContext,
    this.onUse,
    this.actionLabel = 'Use Password',
    this.onClose,
  });

  final BuildContext? hostContext;
  final ValueChanged<String>? onUse;
  final String actionLabel;
  final VoidCallback? onClose;

  @override
  State<PasswordGeneratorPanel> createState() => _PasswordGeneratorPanelState();
}

class _PasswordGeneratorPanelState extends State<PasswordGeneratorPanel> {
  PasswordOptions _options = const PasswordOptions();
  late String _password;

  @override
  void initState() {
    super.initState();
    _password = generatePassword(_options);
  }

  void _regenerate() {
    setState(() => _password = generatePassword(_options));
  }

  void _update(PasswordOptions next) {
    setState(() {
      _options = next;
      _password = generatePassword(_options);
    });
  }

  Future<void> _copy() async {
    final target = widget.hostContext ?? context;
    await knCopy(target, _password, message: 'Generated password copied');
  }

  @override
  Widget build(BuildContext context) {
    final strength = PasswordStrength.estimate(_password);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          decoration: BoxDecoration(
            color: KnColors.bgInput,
            borderRadius: BorderRadius.circular(KnDims.radiusMd),
            border: Border.all(color: KnColors.borderSubtle),
          ),
          child: Row(
            children: [
              Expanded(
                child: SelectableText(
                  _password,
                  style: KnText.mono.copyWith(
                    fontSize: 14,
                    letterSpacing: 0.4,
                    color: KnColors.textPrimary,
                  ),
                ),
              ),
              KnIconButton(
                icon: Icons.refresh_rounded,
                tooltip: 'Regenerate',
                compact: true,
                onPressed: _regenerate,
              ),
              KnIconButton(
                icon: Icons.copy_rounded,
                tooltip: 'Copy',
                compact: true,
                onPressed: _copy,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        KnStrengthMeter(strength: strength),
        const SizedBox(height: 14),
        Row(
          children: [
            const Text('Length', style: KnText.label),
            const Spacer(),
            Text(
              '${_options.length}',
              style: KnText.mono.copyWith(color: KnColors.accent),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            activeTrackColor: KnColors.accent,
            inactiveTrackColor: KnColors.bgSurfaceElevated,
            thumbColor: KnColors.accent,
            overlayColor: KnColors.accentSubtle,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
          ),
          child: Slider(
            value: _options.length.toDouble(),
            min: 8,
            max: 64,
            divisions: 56,
            onChanged: (value) =>
                _update(_options.copyWith(length: value.round())),
          ),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KnChipButton(
              label: 'Lowercase',
              selected: _options.lowercase,
              onTap: () =>
                  _update(_options.copyWith(lowercase: !_options.lowercase)),
            ),
            KnChipButton(
              label: 'Uppercase',
              selected: _options.uppercase,
              onTap: () =>
                  _update(_options.copyWith(uppercase: !_options.uppercase)),
            ),
            KnChipButton(
              label: 'Numbers',
              selected: _options.numbers,
              onTap: () =>
                  _update(_options.copyWith(numbers: !_options.numbers)),
            ),
            KnChipButton(
              label: 'Symbols',
              selected: _options.symbols,
              onTap: () =>
                  _update(_options.copyWith(symbols: !_options.symbols)),
            ),
            KnChipButton(
              label: 'Exclude ambiguous',
              selected: _options.excludeAmbiguous,
              onTap: () => _update(
                _options.copyWith(excludeAmbiguous: !_options.excludeAmbiguous),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(_options.summary, style: KnText.tinyMuted),
        if (widget.onUse != null || widget.onClose != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.onClose != null)
                Expanded(
                  child: KnButton(
                    label: 'Close',
                    variant: KnButtonVariant.secondary,
                    onPressed: widget.onClose,
                  ),
                ),
              if (widget.onUse != null) ...[
                if (widget.onClose != null) const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: KnButton(
                    label: widget.actionLabel,
                    icon: Icons.check_rounded,
                    onPressed: () => widget.onUse!(_password),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}
