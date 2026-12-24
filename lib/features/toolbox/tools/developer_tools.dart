import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/kn_theme.dart';
import '../../../core/utils/tool_utils.dart';
import '../../../core/utils/ui_actions.dart';
import '../../../widgets/kn_widgets.dart';
import '../tool_runner.dart';

class JsonFormatterTool extends StatefulWidget {
  const JsonFormatterTool({super.key});

  @override
  State<JsonFormatterTool> createState() => _JsonFormatterToolState();
}

class _JsonFormatterToolState extends State<JsonFormatterTool> {
  final _controller = TextEditingController();
  String _output = '';
  String? _error;
  String? _status;
  bool _statusOk = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _run(String? Function(String input) action, String statusText) {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      setState(() {
        _error = 'Enter JSON first.';
        _output = '';
        _status = null;
      });
      return;
    }
    try {
      final result = action(input);
      setState(() {
        _error = null;
        _output = result ?? _output;
        _status = statusText;
        _statusOk = true;
      });
    } on FormatException catch (e) {
      setState(() {
        _error = 'Invalid JSON: ${e.message}';
        _output = '';
        _status = null;
      });
    } catch (_) {
      setState(() {
        _error = 'Invalid JSON. Check the syntax and try again.';
        _output = '';
        _status = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'JSON input',
          hint: '{"name": "Keynest", "offline": true}',
          maxLines: 8,
          minLines: 5,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {
            _status = null;
          }),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KnButton(
              label: 'Format',
              icon: Icons.format_align_left_rounded,
              compact: true,
              onPressed: () => _run((input) => formatJson(input), 'Valid JSON'),
            ),
            KnButton(
              label: 'Minify',
              icon: Icons.compress_rounded,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _run(minifyJson, 'Valid JSON'),
            ),
            KnButton(
              label: 'Validate',
              icon: Icons.fact_check_outlined,
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _run((input) {
                final decoded = jsonDecode(input);
                final kind = decoded is Map
                    ? 'object with ${decoded.length} key(s)'
                    : decoded is List
                    ? 'array with ${decoded.length} item(s)'
                    : 'single ${decoded.runtimeType.toString().toLowerCase()} value';
                return 'Valid JSON — $kind.';
              }, 'Valid JSON'),
            ),
            KnButton(
              label: 'Clear',
              variant: KnButtonVariant.ghost,
              compact: true,
              onPressed: () {
                _controller.clear();
                setState(() {
                  _output = '';
                  _error = null;
                  _status = null;
                });
              },
            ),
          ],
        ),
        if (_status != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              KnBadge(
                label: _status!,
                tone: _statusOk ? KnTone.success : KnTone.danger,
                icon: _statusOk
                    ? Icons.check_rounded
                    : Icons.error_outline_rounded,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else if (_output.isNotEmpty)
          ToolOutputBox(
            text: _output,
            label: _status == 'Valid JSON' ? 'Formatted output' : 'Output',
          )
        else
          const ToolOutputBox(
            text: '',
            placeholder: 'Formatted JSON appears here',
          ),
      ],
    );
  }
}

class Base64Tool extends StatefulWidget {
  const Base64Tool({super.key});

  @override
  State<Base64Tool> createState() => _Base64ToolState();
}

class _Base64ToolState extends State<Base64Tool> {
  final _controller = TextEditingController();
  bool _decode = false;
  String _output = '';
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update() {
    final input = _controller.text;
    if (input.isEmpty) {
      setState(() {
        _output = '';
        _error = null;
      });
      return;
    }
    try {
      final value = _decode ? decodeBase64(input) : encodeBase64(input);
      setState(() {
        _output = value;
        _error = null;
      });
    } catch (_) {
      setState(() {
        _output = '';
        _error = _decode
            ? 'Invalid Base64 input. Check that the text is complete Base64.'
            : 'This text could not be encoded.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            KnChipButton(
              label: 'Encode text → Base64',
              selected: !_decode,
              onTap: () {
                setState(() => _decode = false);
                _update();
              },
            ),
            KnChipButton(
              label: 'Decode Base64 → text',
              selected: _decode,
              onTap: () {
                setState(() => _decode = true);
                _update();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        KnTextField(
          controller: _controller,
          label: _decode ? 'Base64 input' : 'Text input',
          hint: _decode ? 'S2V5bmVzdA==' : 'Type text to encode',
          maxLines: 5,
          minLines: 3,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => _update(),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else
          ToolOutputBox(
            text: _output,
            label: _decode ? 'Decoded text' : 'Base64 output',
            placeholder: _decode
                ? 'Decoded text appears here'
                : 'Base64 output appears here',
          ),
      ],
    );
  }
}

class UrlCodecTool extends StatefulWidget {
  const UrlCodecTool({super.key});

  @override
  State<UrlCodecTool> createState() => _UrlCodecToolState();
}

class _UrlCodecToolState extends State<UrlCodecTool> {
  final _controller = TextEditingController();
  bool _decode = false;
  String _output = '';
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _update() {
    final input = _controller.text;
    if (input.isEmpty) {
      setState(() {
        _output = '';
        _error = null;
      });
      return;
    }
    try {
      final value = _decode
          ? decodeUrlComponent(input)
          : encodeUrlComponent(input);
      setState(() {
        _output = value;
        _error = null;
      });
    } catch (_) {
      setState(() {
        _output = '';
        _error =
            'Invalid percent-encoding. Check the % sequences in the input.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            KnChipButton(
              label: 'Encode component',
              selected: !_decode,
              onTap: () {
                setState(() => _decode = false);
                _update();
              },
            ),
            KnChipButton(
              label: 'Decode component',
              selected: _decode,
              onTap: () {
                setState(() => _decode = true);
                _update();
              },
            ),
          ],
        ),
        const SizedBox(height: 12),
        KnTextField(
          controller: _controller,
          label: 'Input',
          hint: _decode
              ? 'https%3A%2F%2Fkeynest.dev%2F%3Fa%3D1'
              : 'Search terms & symbols?',
          maxLines: 4,
          minLines: 2,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => _update(),
        ),
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else
          ToolOutputBox(
            text: _output,
            label: _decode ? 'Decoded text' : 'Encoded component',
            placeholder: 'Result appears here',
          ),
      ],
    );
  }
}

class UuidGeneratorTool extends StatefulWidget {
  const UuidGeneratorTool({super.key});

  @override
  State<UuidGeneratorTool> createState() => _UuidGeneratorToolState();
}

class _UuidGeneratorToolState extends State<UuidGeneratorTool> {
  static const _uuid = Uuid();
  int _count = 5;
  bool _uppercase = false;
  List<String> _values = List.generate(5, (_) => _uuid.v4());

  void _generate() {
    setState(() {
      _values = List.generate(_count, (_) => _uuid.v4());
    });
  }

  @override
  Widget build(BuildContext context) {
    final shown = _uppercase
        ? _values.map((e) => e.toUpperCase()).join('\n')
        : _values.join('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('How many UUIDs?', style: KnText.label),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final count in const [1, 5, 10, 25])
              KnChipButton(
                label: '$count',
                selected: _count == count,
                onTap: () {
                  setState(() => _count = count);
                  _generate();
                },
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: Text('Uppercase', style: KnText.small)),
            KnSwitch(
              value: _uppercase,
              semanticLabel: 'Uppercase UUIDs',
              onChanged: (value) => setState(() => _uppercase = value),
            ),
          ],
        ),
        const SizedBox(height: 10),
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
        ToolOutputBox(text: shown, label: 'UUID v4'),
      ],
    );
  }
}

class JwtDecoderTool extends StatefulWidget {
  const JwtDecoderTool({super.key});

  @override
  State<JwtDecoderTool> createState() => _JwtDecoderToolState();
}

class _JwtDecoderToolState extends State<JwtDecoderTool> {
  final _controller = TextEditingController();
  String _output = '';
  String? _error;
  String? _expiry;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _decode() {
    final input = _controller.text.trim();
    if (input.isEmpty) {
      setState(() {
        _output = '';
        _error = null;
        _expiry = null;
      });
      return;
    }
    try {
      final parts = decodeJwt(input);
      const encoder = JsonEncoder.withIndent('  ');
      final header = encoder.convert(parts.header);
      final payload = encoder.convert(parts.payload);
      final expiry = jwtExpiryStatus(parts.payload);
      final buffer = StringBuffer()
        ..writeln('HEADER')
        ..writeln(header)
        ..writeln()
        ..writeln('PAYLOAD')
        ..writeln(payload)
        ..writeln()
        ..writeln('SIGNATURE (NOT VERIFIED)')
        ..write(parts.signature.isEmpty ? '(empty)' : parts.signature);
      if (expiry != null) {
        buffer
          ..writeln()
          ..writeln()
          ..writeln('EXPIRY')
          ..write(expiry);
      }
      setState(() {
        _output = buffer.toString();
        _error = null;
        _expiry = expiry;
      });
    } on FormatException catch (e) {
      setState(() {
        _output = '';
        _error = 'Invalid JWT: ${e.message}';
        _expiry = null;
      });
    } catch (_) {
      setState(() {
        _output = '';
        _error = 'Could not decode this token. Make sure it is a complete JWT.';
        _expiry = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final expired = _expiry != null && _expiry!.startsWith('Expired');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'JWT token',
          hint: 'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjM0In0.signature',
          maxLines: 4,
          minLines: 3,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => _decode(),
        ),
        if (_expiry != null) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              KnBadge(
                label: _expiry!,
                tone: expired ? KnTone.danger : KnTone.success,
                icon: expired ? Icons.timer_off_outlined : Icons.timer_outlined,
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        if (_error != null)
          ToolOutputBox(text: _error!, label: 'Error', error: true)
        else
          ToolOutputBox(
            text: _output,
            label: 'Decoded token',
            monospace: true,
            placeholder: 'Decoded header, payload and signature appear here',
          ),
        const SizedBox(height: 10),
        Text(
          'Signatures are not verified. Tokens are decoded locally and never sent anywhere.',
          style: KnText.tinyMuted,
        ),
      ],
    );
  }
}

class TextDiffTool extends StatefulWidget {
  const TextDiffTool({super.key});

  @override
  State<TextDiffTool> createState() => _TextDiffToolState();
}

class _TextDiffToolState extends State<TextDiffTool> {
  final _original = TextEditingController();
  final _changed = TextEditingController();

  @override
  void dispose() {
    _original.dispose();
    _changed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = diffLines(_original.text, _changed.text);
    final added = lines.where((l) => l.kind == DiffKind.added).length;
    final removed = lines.where((l) => l.kind == DiffKind.removed).length;
    final hasInput = _original.text.isNotEmpty || _changed.text.isNotEmpty;
    final plain = lines
        .map(
          (l) =>
              '${l.kind == DiffKind.added
                  ? '+'
                  : l.kind == DiffKind.removed
                  ? '-'
                  : ' '}${l.text}',
        )
        .join('\n');
    final display = lines.length > 800 ? lines.sublist(0, 800) : lines;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _original,
          label: 'Original text',
          hint: 'First version',
          maxLines: 6,
          minLines: 4,
          mono: true,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        KnTextField(
          controller: _changed,
          label: 'Changed text',
          hint: 'Second version',
          maxLines: 6,
          minLines: 4,
          mono: true,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: KnColors.bgInput,
            borderRadius: BorderRadius.circular(KnDims.radiusMd),
            border: Border.all(color: KnColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text('DIFF', style: KnText.sectionLabel),
                  ),
                  if (hasInput) ...[
                    Text(
                      '+$added added  −$removed removed',
                      style: KnText.tinyMuted,
                    ),
                    KnIconButton(
                      icon: Icons.copy_rounded,
                      tooltip: 'Copy diff',
                      compact: true,
                      onPressed: () =>
                          knCopy(context, plain, message: 'Diff copied'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              if (!hasInput)
                const Text(
                  'Enter text in both boxes to compare them line by line.',
                  style: KnText.small,
                )
              else
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 360),
                  child: SingleChildScrollView(
                    child: SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final line in display)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              color: switch (line.kind) {
                                DiffKind.added => KnColors.successBg,
                                DiffKind.removed => KnColors.dangerBg,
                                DiffKind.same => Colors.transparent,
                              },
                              child: Text(
                                '${line.kind == DiffKind.added
                                    ? '+'
                                    : line.kind == DiffKind.removed
                                    ? '-'
                                    : ' '} ${line.text}',
                                style: KnText.mono.copyWith(
                                  fontSize: 12.5,
                                  color: switch (line.kind) {
                                    DiffKind.added => KnColors.success,
                                    DiffKind.removed => KnColors.danger,
                                    DiffKind.same => KnColors.textSecondary,
                                  },
                                ),
                              ),
                            ),
                          if (lines.length > 800)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                'Diff truncated to the first 800 lines for display. The copied diff includes all lines.',
                                style: KnText.tinyMuted,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class UrlStripperTool extends StatefulWidget {
  const UrlStripperTool({super.key});

  @override
  State<UrlStripperTool> createState() => _UrlStripperToolState();
}

class _UrlStripperToolState extends State<UrlStripperTool> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final input = _controller.text;
    final cleaned = <String>[];
    final errors = <String>[];
    final removedKeys = <String>{};
    var anyChanged = false;
    var processed = 0;
    final rawLines = input.split('\n');
    for (var i = 0; i < rawLines.length; i++) {
      final line = rawLines[i].trim();
      if (line.isEmpty) continue;
      processed++;
      try {
        final result = stripTrackingParams(line);
        cleaned.add(result.url);
        if (result.changed) {
          anyChanged = true;
          removedKeys.addAll(result.removed);
        }
      } on FormatException catch (e) {
        errors.add('Line ${i + 1}: ${e.message}');
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'URL (one per line)',
          hint: 'https://example.com/page?utm_source=news&id=42',
          maxLines: 4,
          minLines: 2,
          mono: true,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        if (processed > 0 && errors.isEmpty)
          Text(
            anyChanged
                ? 'Removed ${removedKeys.length} tracking parameter${removedKeys.length == 1 ? '' : 's'}: ${removedKeys.join(', ')}'
                : 'No tracking parameters found in these links.',
            style: KnText.tiny.copyWith(
              color: anyChanged ? KnColors.success : KnColors.textSecondary,
            ),
          ),
        const SizedBox(height: 12),
        if (errors.isNotEmpty)
          ToolOutputBox(text: errors.join('\n'), label: 'Error', error: true)
        else
          ToolOutputBox(
            text: cleaned.join('\n'),
            label: 'Cleaned links',
            placeholder: 'Cleaned links appear here',
          ),
        const SizedBox(height: 10),
        Text(
          'Removes utm_* parameters and common click IDs such as fbclid, gclid and msclkid.',
          style: KnText.tinyMuted,
        ),
      ],
    );
  }
}
