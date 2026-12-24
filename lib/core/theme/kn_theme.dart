import 'package:material_ui/material_ui.dart';

import 'kn_motion.dart';

/// Keynest design tokens (dark-first, ice-blue accent).
class KnColors {
  KnColors._();

  static const bgPrimary = Color(0xFF090B10);
  static const bgSecondary = Color(0xFF10141D);
  static const bgSurface = Color(0xFF161C28);
  static const bgSurfaceElevated = Color(0xFF1D2535);
  static const bgSurfaceHover = Color(0xFF252F42);
  static const bgInput = Color(0xFF0E121A);

  static const accent = Color(0xFF7CC4FA);
  static const accentHover = Color(0xFF9DD4FC);
  static const accentActive = Color(0xFF5BA8E6);
  static const accentSecondary = Color(0xFF4B7BA6);
  static const accentSubtle = Color(0x1F7CC4FA);
  static const accentSubtleHover = Color(0x2E7CC4FA);
  static const accentBorder = Color(0x477CC4FA);

  static const textPrimary = Color(0xFFF1F5F9);
  static const textSecondary = Color(0xFF94A3B8);
  static const textMuted = Color(0xFF64748B);
  static const textOnAccent = Color(0xFF07111C);

  static const borderSubtle = Color(0x1C94A3B8);
  static const borderDefault = Color(0x2E94A3B8);
  static const borderStrong = Color(0x4794A3B8);

  static const success = Color(0xFF4ADE80);
  static const successBg = Color(0x1C4ADE80);
  static const successBorder = Color(0x384ADE80);
  static const warning = Color(0xFFFBBF24);
  static const warningBg = Color(0x1CFBBF24);
  static const warningBorder = Color(0x38FBBF24);
  static const danger = Color(0xFFF87171);
  static const dangerBg = Color(0x1FF87171);
  static const dangerBorder = Color(0x40F87171);

  static const scrim = Color(0xB805070B);
  static const hoverTint = Color(0x1494A3B8);
}

class KnText {
  KnText._();

  static const h1 = TextStyle(
    fontSize: 24,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.48,
    color: KnColors.textPrimary,
    height: 1.25,
  );
  static const h2 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.3,
    color: KnColors.textPrimary,
    height: 1.3,
  );
  static const h3 = TextStyle(
    fontSize: 17,
    fontWeight: FontWeight.w600,
    letterSpacing: -0.15,
    color: KnColors.textPrimary,
    height: 1.35,
  );
  static const cardTitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: KnColors.textPrimary,
    height: 1.35,
  );
  static const body = TextStyle(
    fontSize: 15,
    color: KnColors.textPrimary,
    height: 1.45,
  );
  static const bodySecondary = TextStyle(
    fontSize: 15,
    color: KnColors.textSecondary,
    height: 1.5,
  );
  static const label = TextStyle(
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: KnColors.textPrimary,
    height: 1.35,
  );
  static const small = TextStyle(
    fontSize: 13,
    color: KnColors.textSecondary,
    height: 1.45,
  );
  static const tiny = TextStyle(
    fontSize: 12,
    color: KnColors.textSecondary,
    height: 1.4,
  );
  static const tinyMuted = TextStyle(
    fontSize: 12,
    color: KnColors.textMuted,
    height: 1.4,
  );
  static const sectionLabel = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.72,
    color: KnColors.textMuted,
    height: 1.3,
  );
  static const mono = TextStyle(
    fontFamily: 'Consolas',
    fontFamilyFallback: [
      'Cascadia Code',
      'Roboto Mono',
      'monospace',
      'Courier New',
    ],
    fontSize: 13,
    color: KnColors.textPrimary,
    height: 1.45,
  );
}

class KnDims {
  KnDims._();

  static const double radiusSm = 6;
  static const double radiusMd = 10;
  static const double radiusLg = 14;
  static const double radiusXl = 20;
  static const double sidebarWidth = 244;
  static const double listPaneWidth = 340;
  static const double desktopBreakpoint = 900;
  static const double wideSplitBreakpoint = 1000;
}

ThemeData buildKnTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: KnColors.accent,
    onPrimary: KnColors.textOnAccent,
    secondary: KnColors.accentSecondary,
    onSecondary: KnColors.textPrimary,
    error: KnColors.danger,
    onError: KnColors.textOnAccent,
    surface: KnColors.bgSurface,
    onSurface: KnColors.textPrimary,
    surfaceContainerHighest: KnColors.bgSurfaceElevated,
    outline: KnColors.borderDefault,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: KnColors.bgPrimary,
    canvasColor: KnColors.bgPrimary,
    dividerColor: KnColors.borderSubtle,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    hoverColor: Colors.transparent,
    fontFamilyFallback: const ['Segoe UI', 'Roboto', 'sans-serif'],
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: KnColors.accent,
      selectionColor: KnColors.accentSubtle,
      selectionHandleColor: KnColors.accent,
    ),
    scrollbarTheme: ScrollbarThemeData(
      thickness: WidgetStateProperty.all(6),
      radius: const Radius.circular(99),
      thumbColor: WidgetStateProperty.all(const Color(0x2E94A3B8)),
      crossAxisMargin: 2,
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: KnColors.bgSurfaceElevated,
      elevation: 0,
      contentTextStyle: TextStyle(
        fontSize: 13,
        color: KnColors.textPrimary,
        height: 1.35,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(10)),
        side: BorderSide(color: KnColors.borderStrong),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: KnColors.bgSurfaceElevated,
      surfaceTintColor: Colors.transparent,
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: KnColors.borderDefault),
      ),
      textStyle: KnText.label,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: KnColors.bgSurfaceElevated,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: KnColors.borderDefault),
      ),
      textStyle: KnText.tiny.copyWith(color: KnColors.textPrimary),
      waitDuration: const Duration(milliseconds: 500),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: KnColors.accent,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
      ),
    ),
    iconTheme: const IconThemeData(color: KnColors.textSecondary, size: 20),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: KnPageTransitionsBuilder(),
        TargetPlatform.windows: KnPageTransitionsBuilder(),
        TargetPlatform.linux: KnPageTransitionsBuilder(),
        TargetPlatform.macOS: KnPageTransitionsBuilder(),
        TargetPlatform.iOS: KnPageTransitionsBuilder(),
        TargetPlatform.fuchsia: KnPageTransitionsBuilder(),
      },
    ),
  );
}
