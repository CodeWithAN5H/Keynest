import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_widgets.dart';
import 'tool_registry.dart';
import 'tool_runner.dart';

class ToolboxScreen extends StatefulWidget {
  const ToolboxScreen({
    super.key,
    required this.desktop,
    required this.targetTool,
  });

  final bool desktop;
  final ValueNotifier<String?> targetTool;

  @override
  State<ToolboxScreen> createState() => _ToolboxScreenState();
}

class _ToolboxScreenState extends State<ToolboxScreen> {
  final _searchController = TextEditingController();
  ToolCategory? _category;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    widget.targetTool.addListener(_applyTarget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyTarget());
  }

  @override
  void didUpdateWidget(covariant ToolboxScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetTool != widget.targetTool) {
      oldWidget.targetTool.removeListener(_applyTarget);
      widget.targetTool.addListener(_applyTarget);
    }
  }

  @override
  void dispose() {
    widget.targetTool.removeListener(_applyTarget);
    _searchController.dispose();
    super.dispose();
  }

  void _applyTarget() {
    final id = widget.targetTool.value;
    if (id == null || !mounted) return;
    widget.targetTool.value = null;
    final tool = findTool(id);
    if (tool == null) return;
    _openTool(tool);
  }

  void _openTool(KnTool tool) {
    context.read<AppController>().markToolUsed(tool.id);
    if (widget.desktop) {
      setState(() => _selectedId = tool.id);
    } else {
      Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => ToolRunnerPage(tool: tool)),
      );
    }
  }

  List<KnTool> _filtered() {
    final query = _searchController.text.trim().toLowerCase();
    return allTools.where((tool) {
      final matchCategory = _category == null || tool.category == _category;
      final matchQuery =
          query.isEmpty ||
          tool.name.toLowerCase().contains(query) ||
          tool.description.toLowerCase().contains(query) ||
          tool.category.label.toLowerCase().contains(query);
      return matchCategory && matchQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final filtered = _filtered();

    if (widget.desktop) {
      if (_selectedId == null && filtered.isNotEmpty) {
        _selectedId = filtered.first.id;
      }
      KnTool? selected = findTool(_selectedId ?? '');
      if (selected != null && !filtered.any((t) => t.id == selected!.id)) {
        selected = filtered.isEmpty ? null : filtered.first;
        _selectedId = selected?.id;
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: KnDims.listPaneWidth,
              child: _buildToolList(app, filtered),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: selected == null
                  ? KnCard(
                      radius: KnDims.radiusXl,
                      child: const KnEmptyState(
                        icon: Icons.handyman_rounded,
                        title: 'No tool selected',
                        message: 'Choose a utility from the list to start using it offline.',
                      ),
                    )
                  : KnCard(
                      radius: KnDims.radiusXl,
                      padding: const EdgeInsets.all(24),
                      child: SingleChildScrollView(
                        child: KeyedSubtree(
                          key: ValueKey('tool-${selected.id}'),
                          child: ToolRunnerBody(tool: selected),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: _buildToolList(app, filtered),
    );
  }

  Widget _buildToolList(AppController app, List<KnTool> filtered) {
    final query = _searchController.text.trim();
    final isBrowsing = query.isEmpty && _category == null;
    final favoriteIds = app.settings.favoriteTools;
    final favourites = allTools
        .where((t) => favoriteIds.contains(t.id))
        .toList();
    final recent = <KnTool>[];
    for (final id in app.settings.recentTools) {
      final tool = findTool(id);
      if (tool != null && !recent.any((t) => t.id == tool.id)) recent.add(tool);
    }
    final showRecent = isBrowsing && recent.isNotEmpty;

    final rows = <Widget>[];
    void addSection(String title) {
      if (rows.isNotEmpty) rows.add(const SizedBox(height: 14));
      rows.add(KnSectionLabel(title));
    }

    void addToolRow(KnTool tool) {
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ToolRow(
            tool: tool,
            selected: widget.desktop && tool.id == _selectedId,
            favorite: favoriteIds.contains(tool.id),
            showChevron: !widget.desktop,
            onTap: () => _openTool(tool),
            onToggleFavorite: () => app.toggleToolFavorite(tool.id),
          ),
        ),
      );
    }

    if (filtered.isEmpty) {
      rows.add(
        KnEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No tools match',
          message: 'Try a different search or category.',
          action: KnButton(
            label: 'Clear filters',
            variant: KnButtonVariant.secondary,
            compact: true,
            onPressed: () {
              _searchController.clear();
              setState(() => _category = null);
            },
          ),
        ),
      );
    } else if (isBrowsing) {
      if (favourites.isNotEmpty) {
        addSection('Favourites');
        for (final tool in favourites) {
          addToolRow(tool);
        }
      }
      if (showRecent) {
        addSection('Recently used');
        for (final tool in recent.take(4)) {
          addToolRow(tool);
        }
      }
      for (final category in ToolCategory.values) {
        final tools = filtered.where((t) => t.category == category).toList();
        if (tools.isEmpty) continue;
        addSection(category.label);
        for (final tool in tools) {
          addToolRow(tool);
        }
      }
    } else {
      if (_category != null) {
        addSection(_category!.label);
      }
      for (final tool in filtered) {
        addToolRow(tool);
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                app.settings.favoriteTools.isEmpty
                    ? '${allTools.length} offline tools'
                    : '${allTools.length} offline tools • ${app.settings.favoriteTools.length} favourite',
                style: widget.desktop ? KnText.cardTitle : KnText.tiny,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        KnSearchField(
          controller: _searchController,
          hint: 'Search utilities…',
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              KnChipButton(
                label: 'All',
                selected: _category == null,
                onTap: () => setState(() => _category = null),
              ),
              const SizedBox(width: 6),
              for (final category in ToolCategory.values) ...[
                KnChipButton(
                  label: category.label,
                  selected: _category == category,
                  onTap: () => setState(() => _category = category),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: rows,
          ),
        ),
      ],
    );
  }
}

class _ToolRow extends StatefulWidget {
  const _ToolRow({
    required this.tool,
    required this.selected,
    required this.favorite,
    required this.showChevron,
    required this.onTap,
    required this.onToggleFavorite,
  });

  final KnTool tool;
  final bool selected;
  final bool favorite;
  final bool showChevron;
  final VoidCallback onTap;
  final VoidCallback onToggleFavorite;

  @override
  State<_ToolRow> createState() => _ToolRowState();
}

class _ToolRowState extends State<_ToolRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final tool = widget.tool;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? KnColors.accentSubtle
                : (_hover ? KnColors.bgSurfaceElevated : KnColors.bgSurface),
            borderRadius: BorderRadius.circular(KnDims.radiusLg),
            border: Border.all(
              color: selected
                  ? KnColors.accentBorder
                  : (_hover ? KnColors.borderDefault : KnColors.borderSubtle),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: KnColors.bgSurfaceElevated,
                  borderRadius: BorderRadius.circular(KnDims.radiusMd),
                  border: Border.all(color: KnColors.borderSubtle),
                ),
                child: Icon(tool.icon, size: 17, color: KnColors.accent),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tool.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.label.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      tool.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.tiny,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              KnIconButton(
                icon: widget.favorite
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                color: widget.favorite ? KnColors.accent : KnColors.textMuted,
                tooltip: widget.favorite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
                compact: true,
                onPressed: widget.onToggleFavorite,
              ),
              if (widget.showChevron)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: KnColors.textMuted,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
