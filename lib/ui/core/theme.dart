import 'package:flutter/material.dart';

class SoloColors {
  static const Color voidBg = Color(0xFF03060D);
  static const Color obsidian = Color(0xFF060B16);
  static const Color panel = Color(0xFF0A1324);
  static const Color panelElevated = Color(0xFF0F1B33);
  static const Color borderDim = Color(0x2800E5FF);
  static const Color borderBright = Color(0x8800E5FF);

  static const Color cyan = Color(0xFF00E5FF);
  static const Color cyanSoft = Color(0xFF38BDF8);
  static const Color cobalt = Color(0xFF3B82F6);
  static const Color violet = Color(0xFFA855F7);
  static const Color violetDeep = Color(0xFF7C3AED);
  static const Color crimson = Color(0xFFF43F5E);
  static const Color amber = Color(0xFFF59E0B);
  static const Color emerald = Color(0xFF10B981);

  static const Color textMain = Color(0xFFEEF6FF);
  static const Color textMuted = Color(0xFF8AA4C2);
  static const Color textDim = Color(0xFF536B87);
}

ThemeData buildSoloTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: SoloColors.voidBg,
    colorScheme: const ColorScheme.dark(
      primary: SoloColors.cyan,
      secondary: SoloColors.violet,
      surface: SoloColors.panel,
      error: SoloColors.crimson,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: SoloColors.textMain,
    ),
    cardTheme: CardThemeData(
      color: SoloColors.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: SoloColors.borderDim),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: SoloColors.obsidian,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SoloColors.borderDim),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SoloColors.borderDim),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: SoloColors.cyan, width: 1.4),
      ),
      labelStyle: const TextStyle(color: SoloColors.textMuted, fontSize: 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
    ),
  );
}
