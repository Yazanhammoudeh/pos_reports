import 'package:flutter/material.dart';

/// Colours taken from the POS report dashboard design.
abstract final class GctColors {
  static const navy = Color(0xFF0D2145);
  static const navySoft = Color(0xFF1B3B68);
  static const blue = Color(0xFF2563EB);
  static const blueLight = Color(0xFFEAF2FF);
  static const orange = Color(0xFFF59E0B);
  static const green = Color(0xFF16A34A);
  static const red = Color(0xFFDC2626);
  static const ink = Color(0xFF0F2D52);
  static const muted = Color(0xFF64748B);
  static const line = Color(0xFFE2E8F0);
  static const pageBg = Color(0xFFF4F7FB);
  static const cardBg = Colors.white;
}

ThemeData buildAppTheme({Brightness brightness = Brightness.light}) {
  final isDark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: GctColors.blue,
    brightness: brightness,
    primary: isDark ? Colors.blue.shade300 : GctColors.blue,
    surface: isDark ? const Color(0xFF101827) : Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: isDark ? const Color(0xFF0B1220) : GctColors.pageBg,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? const Color(0xFF0B1220) : Colors.white,
      foregroundColor: isDark ? Colors.white : GctColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: isDark ? Colors.white : GctColors.ink,
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    ),
    cardTheme: CardTheme(
      color: isDark ? const Color(0xFF101827) : GctColors.cardBg,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: isDark ? const Color(0xFF1E293B) : GctColors.line),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: GctColors.navy,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF101827) : Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : GctColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: isDark ? const Color(0xFF334155) : GctColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: GctColors.blue, width: 1.5),
      ),
    ),
    dividerTheme: DividerThemeData(
      color: isDark ? const Color(0xFF1E293B) : GctColors.line,
      space: 1,
    ),
  );
}
