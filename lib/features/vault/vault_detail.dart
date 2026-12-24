import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../core/utils/ui_actions.dart';
import '../../models/vault_item.dart';
import '../../security/key_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_page.dart';
import '../../widgets/kn_widgets.dart';
import 'vault_editor_screen.dart';

/// Full detail view for one vault entry, shared by the desktop detail pane
/// and the mobile detail page.
class VaultDetailView extends StatefulWidget {
  const VaultDetailView({
    super.key,
    required this.item,
    required this.onEdit,
    required this.onDelete,
    required this.onToggleFavorite,
    this.padding = EdgeInsets.zero,
  });

  final VaultItem item;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onToggleFavorite;
  final EdgeInsetsGeometry padding;

  @override
  State<VaultDetailView> createState() => _VaultDetailViewState();
}

class _VaultDetailViewState extends State<VaultDetailView> {
  bool _revealed = false;

  @override
  void didUpdateWidget(covariant VaultDetailView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.id != widget.item.id) {
      _revealed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final app = context.watch<AppController>();
    final strength = PasswordStrength.estimate(item.secret);
    final reuseCount =
        item.type == VaultItemType.password && item.secret.isNotEmpty
        ? app.items
              .where(
                (e) =>
                    e.id != item.id &&
                    e.type == VaultItemType.password &&
                    e.secret == item.secret,
              )
              .length
        : 0;

    return SingleChildScrollView(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KnAvatar(initials: item.initials, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            item.title,
                            style: KnText.h2,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (item.favorite) ...[
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.star_rounded,
                            size: 16,
                            color: KnColors.accent,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Folder: ${item.folder} • Updated ${formatRelativeTime(item.updatedAt)}',
                      style: KnText.tiny,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              KnBadge(label: item.type.shortLabel, tone: KnTone.ice),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              KnButton(
                label: 'Edit',
                icon: Icons.edit_outlined,
                variant: KnButtonVariant.secondary,
                compact: true,
                onPressed: widget.onEdit,
              ),
              KnButton(
                label: item.favorite ? 'Unfavourite' : 'Favourite',
                icon: item.favorite
                    ? Icons.star_rounded
                    : Icons.star_outline_rounded,
                variant: KnButtonVariant.ghost,
                compact: true,
                onPressed: widget.onToggleFavorite,
              ),
              KnButton(
                label: 'Delete',
                icon: Icons.delete_outline_rounded,
                variant: KnButtonVariant.danger,
                compact: true,
                onPressed: widget.onDelete,
              ),
            ],
          ),
          const KnDivider(height: 24),
          Text(item.type.usernameLabel, style: KnText.tinyMuted),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: SelectableText(
                  item.username.isEmpty ? '—' : item.username,
                  style: KnText.body,
                ),
              ),
              if (item.username.isNotEmpty)
                KnIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy',
                  compact: true,
                  onPressed: () => knCopy(
                    context,
                    item.username,
                    message: 'Identifier copied',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            item.type == VaultItemType.password
                ? '${item.type.secretLabel} (hidden by default)'
                : item.type.secretLabel,
            style: KnText.tinyMuted,
          ),
          const SizedBox(height: 6),
          KnSecretBox(
            displayText: item.secret.isEmpty ? '—' : item.secret,
            revealed: _revealed && item.secret.isNotEmpty,
            valueStyle:
                item.type == VaultItemType.password ||
                    item.type == VaultItemType.recovery
                ? KnText.mono
                : KnText.small.copyWith(color: KnColors.textPrimary),
            wrapText: item.type != VaultItemType.password,
            onToggleReveal: item.secret.isEmpty
                ? null
                : () => setState(() => _revealed = !_revealed),
            onCopy: item.secret.isEmpty
                ? null
                : () => knCopy(
                    context,
                    item.secret,
                    message: item.type == VaultItemType.password
                        ? 'Password copied'
                        : 'Copied to clipboard',
                  ),
          ),
          if (item.type == VaultItemType.password &&
              item.secret.isNotEmpty) ...[
            const SizedBox(height: 8),
            KnStrengthMeter(strength: strength),
            if (reuseCount > 0) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 14,
                    color: KnColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'This password is also used by ${pluralize(reuseCount, 'other entry', 'other entries')}. Use a unique password for each account.',
                      style: KnText.tiny.copyWith(color: KnColors.warning),
                    ),
                  ),
                ],
              ),
            ],
          ],
          if (item.totpSecret.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Two-Factor Code (TOTP)', style: KnText.tinyMuted),
            const SizedBox(height: 6),
            _TotpBox(secret: item.totpSecret),
          ],
          if (item.url.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text('Link / URL', style: KnText.tinyMuted),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: SelectableText(
                    item.url,
                    style: KnText.small.copyWith(color: KnColors.textPrimary),
                  ),
                ),
                KnIconButton(
                  icon: Icons.copy_rounded,
                  tooltip: 'Copy link',
                  compact: true,
                  onPressed: () =>
                      knCopy(context, item.url, message: 'Link copied'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          const Text('Notes', style: KnText.tinyMuted),
          const SizedBox(height: 6),
          Text(
            item.notes.isEmpty ? 'No notes added.' : item.notes,
            style: item.notes.isEmpty
                ? KnText.small.copyWith(fontStyle: FontStyle.italic)
                : KnText.small.copyWith(
                    color: KnColors.textSecondary,
                    height: 1.55,
                  ),
          ),
          if (item.tags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in item.tags)
                  KnBadge(label: tag, tone: KnTone.ice),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Text(
            'Created ${formatDateTime(item.createdAt)}'
            '${item.lastAccessedAt != null ? ' • Last opened ${formatRelativeTime(item.lastAccessedAt)}' : ''}',
            style: KnText.tinyMuted,
          ),
        ],
      ),
    );
  }
}

class _TotpBox extends StatefulWidget {
  const _TotpBox({required this.secret});

  final String secret;

  @override
  State<_TotpBox> createState() => _TotpBoxState();
}

class _TotpBoxState extends State<_TotpBox> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String? code;
    try {
      code = generateTotp(widget.secret);
    } catch (_) {
      return Text(
        'TOTP secret is not valid Base32.',
        style: KnText.tiny.copyWith(color: KnColors.danger),
      );
    }
    final remaining = totpRemainingSeconds();
    final formatted = '${code.substring(0, 3)} ${code.substring(3)}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: KnColors.bgInput,
        borderRadius: BorderRadius.circular(KnDims.radiusMd),
        border: Border.all(color: KnColors.borderSubtle),
      ),
      child: Row(
        children: [
          Text(
            formatted,
            style: KnText.mono.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: KnColors.accent,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(width: 10),
          Text('${remaining}s', style: KnText.tinyMuted),
          const Spacer(),
          KnIconButton(
            icon: Icons.copy_rounded,
            tooltip: 'Copy code',
            compact: true,
            onPressed: () =>
                knCopy(context, code!, message: 'Code copied to clipboard'),
          ),
        ],
      ),
    );
  }
}

/// Mobile detail page wrapper.
class VaultDetailPage extends StatelessWidget {
  const VaultDetailPage({super.key, required this.itemId});

  final String itemId;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    VaultItem? item;
    for (final entry in app.items) {
      if (entry.id == itemId) {
        item = entry;
        break;
      }
    }
    final current = item;
    if (current == null) {
      return const KnPageScaffold(
        title: 'Entry',
        child: KnEmptyState(
          icon: Icons.search_off_rounded,
          title: 'Entry not found',
          message: 'This entry was deleted or is no longer in the vault.',
        ),
      );
    }
    return KnPageScaffold(
      title: current.title,
      maxWidth: 720,
      child: VaultDetailView(
        item: current,
        onEdit: () => openVaultEditor(context, item: current),
        onDelete: () async {
          final ok = await showKnConfirm(
            context,
            title: 'Delete this entry?',
            message:
                '"${current.title}" will be permanently removed from your vault. This cannot be undone.',
            confirmLabel: 'Delete entry',
            destructive: true,
            icon: Icons.delete_outline_rounded,
          );
          if (!ok || !context.mounted) return;
          await app.deleteItem(current.id);
          if (context.mounted) {
            showKnToast(context, 'Entry deleted');
            Navigator.of(context).pop();
          }
        },
        onToggleFavorite: () => app.toggleFavorite(current.id),
      ),
    );
  }
}

/// Opens the editor page and returns the saved entry (or null).
Future<VaultItem?> openVaultEditor(
  BuildContext context, {
  VaultItem? item,
  VaultItemType initialType = VaultItemType.password,
}) {
  return Navigator.of(context).push<VaultItem>(
    MaterialPageRoute(
      builder: (_) => VaultEditorScreen(item: item, initialType: initialType),
    ),
  );
}
