import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CMTheme {
  static const Color bg = Color(0xFF070D19);
  static const Color surface = Color(0xFF0F1A30);
  static const Color surfaceLight = Color(0xFF172746);
  static const Color border = Color(0xFF263B66);

  static const Color orange = Color(0xFFFF6B1A);
  static const Color orangeDeep = Color(0xFFD94400);
  static const Color green = Color(0xFF1AD17F);
  static const Color gold = Color(0xFFFFC83D);
  static const Color goldDeep = Color(0xFFD48806);
  static const Color red = Color(0xFFFF4757);
  static const Color cyan = Color(0xFF2FC1FF);
  static const Color textPrimary = Color(0xFFF6F9FF);
  static const Color textMuted = Color(0xFF9EB3D8);

  static const SystemUiOverlayStyle darkOverlay = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Color(0xFF070D19),
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  );

  static TextStyle displayStyle({
    double size = 24,
    Color color = textPrimary,
    double letterSpacing = 0.8,
  }) {
    return TextStyle(
      fontSize: size,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      color: color,
      letterSpacing: letterSpacing,
      height: 1.05,
    );
  }

  static ThemeData build() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      colorScheme: const ColorScheme.dark(
        primary: orange,
        secondary: green,
        tertiary: gold,
        surface: surface,
        error: red,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: darkOverlay,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          color: textPrimary,
          letterSpacing: 0.7,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: border, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: orange,
          foregroundColor: Colors.white,
          elevation: 6,
          shadowColor: orange.withValues(alpha: 0.45),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 15),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w900,
            fontStyle: FontStyle.italic,
            fontSize: 15,
            letterSpacing: 0.8,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          side: const BorderSide(color: border, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            letterSpacing: 0.5,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceLight,
        selectedColor: orange,
        labelStyle: const TextStyle(
          color: textPrimary,
          fontWeight: FontWeight.w800,
          fontSize: 12,
        ),
        side: const BorderSide(color: border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: border, width: 1.5),
        ),
      ),
    );
  }
}
