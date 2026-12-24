import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_theme.dart';
import '../../core/utils/ui_actions.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_page.dart';
import '../../widgets/kn_widgets.dart';

/// Shared output container for tool results, with copy support.
class ToolOutputBox extends StatelessWidget {
  const ToolOutputBox({
    super.key,
    required this.text,
    this.label = 'Output',
    this.error = false,
    this.monospace = true,
    this.placeholder = 'Output appears here',
  });

  final String text;
  final String label;
  final bool error;
  final bool monospace;
  final String placeholder;

  @override
  Widget build(BuildContext context) {
    final hasText = text.isNotEmpty;
    final style = (monospace ? KnText.mono : KnText.small).copyWith(
      color: error
          ? KnColors.danger
          : (hasText ? KnColors.textPrimary : KnColors.textMuted),
      height: 1.5,
    );
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: KnColors.bgInput,
        borderRadius: BorderRadius.circular(KnDims.radiusMd),
        border: Border.all(
          color: error ? KnColors.dangerBorder : KnColors.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: KnText.sectionLabel.copyWith(
                    color: error ? KnColors.danger : KnColors.textMuted,
                  ),
                ),
              ),
              if (hasText && !error)
                KnIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy output',
                  compact: true,
                  onPressed: () =>
                      knCopy(context, text, message: 'Output copied'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          SelectableText(hasText || error ? text : placeholder, style: style),
        ],
      ),
    );
  }
}

/// Header + tool body, shared by the desktop runner pane and the mobile page.
class ToolRunnerBody extends StatelessWidget {
  const ToolRunnerBody({super.key, required this.tool});

  final KnToolLike tool;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final favorite = app.settings.favoriteTools.contains(tool.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: KnColors.accentSubtle,
                borderRadius: BorderRadius.circular(KnDims.radiusMd),
                border: Border.all(color: KnColors.accentBorder),
              ),
              child: Icon(tool.icon, size: 19, color: KnColors.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(tool.name, style: KnText.h3),
                  const SizedBox(height: 3),
                  Text(tool.description, style: KnText.small),
                ],
              ),
            ),
            const SizedBox(width: 8),
            KnIconButton(
              icon: favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: favorite ? KnColors.accent : null,
              tooltip: favorite
                  ? 'Remove from favourites'
                  : 'Add to favourites',
              onPressed: () => app.toggleToolFavorite(tool.id),
            ),
          ],
        ),
        const SizedBox(height: 16),
        tool.build(context),
      ],
    );
  }
}

/// Minimal interface so tool_runner does not depend on the registry directly.
abstract class KnToolLike {
  String get id;
  String get name;
  String get description;
  IconData get icon;
  Widget build(BuildContext context);
}

/// Mobile page wrapper for a single tool.
class ToolRunnerPage extends StatelessWidget {
  const ToolRunnerPage({super.key, required this.tool});

  final KnToolLike tool;

  @override
  Widget build(BuildContext context) {
    return KnPageScaffold(
      title: tool.name,
      subtitle: 'Offline utility',
      maxWidth: 760,
      child: ToolRunnerBody(tool: tool),
    );
  }
}
