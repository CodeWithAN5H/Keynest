import 'package:material_ui/material_ui.dart';

import '../core/theme/kn_motion.dart';
import '../core/theme/kn_theme.dart';
import 'kn_widgets.dart';

/// Consistent dialog container with dark scrim, fade/scale entrance and
/// keyboard-aware padding.
Future<T?> showKnDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierColor: KnColors.scrim,
    builder: (ctx) {
      return AnimatedPadding(
        duration: KnMotion.of(ctx, KnMotion.fast),
        curve: KnMotion.standard,
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Dialog(
          backgroundColor: KnColors.bgSurface,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KnDims.radiusXl),
            side: const BorderSide(color: KnColors.borderDefault),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 460,
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.86,
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: builder(ctx),
            ),
          ),
        ),
      );
    },
  );
}

class KnDialogFrame extends StatelessWidget {
  const KnDialogFrame({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.child,
    this.actions = const [],
  });

  final String title;
  final String? description;
  final IconData? icon;
  final Widget? child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (icon != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: KnColors.accentSubtle,
                  borderRadius: BorderRadius.circular(KnDims.radiusMd),
                  border: Border.all(color: KnColors.accentBorder),
                ),
                child: Icon(icon, color: KnColors.accent, size: 20),
              ),
            ),
          ),
        Text(title, style: KnText.h3),
        if (description != null) ...[
          const SizedBox(height: 8),
          Text(description!, style: KnText.small),
        ],
        if (child != null) ...[const SizedBox(height: 16), child!],
        if (actions.isNotEmpty) ...[
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: actions,
          ),
        ],
      ],
    );
  }
}

Future<bool> showKnConfirm(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showKnDialog<bool>(
    context,
    builder: (ctx) => KnDialogFrame(
      title: title,
      description: message,
      icon: icon,
      actions: [
        KnButton(
          label: cancelLabel,
          variant: KnButtonVariant.secondary,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        KnButton(
          label: confirmLabel,
          variant: destructive
              ? KnButtonVariant.danger
              : KnButtonVariant.primary,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return result ?? false;
}

Future<void> showKnMessage(
  BuildContext context, {
  required String title,
  required String message,
  String actionLabel = 'Close',
  IconData? icon,
}) {
  return showKnDialog<void>(
    context,
    builder: (ctx) => KnDialogFrame(
      title: title,
      description: message,
      icon: icon,
      actions: [
        KnButton(label: actionLabel, onPressed: () => Navigator.of(ctx).pop()),
      ],
    ),
  );
}
