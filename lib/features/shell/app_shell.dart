import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_motion.dart';
import '../../core/theme/kn_theme.dart';
import '../../core/utils/format_utils.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_dialogs.dart';
import '../../widgets/kn_widgets.dart';
import '../home/home_screen.dart';
import '../identity/identity_screen.dart';
import '../settings/settings_screen.dart';
import '../toolbox/toolbox_screen.dart';
import '../vault/password_generator.dart';
import '../vault/vault_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _section = 0;
  String _vaultSearch = '';
  final _globalSearchController = TextEditingController();
  final _globalSearchFocus = FocusNode();
  final _vaultTarget = ValueNotifier<String?>(null);
  final _toolboxTarget = ValueNotifier<String?>(null);

  static const _titles = [
    'Keynest',
    'Vault',
    'Identity Center',
    'Toolbox',
    'Settings & Security',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _globalSearchController.dispose();
    _globalSearchFocus.dispose();
    _vaultTarget.dispose();
    _toolboxTarget.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    context.read<AppController>().onLifecycle(state);
  }

  void _selectSection(int index) {
    if (_section == index) return;
    setState(() => _section = index);
  }

  void _updateVaultSearch(String value, {bool fromGlobal = false}) {
    setState(() {
      _vaultSearch = value;
      if (value.isNotEmpty && _section != 1) _section = 1;
    });
    if (!fromGlobal && _globalSearchController.text != value) {
      _globalSearchController.text = value;
    }
    if (fromGlobal) _globalSearchFocus.requestFocus();
  }

  void _openEntry(String id) {
    _vaultTarget.value = id;
    setState(() => _section = 1);
  }

  void _openTool(String id) {
    _toolboxTarget.value = id;
    setState(() => _section = 3);
  }

  Future<void> _openGenerator() => showPasswordGenerator(context);

  Future<void> _confirmLock() async {
    final app = context.read<AppController>();
    final ok = await showKnConfirm(
      context,
      title: 'Lock Keynest now?',
      message: 'All revealed secrets will be cleared from memory. You will need your master password or biometrics to unlock again.',
      confirmLabel: 'Lock vault',
      destructive: true,
      icon: Icons.lock_outline_rounded,
    );
    if (ok) {
      await app.lock();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    final width = MediaQuery.sizeOf(context).width;
    final desktop = width >= KnDims.desktopBreakpoint;

    final section = _buildSection(app, desktop);

    final Widget layout = desktop
        ? _buildDesktop(app, section)
        : _buildMobile(app, section);

    return Scaffold(
      backgroundColor: KnColors.bgPrimary,
      body: Stack(
        children: [
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: (_) => app.touch(),
              onPointerSignal: (_) => app.touch(),
              child: Focus(
                autofocus: true,
                child: CallbackShortcuts(
                  bindings: {
                    const SingleActivator(
                      LogicalKeyboardKey.keyK,
                      control: true,
                    ): () {
                      _selectSection(1);
                      _globalSearchFocus.requestFocus();
                    },
                    const SingleActivator(
                      LogicalKeyboardKey.keyL,
                      control: true,
                    ): _confirmLock,
                    const SingleActivator(LogicalKeyboardKey.escape): () {
                      if (app.privacyShield) app.dismissPrivacyShield();
                    },
                  },
                  child: layout,
                ),
              ),
            ),
          ),
          if (app.isUnlocked && app.privacyShield)
            Positioned.fill(
              child: _PrivacyShield(onDismiss: app.dismissPrivacyShield),
            ),
        ],
      ),
    );
  }

  Widget _buildSection(AppController app, bool desktop) {
    final Widget child;
    switch (_section) {
      case 0:
        child = HomeScreen(
          key: const ValueKey('home'),
          onOpenEntry: _openEntry,
          onNavigate: _selectSection,
          onOpenTool: _openTool,
          onOpenGenerator: _openGenerator,
        );
      case 1:
        child = VaultScreen(
          key: const ValueKey('vault'),
          desktop: desktop,
          targetEntry: _vaultTarget,
          searchQuery: _vaultSearch,
          onSearchChanged: (value) => _updateVaultSearch(value),
        );
      case 2:
        child = const IdentityScreen(key: ValueKey('identity'));
      case 3:
        child = ToolboxScreen(
          key: const ValueKey('toolbox'),
          desktop: desktop,
          targetTool: _toolboxTarget,
        );
      default:
        child = const SettingsScreen(key: ValueKey('settings'));
    }
    return KnViewSwitcher(child: child);
  }

  Widget _buildDesktop(AppController app, Widget section) {
    return Row(
      children: [
        _Sidebar(
          section: _section,
          onSelect: _selectSection,
          onLock: _confirmLock,
        ),
        Expanded(
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
                decoration: const BoxDecoration(
                  color: KnColors.bgPrimary,
                  border: Border(
                    bottom: BorderSide(color: KnColors.borderSubtle),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 420),
                        child: KnSearchField(
                          controller: _globalSearchController,
                          focusNode: _globalSearchFocus,
                          hint: 'Quick search vault (Ctrl+K)…',
                          onChanged: (value) =>
                              _updateVaultSearch(value, fromGlobal: true),
                        ),
                      ),
                    ),
                    const Spacer(),
                    KnButton(
                      label: 'Password Generator',
                      icon: Icons.key_rounded,
                      onPressed: _openGenerator,
                    ),
                  ],
                ),
              ),
              Expanded(child: section),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(AppController app, Widget section) {
    final showFab = _section == 0 || _section == 1;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          decoration: const BoxDecoration(
            color: KnColors.bgPrimary,
            border: Border(bottom: BorderSide(color: KnColors.borderSubtle)),
          ),
          child: SafeArea(
            bottom: false,
            child: Row(
              children: [
                if (_section == 0) ...[
                  const KnLogo(size: 24),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    _titles[_section],
                    style: KnText.h3,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                KnIconButton(
                  icon: Icons.lock_outline_rounded,
                  tooltip: 'Lock vault',
                  onPressed: _confirmLock,
                ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(child: section),
              if (showFab)
                Positioned(
                  right: 16,
                  bottom: 16,
                  child: _GeneratorFab(onTap: _openGenerator),
                ),
            ],
          ),
        ),
        _BottomNav(section: _section, onSelect: _selectSection),
      ],
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.section,
    required this.onSelect,
    required this.onLock,
  });

  final int section;
  final ValueChanged<int> onSelect;
  final VoidCallback onLock;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.lock_rounded, 'Vault'),
    (Icons.person_rounded, 'Identity Center'),
    (Icons.handyman_rounded, 'Toolbox'),
    (Icons.settings_rounded, 'Settings & Security'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: KnDims.sidebarWidth,
      decoration: const BoxDecoration(
        color: KnColors.bgSecondary,
        border: Border(right: BorderSide(color: KnColors.borderSubtle)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                const KnLogo(size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Keynest',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.1,
                          color: KnColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${friendlyPlatform()} Desktop',
                        style: const TextStyle(
                          fontSize: 11,
                          color: KnColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < _items.length; i++) ...[
            _SidebarItem(
              icon: _items[i].$1,
              label: _items[i].$2,
              active: section == i,
              onTap: () => onSelect(i),
            ),
            const SizedBox(height: 4),
          ],
          const Spacer(),
          KnCard(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Vault Status',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: KnColors.textPrimary,
                        ),
                      ),
                    ),
                    KnBadge(label: 'Unlocked', tone: KnTone.success),
                  ],
                ),
                const SizedBox(height: 10),
                KnButton(
                  label: 'Lock vault',
                  icon: Icons.lock_outline_rounded,
                  variant: KnButtonVariant.secondary,
                  compact: true,
                  expand: true,
                  onPressed: onLock,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarItem extends StatefulWidget {
  const _SidebarItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_SidebarItem> createState() => _SidebarItemState();
}

class _SidebarItemState extends State<_SidebarItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    final color = active
        ? KnColors.accent
        : (_hover ? KnColors.textPrimary : KnColors.textSecondary);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: KnMotion.of(context, KnMotion.fast),
          curve: KnMotion.standard,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? KnColors.accentSubtle
                : (_hover ? KnColors.hoverTint : Colors.transparent),
            borderRadius: BorderRadius.circular(KnDims.radiusMd),
            border: Border.all(
              color: active ? KnColors.accentBorder : Colors.transparent,
            ),
          ),
          child: Row(
            children: [
              Icon(widget.icon, size: 18, color: color),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.section, required this.onSelect});

  final int section;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_rounded, 'Home'),
    (Icons.lock_rounded, 'Vault'),
    (Icons.person_rounded, 'Identity'),
    (Icons.handyman_rounded, 'Toolbox'),
    (Icons.settings_rounded, 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: KnColors.bgSecondary,
        border: Border(top: BorderSide(color: KnColors.borderSubtle)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
          child: Row(
            children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: _BottomNavItem(
                    icon: _items[i].$1,
                    label: _items[i].$2,
                    active: section == i,
                    onTap: () => onSelect(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatefulWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  State<_BottomNavItem> createState() => _BottomNavItemState();
}

class _BottomNavItemState extends State<_BottomNavItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final active = widget.active;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedScale(
            scale: _pressed ? 0.92 : 1,
            duration: KnMotion.of(context, KnMotion.fast),
            child: AnimatedContainer(
              duration: KnMotion.of(context, KnMotion.normal),
              curve: KnMotion.emphasized,
              width: 48,
              height: 28,
              decoration: BoxDecoration(
                color: active ? KnColors.accentSubtle : Colors.transparent,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Icon(
                widget.icon,
                size: 20,
                color: active ? KnColors.accent : KnColors.textMuted,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            widget.label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: active ? KnColors.accent : KnColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _GeneratorFab extends StatefulWidget {
  const _GeneratorFab({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_GeneratorFab> createState() => _GeneratorFabState();
}

class _GeneratorFabState extends State<_GeneratorFab> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.93 : 1,
        duration: KnMotion.of(context, KnMotion.fast),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: KnColors.accent,
            borderRadius: BorderRadius.circular(16),
            boxShadow: const [
              BoxShadow(
                color: Color(0x73000000),
                blurRadius: 20,
                offset: Offset(0, 6),
              ),
            ],
          ),
          child: const Icon(
            Icons.key_rounded,
            color: KnColors.textOnAccent,
            size: 22,
          ),
        ),
      ),
    );
  }
}

class _PrivacyShield extends StatelessWidget {
  const _PrivacyShield({required this.onDismiss});

  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: KnColors.bgPrimary,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const KnLogo(size: 56),
              const SizedBox(height: 14),
              const Text('Vault Protected', style: KnText.h3),
              const SizedBox(height: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 300),
                child: const Text(
                  'Sensitive information is hidden while Keynest is not in the foreground.',
                  textAlign: TextAlign.center,
                  style: KnText.small,
                ),
              ),
              const SizedBox(height: 18),
              KnButton(label: 'Return to Keynest', onPressed: onDismiss),
            ],
          ),
        ),
      ),
    );
  }
}
