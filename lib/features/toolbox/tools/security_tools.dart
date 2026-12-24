import 'package:material_ui/material_ui.dart';

import '../../../core/theme/kn_theme.dart';
import '../../../core/utils/tool_utils.dart';
import '../../../security/key_utils.dart';
import '../../../widgets/kn_widgets.dart';
import '../../vault/password_generator.dart';
import '../tool_runner.dart';

class PasswordGeneratorTool extends StatelessWidget {
  const PasswordGeneratorTool({super.key});

  @override
  Widget build(BuildContext context) {
    return const PasswordGeneratorPanel();
  }
}

class PasswordStrengthTool extends StatefulWidget {
  const PasswordStrengthTool({super.key});

  @override
  State<PasswordStrengthTool> createState() => _PasswordStrengthToolState();
}

class _PasswordStrengthToolState extends State<PasswordStrengthTool> {
  final _controller = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final password = _controller.text;
    final strength = PasswordStrength.estimate(password);
    final hasLower = RegExp(r'[a-z]').hasMatch(password);
    final hasUpper = RegExp(r'[A-Z]').hasMatch(password);
    final hasNumber = RegExp(r'[0-9]').hasMatch(password);
    final hasSymbol = RegExp(r'[^a-zA-Z0-9]').hasMatch(password);
    final unique = password.split('').toSet().length;
    final noRepeatRun = !(unique <= 2 && password.length > 4);
    final checks = <(String, bool)>[
      ('At least 12 characters', password.length >= 12),
      ('Upper and lowercase letters', hasLower && hasUpper),
      ('Contains numbers', hasNumber),
      ('Contains symbols', hasSymbol),
      ('No long run of repeated characters', noRepeatRun),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Password to check',
          hint: 'Type or paste a password',
          obscureText: _obscure,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
          suffixIcon: KnIconButton(
            icon: _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
            tooltip: _obscure ? 'Show password' : 'Hide password',
            compact: true,
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        const SizedBox(height: 14),
        if (password.isEmpty)
          const ToolOutputBox(
            text: '',
            label: 'Strength',
            monospace: false,
            placeholder: 'Type or paste a password to see its strength. It is checked locally and never stored.',
          )
        else ...[
          KnStrengthMeter(strength: strength),
          const SizedBox(height: 12),
          _EstimateRow(
            label: 'Offline attack (10 billion guesses/sec)',
            value: estimateCrackTime(strength.bits),
          ),
          const SizedBox(height: 6),
          _EstimateRow(
            label: 'Online attack (100 guesses/sec)',
            value: estimateCrackTime(strength.bits, guessesPerSecond: 100),
          ),
          const KnDivider(height: 20),
          for (final check in checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Icon(
                    check.$2
                        ? Icons.check_circle_outline_rounded
                        : Icons.cancel_outlined,
                    size: 15,
                    color: check.$2 ? KnColors.success : KnColors.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      check.$1,
                      style: KnText.small.copyWith(
                        color: KnColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Text(
            'Estimates assume random passwords. Common words and reused passwords are easier to guess than the entropy estimate suggests.',
            style: KnText.tinyMuted,
          ),
        ],
      ],
    );
  }
}

class _EstimateRow extends StatelessWidget {
  const _EstimateRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: Text(label, style: KnText.tiny)),
        const SizedBox(width: 10),
        Expanded(
          flex: 4,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: KnText.tiny.copyWith(
              color: KnColors.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

enum _RandomKind { hex, base64, digits, passphrase }

class RandomDataTool extends StatefulWidget {
  const RandomDataTool({super.key});

  @override
  State<RandomDataTool> createState() => _RandomDataToolState();
}

class _RandomDataToolState extends State<RandomDataTool> {
  _RandomKind _kind = _RandomKind.hex;
  int _bytes = 16;
  int _digits = 16;
  int _words = 4;
  String _output = '';

  @override
  void initState() {
    super.initState();
    _generate();
  }

  void _generate() {
    setState(() {
      _output = switch (_kind) {
        _RandomKind.hex => randomHex(_bytes),
        _RandomKind.base64 => randomBase64(_bytes),
        _RandomKind.digits => randomIntegerString(_digits),
        _RandomKind.passphrase => generatePassphrase(_words),
      };
    });
  }

  @override
  Widget build(BuildContext context) {
    final sizeOptions = switch (_kind) {
      _RandomKind.hex || _RandomKind.base64 => const [8, 16, 32, 64],
      _RandomKind.digits => const [8, 16, 32, 64],
      _RandomKind.passphrase => const [3, 4, 5, 6],
    };
    final selectedSize = switch (_kind) {
      _RandomKind.hex || _RandomKind.base64 => _bytes,
      _RandomKind.digits => _digits,
      _RandomKind.passphrase => _words,
    };
    final sizeLabel = switch (_kind) {
      _RandomKind.hex || _RandomKind.base64 => 'Size in bytes',
      _RandomKind.digits => 'Number of digits',
      _RandomKind.passphrase => 'Number of words',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('Data type', style: KnText.label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final kind in _RandomKind.values)
              KnChipButton(
                label: switch (kind) {
                  _RandomKind.hex => 'Hex',
                  _RandomKind.base64 => 'Base64',
                  _RandomKind.digits => 'Digits',
                  _RandomKind.passphrase => 'Passphrase',
                },
                selected: _kind == kind,
                onTap: () {
                  _kind = kind;
                  _generate();
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(sizeLabel, style: KnText.label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final size in sizeOptions)
              KnChipButton(
                label: '$size',
                selected: selectedSize == size,
                onTap: () {
                  if (_kind == _RandomKind.digits) {
                    _digits = size;
                  } else if (_kind == _RandomKind.passphrase) {
                    _words = size;
                  } else {
                    _bytes = size;
                  }
                  _generate();
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: KnButton(
            label: 'Generate new',
            icon: Icons.refresh_rounded,
            compact: true,
            onPressed: _generate,
          ),
        ),
        const SizedBox(height: 12),
        ToolOutputBox(text: _output, label: 'Random output'),
        const SizedBox(height: 10),
        Text(
          'Uses the operating system secure random source. Values are generated locally and never leave this device.',
          style: KnText.tinyMuted,
        ),
      ],
    );
  }
}
