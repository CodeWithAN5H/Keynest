import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme/kn_motion.dart';
import '../../core/theme/kn_theme.dart';
import '../../state/app_controller.dart';
import '../../widgets/kn_widgets.dart';

/// Launch experience. The logo and wordmark animate while the controller
/// initializes storage in the background. The intro finishes as soon as both
/// the short entrance animation and initialization are complete, and shows a
/// subtle loading state if initialization takes longer.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.onFinished});

  final VoidCallback onFinished;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance;
  bool _animationDone = false;
  bool _finished = false;
  bool _reducedMotionHandled = false;

  @override
  void initState() {
    super.initState();
    _entrance = AnimationController(vsync: this, duration: KnMotion.intro)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _animationDone = true;
          _maybeFinish();
        }
      })
      ..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_reducedMotionHandled &&
        KnMotion.reduced(context) &&
        _entrance.value < 1) {
      _reducedMotionHandled = true;
      _entrance.value = 1;
    }
  }

  void _maybeFinish() {
    if (_finished || !mounted) return;
    if (!_animationDone) return;
    final app = context.read<AppController>();
    if (app.initializing || app.initError != null) return;
    _finished = true;
    widget.onFinished();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Animation<double> _interval(double begin, double end) {
    return CurvedAnimation(
      parent: _entrance,
      curve: Interval(begin, end, curve: KnMotion.emphasized),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _maybeFinish();
    });
    final logoOpacity = _interval(0.0, 0.55);
    final logoScale = Tween<double>(begin: 0.88, end: 1).animate(logoOpacity);
    final nameOpacity = _interval(0.18, 0.72);
    final nameSlide = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(nameOpacity);
    final tagOpacity = _interval(0.36, 1.0);
    final waiting = app.initializing && _animationDone;
    final hasError = app.initError != null && !app.initializing;

    return Scaffold(
      backgroundColor: KnColors.bgPrimary,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FadeTransition(
                  opacity: logoOpacity,
                  child: ScaleTransition(
                    scale: logoScale,
                    child: const KnLogo(size: 72),
                  ),
                ),
                const SizedBox(height: 16),
                FadeTransition(
                  opacity: nameOpacity,
                  child: SlideTransition(
                    position: nameSlide,
                    child: const Text(
                      'Keynest',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.78,
                        color: KnColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                FadeTransition(
                  opacity: tagOpacity,
                  child: const Text(
                    'A secure home for your digital life.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 14,
                      color: KnColors.textSecondary,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  height: 72,
                  child: AnimatedSwitcher(
                    duration: KnMotion.of(context, KnMotion.normal),
                    child: waiting
                        ? Column(
                            key: const ValueKey('loading'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: KnColors.accent,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Preparing your vault…',
                                style: KnText.tinyMuted,
                              ),
                            ],
                          )
                        : hasError
                        ? Column(
                            key: const ValueKey('error'),
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 340,
                                ),
                                child: Text(
                                  app.initError!,
                                  textAlign: TextAlign.center,
                                  style: KnText.tiny.copyWith(
                                    color: KnColors.danger,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              KnButton(
                                label: 'Try again',
                                variant: KnButtonVariant.secondary,
                                compact: true,
                                icon: Icons.refresh_rounded,
                                onPressed: () {
                                  _finished = false;
                                  app.retryInitialize();
                                },
                              ),
                            ],
                          )
                        : const SizedBox.shrink(key: ValueKey('idle')),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
