import 'package:material_ui/material_ui.dart';

import '../core/theme/kn_theme.dart';
import 'kn_widgets.dart';

/// Standard sub-page scaffold: custom top bar with back button, title and
/// optional actions, plus a scrollable constrained body.
class KnPageScaffold extends StatelessWidget {
  const KnPageScaffold({
    super.key,
    required this.title,
    required this.child,
    this.subtitle,
    this.actions = const [],
    this.maxWidth = 760,
    this.scrollable = true,
    this.bodyPadding,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget child;
  final double maxWidth;
  final bool scrollable;
  final EdgeInsetsGeometry? bodyPadding;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    final padding =
        bodyPadding ??
        EdgeInsets.fromLTRB(
          MediaQuery.sizeOf(context).width >= 900 ? 24 : 16,
          16,
          MediaQuery.sizeOf(context).width >= 900 ? 24 : 16,
          24,
        );
    final content = Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(padding: padding, child: child),
      ),
    );
    return Scaffold(
      backgroundColor: KnColors.bgPrimary,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
              decoration: const BoxDecoration(
                color: KnColors.bgPrimary,
                border: Border(
                  bottom: BorderSide(color: KnColors.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  if (canPop)
                    KnIconButton(
                      icon: Icons.arrow_back_ios_new_rounded,
                      tooltip: 'Back',
                      iconSize: 17,
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KnText.h3,
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KnText.tinyMuted,
                          ),
                      ],
                    ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(
              child: scrollable
                  ? SingleChildScrollView(child: content)
                  : content,
            ),
          ],
        ),
      ),
    );
  }
}

/// Centered narrow content column for auth-style screens.
class KnCenteredScroll extends StatelessWidget {
  const KnCenteredScroll({
    super.key,
    required this.child,
    this.maxWidth = 440,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
