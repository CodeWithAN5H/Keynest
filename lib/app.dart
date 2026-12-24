import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/theme/kn_motion.dart';
import 'core/theme/kn_theme.dart';
import 'features/auth/unlock_screen.dart';
import 'features/intro/intro_screen.dart';
import 'features/shell/app_shell.dart';
import 'state/app_controller.dart';

class KeynestApp extends StatelessWidget {
  const KeynestApp({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.select<AppController, bool>(
      (c) => c.settings.reduceMotion,
    );
    return MaterialApp(
      title: 'Keynest',
      debugShowCheckedModeBanner: false,
      theme: buildKnTheme(),
      darkTheme: buildKnTheme(),
      themeMode: ThemeMode.dark,
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            disableAnimations: media.disableAnimations || reduceMotion,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const RootGate(),
    );
  }
}

class RootGate extends StatefulWidget {
  const RootGate({super.key});

  @override
  State<RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<RootGate> {
  bool _introFinished = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    Widget child;
    if (!_introFinished || app.phase == AppPhase.booting || app.initializing) {
      child = IntroScreen(
        key: const ValueKey('intro'),
        onFinished: () {
          if (!_introFinished && mounted) {
            setState(() => _introFinished = true);
          }
        },
      );
    } else if (app.phase == AppPhase.unlocked) {
      child = const AppShell(key: ValueKey('shell'));
    } else {
      child = UnlockScreen(
        key: ValueKey('auth-${app.phase.name}'),
        startInSetup: app.phase == AppPhase.needsSetup,
      );
    }
    return AnimatedSwitcher(
      duration: KnMotion.of(context, KnMotion.slow),
      switchInCurve: KnMotion.emphasized,
      switchOutCurve: KnMotion.standard,
      child: child,
    );
  }
}
