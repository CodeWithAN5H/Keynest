import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../core/theme/kn_motion.dart';
import '../core/theme/kn_theme.dart';
import '../security/key_utils.dart';

/// Keynest logo from the supplied branding assets.
class KnLogo extends StatelessWidget {
  const KnLogo({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/branding/keynest-logo.svg',
      width: size,
      height: size,
      semanticsLabel: 'Keynest',
    );
  }
}

class KnCard extends StatefulWidget {
  const KnCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.selected = false,
    this.margin,
    this.color,
    this.borderColor,
    this.radius = KnDims.radiusLg,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Color? borderColor;
  final double radius;

  @override
  State<KnCard> createState() => _KnCardState();
}

class _KnCardState extends State<KnCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final interactive = widget.onTap != null;
    final background = widget.selected
        ? KnColors.accentSubtle
        : (_hover && interactive
              ? (widget.color ?? KnColors.bgSurfaceElevated)
              : (widget.color ?? KnColors.bgSurface));
    final border = widget.selected
        ? KnColors.accentBorder
        : (_hover && interactive
              ? (widget.borderColor ?? KnColors.borderDefault)
              : (widget.borderColor ?? KnColors.borderSubtle));
    return MouseRegion(
      cursor: interactive ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: KnMotion.of(context, KnMotion.fast),
          curve: KnMotion.standard,
          margin: widget.margin,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: border),
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

enum KnButtonVariant { primary, secondary, ghost, danger }

class KnButton extends StatefulWidget {
  const KnButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = KnButtonVariant.primary,
    this.icon,
    this.busy = false,
    this.expand = false,
    this.compact = false,
    this.tooltip,
  });

  final String label;
  final VoidCallback? onPressed;
  final KnButtonVariant variant;
  final IconData? icon;
  final bool busy;
  final bool expand;
  final bool compact;
  final String? tooltip;

  @override
  State<KnButton> createState() => _KnButtonState();
}

class _KnButtonState extends State<KnButton> {
  bool _hover = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.busy;
    late Color background;
    late Color foreground;
    late Color border;
    switch (widget.variant) {
      case KnButtonVariant.primary:
        background = _pressed
            ? KnColors.accentActive
            : (_hover && enabled ? KnColors.accentHover : KnColors.accent);
        foreground = KnColors.textOnAccent;
        border = Colors.transparent;
      case KnButtonVariant.secondary:
        background = _hover && enabled
            ? KnColors.bgSurfaceHover
            : KnColors.bgSurfaceElevated;
        foreground = KnColors.textPrimary;
        border = _hover && enabled
            ? KnColors.borderStrong
            : KnColors.borderDefault;
      case KnButtonVariant.ghost:
        background = _hover && enabled
            ? KnColors.hoverTint
            : Colors.transparent;
        foreground = _hover && enabled
            ? KnColors.textPrimary
            : KnColors.textSecondary;
        border = Colors.transparent;
      case KnButtonVariant.danger:
        background = _hover && enabled
            ? const Color(0x33F87171)
            : KnColors.dangerBg;
        foreground = KnColors.danger;
        border = KnColors.dangerBorder;
    }
    final fontWeight = widget.variant == KnButtonVariant.primary
        ? FontWeight.w600
        : FontWeight.w500;
    final content = Row(
      mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.busy)
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(foreground),
            ),
          )
        else if (widget.icon != null)
          Icon(widget.icon, size: 16, color: foreground),
        if (widget.busy || widget.icon != null) const SizedBox(width: 8),
        Flexible(
          child: Text(
            widget.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              fontWeight: fontWeight,
              color: foreground,
              height: 1.1,
            ),
          ),
        ),
      ],
    );
    final padding = widget.compact
        ? const EdgeInsets.symmetric(horizontal: 10, vertical: 6)
        : const EdgeInsets.symmetric(horizontal: 16, vertical: 10);
    final button = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() {
        _hover = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: KnMotion.of(context, KnMotion.fast),
          child: AnimatedContainer(
            duration: KnMotion.of(context, KnMotion.fast),
            curve: KnMotion.standard,
            constraints: BoxConstraints(minHeight: widget.compact ? 30 : 38),
            padding: padding,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(KnDims.radiusMd),
              border: Border.all(color: border),
            ),
            child: content,
          ),
        ),
      ),
    );
    final withOpacity = Opacity(opacity: enabled ? 1 : 0.55, child: button);
    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: withOpacity);
    }
    return withOpacity;
  }
}

class KnIconButton extends StatefulWidget {
  const KnIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.color,
    this.iconSize = 18,
    this.compact = false,
    this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final Color? color;
  final double iconSize;
  final bool compact;
  final String? semanticLabel;

  @override
  State<KnIconButton> createState() => _KnIconButtonState();
}

class _KnIconButtonState extends State<KnIconButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final baseColor = widget.color ?? KnColors.textSecondary;
    final dimension = widget.compact ? 32.0 : 36.0;
    final button = MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Semantics(
        button: true,
        label: widget.semanticLabel ?? widget.tooltip,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: KnMotion.of(context, KnMotion.fast),
            width: dimension,
            height: dimension,
            decoration: BoxDecoration(
              color: _hover && enabled
                  ? KnColors.hoverTint
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(KnDims.radiusMd),
            ),
            child: Icon(
              widget.icon,
              size: widget.iconSize,
              color: _hover && enabled ? KnColors.textPrimary : baseColor,
            ),
          ),
        ),
      ),
    );
    final faded = Opacity(opacity: enabled ? 1 : 0.4, child: button);
    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: faded);
    }
    return faded;
  }
}

enum KnTone { neutral, ice, success, warning, danger }

class KnBadge extends StatelessWidget {
  const KnBadge({
    super.key,
    required this.label,
    this.tone = KnTone.neutral,
    this.icon,
  });

  final String label;
  final KnTone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    late Color background;
    late Color foreground;
    late Color border;
    switch (tone) {
      case KnTone.ice:
        background = KnColors.accentSubtle;
        foreground = KnColors.accent;
        border = KnColors.accentBorder;
      case KnTone.success:
        background = KnColors.successBg;
        foreground = KnColors.success;
        border = KnColors.successBorder;
      case KnTone.warning:
        background = KnColors.warningBg;
        foreground = KnColors.warning;
        border = KnColors.warningBorder;
      case KnTone.danger:
        background = KnColors.dangerBg;
        foreground = KnColors.danger;
        border = KnColors.dangerBorder;
      case KnTone.neutral:
        background = KnColors.bgSurfaceElevated;
        foreground = KnColors.textSecondary;
        border = KnColors.borderSubtle;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: foreground),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: foreground,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class KnChipButton extends StatelessWidget {
  const KnChipButton({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: KnMotion.of(context, KnMotion.fast),
        curve: KnMotion.standard,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? KnColors.accentSubtle : KnColors.bgSurface,
          borderRadius: BorderRadius.circular(99),
          border: Border.all(
            color: selected ? KnColors.accentBorder : KnColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: selected ? KnColors.accent : KnColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class KnSwitch extends StatelessWidget {
  const KnSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.semanticLabel,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel,
      toggled: value,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onChanged(!value),
          child: AnimatedContainer(
            duration: KnMotion.of(context, KnMotion.fast),
            curve: KnMotion.standard,
            width: 42,
            height: 24,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: value ? KnColors.accent : KnColors.bgInput,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(
                color: value ? KnColors.accent : KnColors.borderDefault,
              ),
            ),
            child: AnimatedAlign(
              duration: KnMotion.of(context, KnMotion.fast),
              curve: KnMotion.emphasized,
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: AnimatedContainer(
                duration: KnMotion.of(context, KnMotion.fast),
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: value ? KnColors.textOnAccent : KnColors.textPrimary,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class KnTextField extends StatelessWidget {
  const KnTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.obscureText = false,
    this.maxLines = 1,
    this.minLines,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.autofocus = false,
    this.enabled = true,
    this.textInputAction,
    this.mono = false,
    this.focusNode,
    this.autocorrect = true,
    this.enableSuggestions = true,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final bool obscureText;
  final int? maxLines;
  final int? minLines;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final String? errorText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool autofocus;
  final bool enabled;
  final TextInputAction? textInputAction;
  final bool mono;
  final FocusNode? focusNode;
  final bool autocorrect;
  final bool enableSuggestions;

  @override
  Widget build(BuildContext context) {
    final multiline = !obscureText && (maxLines == null || maxLines! > 1);
    final field = TextField(
      controller: controller,
      focusNode: focusNode,
      obscureText: obscureText,
      maxLines: obscureText ? 1 : maxLines,
      minLines: obscureText ? 1 : minLines,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      autofocus: autofocus,
      enabled: enabled,
      autocorrect: autocorrect,
      enableSuggestions: enableSuggestions,
      textInputAction: textInputAction,
      cursorColor: KnColors.accent,
      style: mono
          ? KnText.mono.copyWith(
              color: enabled ? KnColors.textPrimary : KnColors.textMuted,
            )
          : TextStyle(
              fontSize: 13.5,
              color: enabled ? KnColors.textPrimary : KnColors.textMuted,
              height: 1.4,
            ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: KnText.small.copyWith(color: KnColors.textMuted),
        filled: true,
        fillColor: KnColors.bgInput,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: multiline ? 12 : 12,
        ),
        prefixIcon: prefixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(left: 12, right: 6),
                child: Icon(prefixIcon, size: 17, color: KnColors.textMuted),
              ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        suffixIcon: suffixIcon == null
            ? null
            : Padding(
                padding: const EdgeInsets.only(right: 4),
                child: suffixIcon,
              ),
        suffixIconConstraints: const BoxConstraints(minWidth: 0, minHeight: 0),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
          borderSide: BorderSide(
            color: errorText != null ? KnColors.danger : KnColors.borderDefault,
          ),
        ),
        disabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
          borderSide: const BorderSide(color: KnColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
          borderSide: BorderSide(
            color: errorText != null ? KnColors.danger : KnColors.accent,
            width: 1.2,
          ),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KnDims.radiusMd),
        ),
      ),
    );
    if (label == null && errorText == null) return field;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(label!, style: KnText.label),
          ),
        field,
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              errorText!,
              style: KnText.tiny.copyWith(color: KnColors.danger),
            ),
          ),
      ],
    );
  }
}

class KnSearchField extends StatelessWidget {
  const KnSearchField({
    super.key,
    required this.controller,
    required this.hint,
    this.onChanged,
    this.focusNode,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String>? onChanged;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    return KnTextField(
      controller: controller,
      focusNode: focusNode,
      hint: hint,
      prefixIcon: Icons.search_rounded,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
    );
  }
}

class KnSecretBox extends StatelessWidget {
  const KnSecretBox({
    super.key,
    required this.displayText,
    required this.revealed,
    this.onToggleReveal,
    this.onCopy,
    this.trailing,
    this.valueStyle,
    this.maskedText = '••••••••••••••••',
    this.wrapText = false,
  });

  final String displayText;
  final bool revealed;
  final VoidCallback? onToggleReveal;
  final VoidCallback? onCopy;
  final Widget? trailing;
  final TextStyle? valueStyle;
  final String maskedText;
  final bool wrapText;

  @override
  Widget build(BuildContext context) {
    final style = valueStyle ?? KnText.mono;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: KnColors.bgInput,
        borderRadius: BorderRadius.circular(KnDims.radiusMd),
        border: Border.all(color: KnColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: wrapText
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Text(
              revealed ? displayText : maskedText,
              maxLines: wrapText ? (revealed ? 8 : 1) : 1,
              overflow: wrapText && revealed
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              softWrap: wrapText,
              style: revealed
                  ? style
                  : style.copyWith(
                      letterSpacing: 1.8,
                      color: KnColors.textSecondary,
                    ),
            ),
          ),
          if (onToggleReveal != null)
            KnIconButton(
              icon: revealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              tooltip: revealed ? 'Hide' : 'Reveal',
              compact: true,
              onPressed: onToggleReveal,
            ),
          if (onCopy != null)
            KnIconButton(
              icon: Icons.copy_rounded,
              tooltip: 'Copy',
              compact: true,
              onPressed: onCopy,
            ),
          if (trailing != null) ...[const SizedBox(width: 4), trailing!],
        ],
      ),
    );
  }
}

class KnSectionLabel extends StatelessWidget {
  const KnSectionLabel(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 8),
      child: Row(
        children: [
          Expanded(child: Text(text.toUpperCase(), style: KnText.sectionLabel)),
          ?trailing,
        ],
      ),
    );
  }
}

class KnAvatar extends StatelessWidget {
  const KnAvatar({
    super.key,
    required this.initials,
    this.size = 40,
    this.icon,
  });

  final String initials;
  final double size;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: KnColors.bgSurfaceElevated,
        borderRadius: BorderRadius.circular(KnDims.radiusMd),
        border: Border.all(color: KnColors.borderSubtle),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, color: KnColors.accent, size: size * 0.5)
          : Text(
              initials,
              style: TextStyle(
                fontSize: size * 0.32,
                fontWeight: FontWeight.w600,
                color: KnColors.accent,
              ),
            ),
    );
  }
}

Color strengthColor(StrengthLevel level) => switch (level) {
  StrengthLevel.empty => KnColors.textMuted,
  StrengthLevel.weak => KnColors.danger,
  StrengthLevel.moderate => KnColors.warning,
  StrengthLevel.strong => KnColors.accent,
  StrengthLevel.veryStrong => KnColors.success,
};

class KnStrengthMeter extends StatelessWidget {
  const KnStrengthMeter({
    super.key,
    required this.strength,
    this.showBits = true,
  });

  final PasswordStrength strength;
  final bool showBits;

  @override
  Widget build(BuildContext context) {
    final color = strengthColor(strength.level);
    final filled = (strength.fraction * 4).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 4),
              Expanded(
                child: AnimatedContainer(
                  duration: KnMotion.of(context, KnMotion.normal),
                  height: 5,
                  decoration: BoxDecoration(
                    color: i < filled ? color : KnColors.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text(
              strength.label,
              style: KnText.tiny.copyWith(
                color: strength.level == StrengthLevel.empty
                    ? KnColors.textSecondary
                    : color,
                fontWeight: FontWeight.w600,
              ),
            ),
            const Spacer(),
            if (showBits)
              Text('${strength.bits} bits', style: KnText.tinyMuted),
          ],
        ),
      ],
    );
  }
}

class KnEmptyState extends StatelessWidget {
  const KnEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: KnColors.bgSurfaceElevated,
                borderRadius: BorderRadius.circular(KnDims.radiusLg),
                border: Border.all(color: KnColors.borderSubtle),
              ),
              child: Icon(icon, color: KnColors.accent, size: 24),
            ),
            const SizedBox(height: 14),
            Text(title, style: KnText.cardTitle, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Text(
                message,
                style: KnText.small,
                textAlign: TextAlign.center,
              ),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class KnDivider extends StatelessWidget {
  const KnDivider({super.key, this.height = 16});

  final double height;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: height / 2),
      child: const SizedBox(
        height: 1,
        child: ColoredBox(color: KnColors.borderSubtle),
      ),
    );
  }
}

/// Consistent toast notification.
void showKnToast(
  BuildContext context,
  String message, {
  IconData icon = Icons.check_circle_outline_rounded,
  bool error = false,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 2200),
        margin: const EdgeInsets.all(16),
        content: Row(
          children: [
            Icon(
              error ? Icons.error_outline_rounded : icon,
              size: 16,
              color: error ? KnColors.danger : KnColors.accent,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}
