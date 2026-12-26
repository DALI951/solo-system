import 'dart:ui';
import 'package:flutter/material.dart';

/// Available Solo Leveling HUD visual presets (live-switchable in Settings).
enum SoloThemePreset {
  systemCyan,
  shadowMonarch,
  redGate,
  sovereignGold,
}

extension SoloThemePresetX on SoloThemePreset {
  String get id => name;

  String get title => switch (this) {
        SoloThemePreset.systemCyan => 'System Cyan',
        SoloThemePreset.shadowMonarch => 'Shadow Monarch',
        SoloThemePreset.redGate => 'Red Gate',
        SoloThemePreset.sovereignGold => 'National Gold',
      };

  String get subtitle => switch (this) {
        SoloThemePreset.systemCyan => 'Classic holographic System Blue',
        SoloThemePreset.shadowMonarch => 'Arise violet-obsidian aura',
        SoloThemePreset.redGate => 'Crimson emergency gate HUD',
        SoloThemePreset.sovereignGold => 'S-Rank sovereign telemetry',
      };

  static SoloThemePreset fromId(String? raw) => SoloThemePreset.values.firstWhere(
        (e) => e.name == raw,
        orElse: () => SoloThemePreset.systemCyan,
      );
}

/// Static fallback colors (also preserved for compatibility across existing references).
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

/// Typed ThemeExtension carrying live-switchable Monarch HUD tokens.
@immutable
class SoloTokens extends ThemeExtension<SoloTokens> {
  const SoloTokens({
    required this.preset,
    required this.voidBg,
    required this.obsidian,
    required this.panel,
    required this.panelElevated,
    required this.accent,
    required this.accentSoft,
    required this.secondary,
    required this.borderDim,
    required this.borderBright,
    required this.accentHex,
    required this.reducedMotion,
    required this.hapticsEnabled,
  });

  final SoloThemePreset preset;
  final Color voidBg;
  final Color obsidian;
  final Color panel;
  final Color panelElevated;
  final Color accent;
  final Color accentSoft;
  final Color secondary;
  final Color borderDim;
  final Color borderBright;
  final String accentHex;
  final bool reducedMotion;
  final bool hapticsEnabled;

  factory SoloTokens.forPreset(
    SoloThemePreset preset, {
    bool reducedMotion = false,
    bool hapticsEnabled = true,
  }) {
    return switch (preset) {
      SoloThemePreset.systemCyan => SoloTokens(
          preset: preset,
          voidBg: const Color(0xFF03060D),
          obsidian: const Color(0xFF060C18),
          panel: const Color(0xFF0A1426),
          panelElevated: const Color(0xFF101F3A),
          accent: const Color(0xFF00E5FF),
          accentSoft: const Color(0xFF38BDF8),
          secondary: const Color(0xFFA855F7),
          borderDim: const Color(0x2E00E5FF),
          borderBright: const Color(0x9400E5FF),
          accentHex: '#00e5ff',
          reducedMotion: reducedMotion,
          hapticsEnabled: hapticsEnabled,
        ),
      SoloThemePreset.shadowMonarch => SoloTokens(
          preset: preset,
          voidBg: const Color(0xFF05030D),
          obsidian: const Color(0xFF0A0619),
          panel: const Color(0xFF120B29),
          panelElevated: const Color(0xFF1C123F),
          accent: const Color(0xFFB87AFF),
          accentSoft: const Color(0xFFD8B4FE),
          secondary: const Color(0xFF00E5FF),
          borderDim: const Color(0x34B87AFF),
          borderBright: const Color(0xA4B87AFF),
          accentHex: '#b87aff',
          reducedMotion: reducedMotion,
          hapticsEnabled: hapticsEnabled,
        ),
      SoloThemePreset.redGate => SoloTokens(
          preset: preset,
          voidBg: const Color(0xFF0C0307),
          obsidian: const Color(0xFF15060D),
          panel: const Color(0xFF1F0A14),
          panelElevated: const Color(0xFF2E101E),
          accent: const Color(0xFFFF2E5B),
          accentSoft: const Color(0xFFFB7185),
          secondary: const Color(0xFFF59E0B),
          borderDim: const Color(0x34FF2E5B),
          borderBright: const Color(0xA4FF2E5B),
          accentHex: '#ff2e5b',
          reducedMotion: reducedMotion,
          hapticsEnabled: hapticsEnabled,
        ),
      SoloThemePreset.sovereignGold => SoloTokens(
          preset: preset,
          voidBg: const Color(0xFF080705),
          obsidian: const Color(0xFF120F0A),
          panel: const Color(0xFF1B160D),
          panelElevated: const Color(0xFF292114),
          accent: const Color(0xFFF5B731),
          accentSoft: const Color(0xFFFDE047),
          secondary: const Color(0xFF38BDF8),
          borderDim: const Color(0x34F5B731),
          borderBright: const Color(0xA4F5B731),
          accentHex: '#f5b731',
          reducedMotion: reducedMotion,
          hapticsEnabled: hapticsEnabled,
        ),
    };
  }

  @override
  SoloTokens copyWith({
    SoloThemePreset? preset,
    Color? voidBg,
    Color? obsidian,
    Color? panel,
    Color? panelElevated,
    Color? accent,
    Color? accentSoft,
    Color? secondary,
    Color? borderDim,
    Color? borderBright,
    String? accentHex,
    bool? reducedMotion,
    bool? hapticsEnabled,
  }) =>
      SoloTokens(
        preset: preset ?? this.preset,
        voidBg: voidBg ?? this.voidBg,
        obsidian: obsidian ?? this.obsidian,
        panel: panel ?? this.panel,
        panelElevated: panelElevated ?? this.panelElevated,
        accent: accent ?? this.accent,
        accentSoft: accentSoft ?? this.accentSoft,
        secondary: secondary ?? this.secondary,
        borderDim: borderDim ?? this.borderDim,
        borderBright: borderBright ?? this.borderBright,
        accentHex: accentHex ?? this.accentHex,
        reducedMotion: reducedMotion ?? this.reducedMotion,
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      );

  @override
  SoloTokens lerp(ThemeExtension<SoloTokens>? other, double t) {
    if (other is! SoloTokens) return this;
    return SoloTokens(
      preset: t < 0.5 ? preset : other.preset,
      voidBg: Color.lerp(voidBg, other.voidBg, t)!,
      obsidian: Color.lerp(obsidian, other.obsidian, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      panelElevated: Color.lerp(panelElevated, other.panelElevated, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      secondary: Color.lerp(secondary, other.secondary, t)!,
      borderDim: Color.lerp(borderDim, other.borderDim, t)!,
      borderBright: Color.lerp(borderBright, other.borderBright, t)!,
      accentHex: t < 0.5 ? accentHex : other.accentHex,
      reducedMotion: t < 0.5 ? reducedMotion : other.reducedMotion,
      hapticsEnabled: t < 0.5 ? hapticsEnabled : other.hapticsEnabled,
    );
  }
}

extension SoloThemeContext on BuildContext {
  SoloTokens get solo =>
      Theme.of(this).extension<SoloTokens>() ??
      SoloTokens.forPreset(SoloThemePreset.systemCyan);
}

/// Curated tactical typography helpers (100% offline bundled OFL fonts).
class SoloText {
  static TextStyle display(
    double size, {
    Color color = SoloColors.textMain,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 1.1,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'Rajdhani',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
      );

  static TextStyle label(
    double size, {
    Color color = SoloColors.textMuted,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 1.4,
  }) =>
      TextStyle(
        fontFamily: 'Rajdhani',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
      );

  static TextStyle body(
    double size, {
    Color color = SoloColors.textMain,
    FontWeight weight = FontWeight.w500,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'ChakraPetch',
        fontSize: size,
        fontWeight: weight,
        color: color,
        height: height,
      );

  static TextStyle mono(
    double size, {
    Color color = SoloColors.textMain,
    FontWeight weight = FontWeight.w700,
    double letterSpacing = 0.6,
    double? height,
  }) =>
      TextStyle(
        fontFamily: 'JetBrainsMono',
        fontSize: size,
        fontWeight: weight,
        color: color,
        letterSpacing: letterSpacing,
        height: height,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}

ThemeData buildSoloTheme({
  SoloThemePreset preset = SoloThemePreset.systemCyan,
  bool reducedMotion = false,
  bool hapticsEnabled = true,
}) {
  final tokens = SoloTokens.forPreset(
    preset,
    reducedMotion: reducedMotion,
    hapticsEnabled: hapticsEnabled,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'ChakraPetch',
    scaffoldBackgroundColor: tokens.voidBg,
    extensions: [tokens],
    colorScheme: ColorScheme.dark(
      primary: tokens.accent,
      secondary: tokens.secondary,
      surface: tokens.panel,
      error: SoloColors.crimson,
    ),
    textTheme: const TextTheme(
      displaySmall: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, color: SoloColors.textMain),
      headlineMedium: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, color: SoloColors.textMain),
      headlineSmall: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, color: SoloColors.textMain),
      titleLarge: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, color: SoloColors.textMain),
      titleMedium: TextStyle(fontFamily: 'ChakraPetch', fontWeight: FontWeight.w600, color: SoloColors.textMain),
      bodyLarge: TextStyle(fontFamily: 'ChakraPetch', color: SoloColors.textMain),
      bodyMedium: TextStyle(fontFamily: 'ChakraPetch', color: SoloColors.textMain),
      bodySmall: TextStyle(fontFamily: 'ChakraPetch', color: SoloColors.textMuted),
      labelLarge: TextStyle(fontFamily: 'Rajdhani', fontWeight: FontWeight.w700, letterSpacing: 1.0),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: SoloColors.textMain,
    ),
    cardTheme: CardThemeData(
      color: tokens.panel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: tokens.borderDim),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: tokens.obsidian,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.borderDim),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.borderDim),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: tokens.accent, width: 1.5),
      ),
      labelStyle: const TextStyle(color: SoloColors.textMuted, fontSize: 12),
      hintStyle: const TextStyle(color: SoloColors.textDim, fontSize: 12.5),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: tokens.panelElevated,
      contentTextStyle: SoloText.body(12.5, color: SoloColors.textMain),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: tokens.borderBright),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
