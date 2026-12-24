import 'package:material_ui/material_ui.dart';

/// Shared motion system: durations, curves and helpers that respect the
/// reduced-motion preference (system-wide or in-app).
class KnMotion {
  KnMotion._();

  static const Duration fast = Duration(milliseconds: 140);
  static const Duration normal = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 360);
  static const Duration intro = Duration(milliseconds: 650);

  static const Curve emphasized = Cubic(0.16, 1, 0.3, 1);
  static const Curve standard = Cubic(0.2, 0, 0, 1);

  static bool reduced(BuildContext context) {
    try {
      return MediaQuery.disableAnimationsOf(context);
    } catch (_) {
      return false;
    }
  }

  static Duration of(BuildContext context, Duration base) =>
      reduced(context) ? Duration.zero : base;
}

/// Fade + subtle vertical slide page transition.
class KnPageTransitionsBuilder extends PageTransitionsBuilder {
  const KnPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curved = CurvedAnimation(
      parent: animation,
      curve: KnMotion.emphasized,
      reverseCurve: Curves.easeInCubic,
    );
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.015),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Animated view swap with fade and a tiny rise. Give the child a key that
/// changes when the view changes.
class KnViewSwitcher extends StatelessWidget {
  const KnViewSwitcher({
    super.key,
    required this.child,
    this.duration = KnMotion.normal,
  });

  final Widget child;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: KnMotion.of(context, duration),
      switchInCurve: KnMotion.emphasized,
      switchOutCurve: KnMotion.standard,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.012),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topLeft,
        fit: StackFit.expand,
        children: [...previousChildren, ?currentChild],
      ),
      child: child,
    );
  }
}
