import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CricketMania Stadium Edition — V3.0 Design System.
/// Palette: matte stadium charcoal-forest (#101411), sage-pine surfaces (#202923 / #29352C),
/// flat electric stadium lime (#C6F64E), warm chalk ivory (#F3F1E7), sage muted (#A0ADA2),
/// achievement gold (#D7AB58), wicket crimson (#F05D5E), subtle separators (#354239).
class CMTheme {
  // Core Stadium Edition tokens
  static const Color bg = Color(0xFF101411);
  static const Color surface = Color(0xFF202923);
  static const Color surfaceElevated = Color(0xFF29352C);
  static const Color surfaceLight = surfaceElevated; // alias for legacy refs
  static const Color border = Color(0xFF354239);
  static const Color divider = Color(0xFF354239);

  static const Color lime = Color(0xFFC6F64E);
  static const Color onLime = Color(0xFF101411);
  static const Color chalk = Color(0xFFF3F1E7);
  static const Color sage = Color(0xFFA0ADA2);
  static const Color gold = Color(0xFFD7AB58);
  static const Color wicket = Color(0xFFF05D5E);
  static const Color info = Color(0xFF7FA89B);

  // Semantic compatibility aliases mapped strictly to Stadium Edition palette
  // (No navy blue or shiny orange anywhere in the global app theme!)
  static const Color orange = lime;
  static const Color orangeDeep = Color(0xFFA5D234);
  static const Color green = lime;
  static const Color goldDeep = Color(0xFFB58A38);
  static const Color red = wicket;
  static const Color cyan = info;
  static const Color textPrimary = chalk;
  static const Color textMuted = sage;

  // Typography font families (bundled SIL OFL assets)
  static const String displayFont = 'BarlowCondensed';
  static const String bodyFont = 'Barlow';

  // 4/8-point spacing tokens
  static const double sp4 = 4;
  static const double sp8 = 8;
  static const double sp12 = 12;
  static const double sp16 = 16;
  static const double sp20 = 20;
  static const double sp24 = 24;
  static const double sp32 = 32;

  static const double radiusSm = 8;
  static const double radiusMd = 12;
  static const double radiusLg = 16;

  static const SystemUiOverlayStyle darkOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: bg,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  /// Condensed editorial sports display style (clean upright — never italic spam!).
  static TextStyle displayStyle({
    double size = 28,
    Color color = chalk,
    double letterSpacing = 0.6,
    FontWeight weight = FontWeight.w800,
    double height = 0.98,
  }) {
    return TextStyle(
      fontFamily: displayFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle bodyStyle({
    double size = 14,
    Color color = chalk,
    FontWeight weight = FontWeight.w500,
    double height = 1.35,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );
  }

  static TextStyle labelStyle({
    double size = 11,
    Color color = sage,
    double letterSpacing = 1.1,
    FontWeight weight = FontWeight.w700,
  }) {
    return TextStyle(
      fontFamily: bodyFont,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
    );
  }

  static ThemeData build() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: bodyFont,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      dividerColor: divider,
      colorScheme: const ColorScheme.dark(
        primary: lime,
        onPrimary: onLime,
        secondary: gold,
        onSecondary: bg,
        tertiary: chalk,
        surface: surface,
        onSurface: chalk,
        error: wicket,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: bg,
        foregroundColor: chalk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: darkOverlay,
        titleTextStyle: TextStyle(
          fontFamily: displayFont,
          fontSize: 24,
          fontWeight: FontWeight.w800,
          color: chalk,
          letterSpacing: 0.8,
        ),
      ),
      cardTheme: const CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(radiusMd)),
          side: BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: onLime,
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontWeight: FontWeight.w800,
            fontSize: 18,
            letterSpacing: 0.9,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: onLime,
          elevation: 0,
          textStyle: const TextStyle(
            fontFamily: displayFont,
            fontWeight: FontWeight.w800,
            fontSize: 16,
            letterSpacing: 0.8,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: chalk,
          side: const BorderSide(color: border, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(
            fontFamily: bodyFont,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusMd),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surface,
        selectedColor: lime,
        labelStyle: const TextStyle(
          fontFamily: bodyFont,
          color: chalk,
          fontWeight: FontWeight.w600,
          fontSize: 12,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: bodyFont,
          color: onLime,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        showCheckmark: false,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? onLime : sage,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? lime : surfaceElevated,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: divider,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
