import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/insights.dart';
import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../models/vault_item.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_widgets.dart';
import '../toolbox/tool_registry.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.onOpenEntry,
    required this.onNavigate,
    required this.onOpenTool,
    required this.onOpenGenerator,
  });

  final ValueChanged<String> onOpenEntry;
  final ValueChanged<int> onNavigate;
  final ValueChanged<String> onOpenTool;
  final VoidCallback onOpenGenerator;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final insights = app.insights;
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= KnDims.desktopBreakpoint;
    final wide = width >= 1020;
    final padding = desktop
        ? const EdgeInsets.fromLTRB(24, 20, 24, 24)
        : const EdgeInsets.fromLTRB(16, 16, 16, 96);

    final recent = [...app.items]
      ..sort(
        (a, b) => (b.lastAccessedAt ?? b.updatedAt).compareTo(
          a.lastAccessedAt ?? a.updatedAt,
        ),
      );
    final recentItems = recent.take(wide ? 5 : 4).toList();

    final header = _Header(insights: insights, desktop: desktop, app: app);

    final quickActions = _QuickActions(
      desktop: desktop,
      onOpenGenerator: onOpenGenerator,
      onNavigate: onNavigate,
    );

    final recentCard = _RecentCard(
      items: recentItems,
      onOpenEntry: onOpenEntry,
      onOpenVault: () => onNavigate(1),
    );

    final remindersCard = _RemindersCard(
      insights: insights,
      dataWarning: app.dataWarning,
      onNavigate: onNavigate,
    );

    final statusCard = _StatusCard(
      app: app,
      onOpenSettings: () => onNavigate(4),
    );

    final favouritesCard = _FavouritesCard(
      toolIds: app.settings.favoriteTools,
      onOpenTool: onOpenTool,
    );

    if (!wide) {
      return SingleChildScrollView(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 16),
            _SecurityOverviewCard(insights: insights),
            const SizedBox(height: 16),
            quickActions,
            const SizedBox(height: 20),
            recentCard,
            const SizedBox(height: 20),
            remindersCard,
            const SizedBox(height: 16),
            statusCard,
            if (app.settings.favoriteTools.isNotEmpty) ...[
              const SizedBox(height: 16),
              favouritesCard,
            ],
          ],
        ),
      );
    }

    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [quickActions, const SizedBox(height: 16), recentCard],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SecurityOverviewCard(insights: insights),
        const SizedBox(height: 16),
        remindersCard,
        const SizedBox(height: 16),
        statusCard,
        if (app.settings.favoriteTools.isNotEmpty) ...[
          const SizedBox(height: 16),
          favouritesCard,
        ],
      ],
    );

    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          const SizedBox(height: 20),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 13, child: left),
              const SizedBox(width: 16),
              Expanded(flex: 10, child: right),
            ],
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.insights,
    required this.desktop,
    required this.app,
  });

  final SecurityInsights insights;
  final bool desktop;
  final AppController app;

  @override
  Widget build(BuildContext context) {
    final subtitleParts = <String>[
      'Your local vault is encrypted on this device.',
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Welcome back', style: desktop ? KnText.h1 : KnText.h2),
              const SizedBox(height: 4),
              Text(subtitleParts.first, style: KnText.small),
            ],
          ),
        ),
        if (desktop) ...[
          const SizedBox(width: 16),
          KnBadge(
            label: 'Security Score: ${insights.score}%',
            tone: _healthTone(insights),
            icon: Icons.shield_outlined,
          ),
        ],
      ],
    );
  }
}

KnTone _healthTone(SecurityInsights insights) {
  if (insights.score >= 85) return KnTone.success;
  if (insights.score >= 60) return KnTone.warning;
  return KnTone.danger;
}

class _SecurityOverviewCard extends StatelessWidget {
  const _SecurityOverviewCard({required this.insights});

  final SecurityInsights insights;

  @override
  Widget build(BuildContext context) {
    final reminderCount = insights.reminders.length;
    return KnCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Security Overview', style: KnText.tiny),
                const SizedBox(height: 2),
                Text('${insights.score}% Protected', style: KnText.h2),
                const SizedBox(height: 4),
                Text(
                  'Vault encrypted • ${pluralize(reminderCount, 'reminder')}',
                  style: KnText.tiny.copyWith(color: KnColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          KnBadge(
            label: insights.healthLabel,
            tone: _healthTone(insights),
            icon: Icons.shield_outlined,
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.desktop,
    required this.onOpenGenerator,
    required this.onNavigate,
  });

  final bool desktop;
  final VoidCallback onOpenGenerator;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    if (desktop) {
      return KnCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Quick Actions', style: KnText.cardTitle),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                KnButton(
                  label: 'Generate Password',
                  icon: Icons.key_rounded,
                  onPressed: onOpenGenerator,
                ),
                KnButton(
                  label: 'Browse Vault',
                  icon: Icons.lock_rounded,
                  variant: KnButtonVariant.secondary,
                  onPressed: () => onNavigate(1),
                ),
                KnButton(
                  label: 'Open Toolbox',
                  icon: Icons.handyman_rounded,
                  variant: KnButtonVariant.secondary,
                  onPressed: () => onNavigate(3),
                ),
              ],
            ),
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const KnSectionLabel('Quick Actions'),
        Row(
          children: [
            Expanded(
              child: _QuickButton(
                icon: Icons.key_rounded,
                label: 'Generator',
                onTap: onOpenGenerator,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickButton(
                icon: Icons.lock_rounded,
                label: 'Open Vault',
                onTap: () => onNavigate(1),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _QuickButton(
                icon: Icons.handyman_rounded,
                label: 'Toolbox',
                onTap: () => onNavigate(3),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickButton extends StatefulWidget {
  const _QuickButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_QuickButton> createState() => _QuickButtonState();
}

class _QuickButtonState extends State<_QuickButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: BoxDecoration(
            color: _hover ? KnColors.bgSurfaceElevated : KnColors.bgSurface,
            borderRadius: BorderRadius.circular(KnDims.radiusLg),
            border: Border.all(color: KnColors.borderSubtle),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(widget.icon, size: 18, color: KnColors.accent),
              const SizedBox(height: 6),
              Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: KnColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  const _RecentCard({
    required this.items,
    required this.onOpenEntry,
    required this.onOpenVault,
  });

  final List<VaultItem> items;
  final ValueChanged<String> onOpenEntry;
  final VoidCallback onOpenVault;

  @override
  Widget build(BuildContext context) {
    return KnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recently Accessed Entries',
                  style: KnText.cardTitle,
                ),
              ),
              KnButton(
                label: 'View all',
                variant: KnButtonVariant.ghost,
                compact: true,
                onPressed: onOpenVault,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'No vault entries yet. Add your first password, secure note or recovery code.',
                    style: KnText.small,
                  ),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: KnButton(
                      label: 'Open Vault',
                      icon: Icons.add_rounded,
                      variant: KnButtonVariant.secondary,
                      compact: true,
                      onPressed: onOpenVault,
                    ),
                  ),
                ],
              ),
            )
          else
            Column(
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 8),
                  KnCard(
                    onTap: () => onOpenEntry(items[i].id),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    radius: KnDims.radiusMd,
                    color: KnColors.bgSurface,
                    child: Row(
                      children: [
                        KnAvatar(initials: items[i].initials, size: 36),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                items[i].title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KnText.label.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                items[i].username.isEmpty
                                    ? items[i].folder
                                    : items[i].username,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KnText.tiny,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        KnBadge(
                          label: items[i].type.shortLabel,
                          tone: KnTone.ice,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _RemindersCard extends StatelessWidget {
  const _RemindersCard({
    required this.insights,
    required this.onNavigate,
    this.dataWarning,
  });

  final SecurityInsights insights;
  final String? dataWarning;
  final ValueChanged<int> onNavigate;

  @override
  Widget build(BuildContext context) {
    final reminders = insights.reminders;
    return KnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Security Reminders', style: KnText.cardTitle),
              ),
              if (reminders.isEmpty)
                const KnBadge(
                  label: 'All clear',
                  tone: KnTone.success,
                  icon: Icons.check_rounded,
                )
              else
                KnBadge(
                  label: pluralize(reminders.length, 'attention', 'attention'),
                  tone: KnTone.warning,
                ),
            ],
          ),
          const SizedBox(height: 10),
          if (dataWarning != null) ...[
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: KnColors.warningBg,
                borderRadius: BorderRadius.circular(KnDims.radiusMd),
                border: Border.all(color: KnColors.warningBorder),
              ),
              child: Text(
                dataWarning!,
                style: KnText.tiny.copyWith(color: KnColors.warning),
              ),
            ),
            const SizedBox(height: 10),
          ],
          if (reminders.isEmpty)
            const Row(
              children: [
                Icon(
                  Icons.verified_outlined,
                  size: 16,
                  color: KnColors.success,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Nothing needs attention right now. Your vault is encrypted and up to date.',
                    style: KnText.small,
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final reminder in reminders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 6),
                          child: SizedBox(
                            width: 5,
                            height: 5,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: KnColors.warning,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(reminder, style: KnText.small)),
                      ],
                    ),
                  ),
              ],
            ),
          if (insights.hasIdentityIssues || insights.hasVaultIssues) ...[
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (insights.hasIdentityIssues)
                  KnButton(
                    label: 'Review in Identity Center',
                    variant: KnButtonVariant.secondary,
                    compact: true,
                    icon: Icons.person_rounded,
                    onPressed: () => onNavigate(2),
                  ),
                if (insights.hasVaultIssues)
                  KnButton(
                    label: 'Open Vault',
                    variant: KnButtonVariant.secondary,
                    compact: true,
                    icon: Icons.lock_rounded,
                    onPressed: () => onNavigate(1),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.app, required this.onOpenSettings});

  final AppController app;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final lastBackup = app.settings.lastBackupAt;
    return KnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Backup & Device Status', style: KnText.cardTitle),
          const SizedBox(height: 10),
          _StatusRow(
            label: 'Last encrypted backup',
            value: lastBackup == null
                ? 'No backup yet'
                : formatRelativeTime(lastBackup),
            valueColor: lastBackup == null
                ? KnColors.warning
                : KnColors.textPrimary,
          ),
          const SizedBox(height: 6),
          _StatusRow(
            label: 'Device',
            value: '${friendlyPlatform()} • Keynest 1.0.0',
          ),
          const SizedBox(height: 6),
          const _StatusRow(label: 'Storage', value: 'Encrypted local database'),
          if (lastBackup == null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: KnButton(
                label: 'Backup settings',
                variant: KnButtonVariant.secondary,
                compact: true,
                icon: Icons.backup_outlined,
                onPressed: onOpenSettings,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({
    required this.label,
    required this.value,
    this.valueColor = KnColors.textPrimary,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 5, child: Text(label, style: KnText.tiny)),
        const SizedBox(width: 12),
        Expanded(
          flex: 6,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: KnText.tiny.copyWith(
              color: valueColor,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}

class _FavouritesCard extends StatelessWidget {
  const _FavouritesCard({required this.toolIds, required this.onOpenTool});

  final List<String> toolIds;
  final ValueChanged<String> onOpenTool;

  @override
  Widget build(BuildContext context) {
    final tools = toolIds.map(findTool).whereType<KnTool>().toList();
    if (tools.isEmpty) return const SizedBox.shrink();
    return KnCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Favourite Tools', style: KnText.cardTitle),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final tool in tools)
                KnCard(
                  onTap: () => onOpenTool(tool.id),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  radius: 99,
                  color: KnColors.bgSurfaceElevated,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(tool.icon, size: 14, color: KnColors.accent),
                      const SizedBox(width: 6),
                      Text(
                        tool.name,
                        style: KnText.tiny.copyWith(
                          color: KnColors.textPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
