import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_theme.dart';
import '../../models/vault_item.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_widgets.dart';
import 'vault_detail.dart';

class VaultScreen extends StatefulWidget {
  const VaultScreen({
    super.key,
    required this.desktop,
    required this.targetEntry,
    required this.searchQuery,
    required this.onSearchChanged,
  });

  final bool desktop;
  final ValueNotifier<String?> targetEntry;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;

  @override
  State<VaultScreen> createState() => _VaultScreenState();
}

class _VaultScreenState extends State<VaultScreen> {
  late final TextEditingController _searchController;
  String _filter = 'all';
  String? _folder;
  String _sort = 'updated';
  String? _selectedId;

  static const _filters = [
    ('all', 'All'),
    ('fav', 'Favourites'),
    ('password', 'Passwords'),
    ('note', 'Notes'),
    ('recovery', 'Recovery'),
    ('identity', 'Identity'),
  ];

  static const _sortOptions = [
    ('updated', 'Recently updated'),
    ('accessed', 'Recently opened'),
    ('name', 'Name (A–Z)'),
    ('type', 'Type'),
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.searchQuery);
    widget.targetEntry.addListener(_applyTarget);
    WidgetsBinding.instance.addPostFrameCallback((_) => _applyTarget());
  }

  @override
  void didUpdateWidget(covariant VaultScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.searchQuery != _searchController.text) {
      _searchController.text = widget.searchQuery;
    }
    if (oldWidget.targetEntry != widget.targetEntry) {
      oldWidget.targetEntry.removeListener(_applyTarget);
      widget.targetEntry.addListener(_applyTarget);
    }
  }

  @override
  void dispose() {
    widget.targetEntry.removeListener(_applyTarget);
    _searchController.dispose();
    super.dispose();
  }

  void _applyTarget() {
    final id = widget.targetEntry.value;
    if (id == null || !mounted) return;
    widget.targetEntry.value = null;
    final app = context.read<AppController>();
    for (final entry in app.items) {
      if (entry.id == id) {
        _openEntry(entry);
        return;
      }
    }
  }

  void _openEntry(VaultItem entry) {
    final app = context.read<AppController>();
    app.markAccessed(entry.id);
    if (widget.desktop) {
      setState(() => _selectedId = entry.id);
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => VaultDetailPage(itemId: entry.id)),
      );
    }
  }

  List<VaultItem> _filtered(AppController app) {
    final query = _searchController.text.trim().toLowerCase();
    final list = app.items.where((entry) {
      final matchFilter = switch (_filter) {
        'all' => true,
        'fav' => entry.favorite,
        _ => entry.type.name == _filter,
      };
      final matchFolder = _folder == null || entry.folder == _folder;
      final matchQuery =
          query.isEmpty ||
          entry.title.toLowerCase().contains(query) ||
          entry.username.toLowerCase().contains(query) ||
          entry.folder.toLowerCase().contains(query) ||
          entry.notes.toLowerCase().contains(query) ||
          entry.tags.any((tag) => tag.toLowerCase().contains(query));
      return matchFilter && matchFolder && matchQuery;
    }).toList();
    switch (_sort) {
      case 'name':
        list.sort(
          (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
        );
      case 'accessed':
        list.sort(
          (a, b) => (b.lastAccessedAt ?? DateTime.fromMillisecondsSinceEpoch(0))
              .compareTo(
                a.lastAccessedAt ?? DateTime.fromMillisecondsSinceEpoch(0),
              ),
        );
      case 'type':
        list.sort((a, b) {
          final byType = a.type.index.compareTo(b.type.index);
          return byType != 0
              ? byType
              : a.title.toLowerCase().compareTo(b.title.toLowerCase());
        });
      default:
        list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    }
    return list;
  }

  Future<void> _addEntry() async {
    await openVaultEditor(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final filtered = _filtered(app);

    if (widget.desktop) {
      if (_selectedId == null && app.items.isNotEmpty) {
        // Auto-select the first visible entry on desktop.
        final first = filtered.isNotEmpty ? filtered.first : app.items.first;
        _selectedId = first.id;
      }
      return Padding(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: KnDims.listPaneWidth,
              child: _buildList(app, filtered),
            ),
            const SizedBox(width: 16),
            Expanded(child: _buildDetailPane(app, filtered)),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: _buildList(app, filtered),
    );
  }

  Widget _buildList(AppController app, List<VaultItem> filtered) {
    final folders = <String>{};
    for (final entry in app.items) {
      folders.add(entry.folder);
    }
    final folderList = folders.toList()..sort();
    if (_folder != null && !folders.contains(_folder)) {
      _folder = null;
    }
    final sortLabel = _sortOptions
        .firstWhere((e) => e.$1 == _sort, orElse: () => _sortOptions.first)
        .$2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                app.items.isEmpty
                    ? 'Entries'
                    : '${filtered.length} of ${app.items.length} entries',
                style: widget.desktop ? KnText.cardTitle : KnText.tiny,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            KnButton(
              label: 'New Entry',
              icon: Icons.add_rounded,
              compact: true,
              onPressed: _addEntry,
            ),
          ],
        ),
        const SizedBox(height: 10),
        KnSearchField(
          controller: _searchController,
          hint: 'Search passwords, notes, codes…',
          onChanged: (value) {
            setState(() {});
            widget.onSearchChanged(value);
          },
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in _filters) ...[
                KnChipButton(
                  label: f.$2,
                  selected: _filter == f.$1,
                  onTap: () => setState(() => _filter = f.$1),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MenuPicker(
                label: _folder == null ? 'All folders' : _folder!,
                icon: Icons.folder_outlined,
                entries: [
                  ('__all__', 'All folders'),
                  for (final folder in folderList) (folder, folder),
                ],
                selected: _folder ?? '__all__',
                onSelected: (value) =>
                    setState(() => _folder = value == '__all__' ? null : value),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MenuPicker(
                label: sortLabel,
                icon: Icons.sort_rounded,
                entries: _sortOptions,
                selected: _sort,
                onSelected: (value) => setState(() => _sort = value),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Expanded(
          child: filtered.isEmpty
              ? (app.items.isEmpty
                    ? KnEmptyState(
                        icon: Icons.lock_outline_rounded,
                        title: 'Your vault is empty',
                        message: 'Add passwords, secure notes, recovery codes and identity records. Everything is encrypted before it is saved.',
                        action: KnButton(
                          label: 'Add your first entry',
                          icon: Icons.add_rounded,
                          onPressed: _addEntry,
                        ),
                      )
                    : const KnEmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'No matching entries',
                        message: 'Try a different search, folder or filter to find what you need.',
                      ))
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96, top: 2),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return _VaultRow(
                      entry: entry,
                      selected: widget.desktop && entry.id == _selectedId,
                      showChevron: !widget.desktop,
                      onTap: () => _openEntry(entry),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDetailPane(AppController app, List<VaultItem> filtered) {
    VaultItem? selected;
    if (_selectedId != null) {
      for (final entry in app.items) {
        if (entry.id == _selectedId) {
          selected = entry;
          break;
        }
      }
    }
    final current = selected;
    if (current == null) {
      return KnCard(
        radius: KnDims.radiusXl,
        child: Center(
          child: app.items.isEmpty
              ? KnEmptyState(
                  icon: Icons.lock_outline_rounded,
                  title: 'No entry selected',
                  message: 'Create an entry to see its protected details here.',
                  action: KnButton(
                    label: 'New Entry',
                    icon: Icons.add_rounded,
                    onPressed: _addEntry,
                  ),
                )
              : const KnEmptyState(
                  icon: Icons.touch_app_outlined,
                  title: 'Select an entry',
                  message: 'Pick an entry on the left to inspect its details.',
                ),
        ),
      );
    }
    return KnCard(
      radius: KnDims.radiusXl,
      padding: const EdgeInsets.all(24),
      child: VaultDetailView(
        item: current,
        onEdit: () => openVaultEditor(context, item: current),
        onDelete: () => _deleteEntry(current),
        onToggleFavorite: () => app.toggleFavorite(current.id),
      ),
    );
  }

  Future<void> _deleteEntry(VaultItem entry) async {
    final ok = await showKnConfirm(
      context,
      title: 'Delete this entry?',
      message:
          '"${entry.title}" will be permanently removed from your vault. This cannot be undone.',
      confirmLabel: 'Delete entry',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!ok || !mounted) return;
    await context.read<AppController>().deleteItem(entry.id);
    if (mounted) {
      setState(() {
        if (_selectedId == entry.id) _selectedId = null;
      });
      showKnToast(context, 'Entry deleted');
    }
  }
}

class _VaultRow extends StatefulWidget {
  const _VaultRow({
    required this.entry,
    required this.selected,
    required this.showChevron,
    required this.onTap,
  });

  final VaultItem entry;
  final bool selected;
  final bool showChevron;
  final VoidCallback onTap;

  @override
  State<_VaultRow> createState() => _VaultRowState();
}

class _VaultRowState extends State<_VaultRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final selected = widget.selected;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
              KnAvatar(initials: entry.initials, size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KnText.label.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (entry.favorite) ...[
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.star_rounded,
                            size: 13,
                            color: KnColors.accent,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      entry.username.isEmpty
                          ? entry.folder
                          : '${entry.username} • ${entry.folder}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KnText.tiny,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (widget.showChevron)
                const Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: KnColors.textMuted,
                )
              else
                KnBadge(label: entry.type.shortLabel, tone: KnTone.neutral),
            ],
          ),
        ),
      ),
    );
  }
}

class _MenuPicker extends StatelessWidget {
  const _MenuPicker({
    required this.label,
    required this.icon,
    required this.entries,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final IconData icon;
  final List<(String, String)> entries;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: label,
      position: PopupMenuPosition.under,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final entry in entries)
          PopupMenuItem<String>(
            value: entry.$1,
            height: 36,
            child: Row(
              children: [
                Icon(
                  entry.$1 == selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 15,
                  color: entry.$1 == selected
                      ? KnColors.accent
                      : KnColors.textMuted,
                ),
                const SizedBox(width: 8),
                Text(
                  entry.$2,
                  style: KnText.label.copyWith(
                    color: entry.$1 == selected
                        ? KnColors.accent
                        : KnColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: KnColors.bgSurface,
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
          border: Border.all(color: KnColors.borderSubtle),
        ),
        child: Row(
          children: [
            Icon(icon, size: 14, color: KnColors.textMuted),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KnText.tiny.copyWith(color: KnColors.textSecondary),
              ),
            ),
            const Icon(
              Icons.expand_more_rounded,
              size: 16,
              color: KnColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
