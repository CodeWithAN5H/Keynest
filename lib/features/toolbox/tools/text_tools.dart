import 'package:material_ui/material_ui.dart';

import '../../../core/theme/kn_theme.dart';
import '../../../core/utils/tool_utils.dart';
import '../../../widgets/kn_widgets.dart';
import '../tool_runner.dart';

class WordCounterTool extends StatefulWidget {
  const WordCounterTool({super.key});

  @override
  State<WordCounterTool> createState() => _WordCounterToolState();
}

class _WordCounterToolState extends State<WordCounterTool> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stats = countText(_controller.text);
    final items = <(String, String)>[
      ('Characters', '${stats.characters}'),
      ('No spaces', '${stats.charactersNoSpaces}'),
      ('Words', '${stats.words}'),
      ('Sentences', '${stats.sentences}'),
      ('Lines', '${stats.lines}'),
      ('Paragraphs', '${stats.paragraphs}'),
      (
        'Reading time',
        stats.readingMinutes == 0 ? '< 1 min' : '${stats.readingMinutes} min',
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Text',
          hint: 'Type or paste text to analyse it locally',
          maxLines: 10,
          minLines: 6,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 520 ? 4 : 2;
            const spacing = 8.0;
            final width =
                (constraints.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final item in items)
                  SizedBox(
                    width: width,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: KnColors.bgSurface,
                        borderRadius: BorderRadius.circular(KnDims.radiusMd),
                        border: Border.all(color: KnColors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.$1,
                            style: KnText.tinyMuted,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.$2,
                            style: KnText.h3.copyWith(color: KnColors.accent),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class CaseConverterTool extends StatefulWidget {
  const CaseConverterTool({super.key});

  @override
  State<CaseConverterTool> createState() => _CaseConverterToolState();
}

class _CaseConverterToolState extends State<CaseConverterTool> {
  final _controller = TextEditingController();
  String _output = '';
  String _mode = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply(String label, String Function(String input) transform) {
    setState(() {
      _mode = label;
      _output = transform(_controller.text);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Text',
          hint: 'Type or paste text to convert',
          maxLines: 6,
          minLines: 4,
          onChanged: (_) => setState(() {
            if (_mode.isEmpty) return;
          }),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            KnButton(
              label: 'UPPERCASE',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('Upper case', toUpperCaseText),
            ),
            KnButton(
              label: 'lowercase',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('Lower case', toLowerCaseText),
            ),
            KnButton(
              label: 'Title Case',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('Title case', toTitleCaseText),
            ),
            KnButton(
              label: 'Sentence case',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('Sentence case', toSentenceCaseText),
            ),
            KnButton(
              label: 'camelCase',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('camelCase', toCamelCaseText),
            ),
            KnButton(
              label: 'snake_case',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('snake_case', toSnakeCaseText),
            ),
            KnButton(
              label: 'kebab-case',
              variant: KnButtonVariant.secondary,
              compact: true,
              onPressed: () => _apply('kebab-case', toKebabCaseText),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ToolOutputBox(
          text: _output,
          label: _mode.isEmpty ? 'Converted text' : 'Converted text • $_mode',
          placeholder: 'Enter text above, then choose a conversion',
        ),
      ],
    );
  }
}

class _FlagRow extends StatelessWidget {
  const _FlagRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: KnText.small)),
          KnSwitch(value: value, semanticLabel: label, onChanged: onChanged),
        ],
      ),
    );
  }
}

class DuplicateLinesTool extends StatefulWidget {
  const DuplicateLinesTool({super.key});

  @override
  State<DuplicateLinesTool> createState() => _DuplicateLinesToolState();
}

class _DuplicateLinesToolState extends State<DuplicateLinesTool> {
  final _controller = TextEditingController();
  bool _ignoreCase = false;
  bool _trimLines = true;
  bool _removeEmpty = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final result = removeDuplicateLines(
      _controller.text,
      ignoreCase: _ignoreCase,
      trimLines: _trimLines,
      removeEmpty: _removeEmpty,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Lines of text',
          hint: 'One item per line',
          maxLines: 8,
          minLines: 5,
          mono: true,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        _FlagRow(
          label: 'Ignore letter case',
          value: _ignoreCase,
          onChanged: (value) => setState(() => _ignoreCase = value),
        ),
        _FlagRow(
          label: 'Trim spaces around each line',
          value: _trimLines,
          onChanged: (value) => setState(() => _trimLines = value),
        ),
        _FlagRow(
          label: 'Remove empty lines',
          value: _removeEmpty,
          onChanged: (value) => setState(() => _removeEmpty = value),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            KnBadge(
              label:
                  'Removed ${result.removed} line${result.removed == 1 ? '' : 's'}',
              tone: result.removed > 0 ? KnTone.ice : KnTone.neutral,
            ),
          ],
        ),
        const SizedBox(height: 10),
        ToolOutputBox(
          text: result.output,
          label: 'Cleaned lines',
          placeholder: 'Lines without duplicates appear here',
        ),
      ],
    );
  }
}

class LineSorterTool extends StatefulWidget {
  const LineSorterTool({super.key});

  @override
  State<LineSorterTool> createState() => _LineSorterToolState();
}

class _LineSorterToolState extends State<LineSorterTool> {
  final _controller = TextEditingController();
  LineSortMode _mode = LineSortMode.alphabetical;
  bool _ignoreCase = true;
  bool _removeEmpty = true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final output = sortLines(
      _controller.text,
      _mode,
      ignoreCase: _ignoreCase,
      removeEmpty: _removeEmpty,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KnTextField(
          controller: _controller,
          label: 'Lines of text',
          hint: 'One item per line',
          maxLines: 8,
          minLines: 5,
          mono: true,
          autocorrect: false,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        const Text('Sort order', style: KnText.label),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            KnChipButton(
              label: 'A → Z',
              selected: _mode == LineSortMode.alphabetical,
              onTap: () => setState(() => _mode = LineSortMode.alphabetical),
            ),
            KnChipButton(
              label: 'Z → A',
              selected: _mode == LineSortMode.alphabeticalReverse,
              onTap: () =>
                  setState(() => _mode = LineSortMode.alphabeticalReverse),
            ),
            KnChipButton(
              label: 'Shortest first',
              selected: _mode == LineSortMode.lengthAscending,
              onTap: () => setState(() => _mode = LineSortMode.lengthAscending),
            ),
            KnChipButton(
              label: 'Longest first',
              selected: _mode == LineSortMode.lengthDescending,
              onTap: () =>
                  setState(() => _mode = LineSortMode.lengthDescending),
            ),
            KnChipButton(
              label: 'Numeric',
              selected: _mode == LineSortMode.numeric,
              onTap: () => setState(() => _mode = LineSortMode.numeric),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _FlagRow(
          label: 'Ignore letter case',
          value: _ignoreCase,
          onChanged: (value) => setState(() => _ignoreCase = value),
        ),
        _FlagRow(
          label: 'Remove empty lines',
          value: _removeEmpty,
          onChanged: (value) => setState(() => _removeEmpty = value),
        ),
        const SizedBox(height: 10),
        ToolOutputBox(
          text: output,
          label: 'Sorted lines',
          placeholder: 'Sorted lines appear here',
        ),
      ],
    );
  }
}
