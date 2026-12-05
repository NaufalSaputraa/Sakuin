import 'package:flutter/material.dart';

/// V2-B (Indigo Ink & Vermilion Seal) color palette and Material 3 [ColorScheme]s.
///
/// Static field names are preserved so existing feature widgets upgrade cleanly.
class SakuinColors {
  // Light Palette (Warm Paper + Indigo Ink + Vermilion Seal)
  static const Color lightBackground = Color(0xFFF7F6F2);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF1A2B49);
  static const Color lightOnPrimary = Color(0xFFFFFFFF);
  static const Color lightPrimaryContainer = Color(0xFFE4EAF4);
  static const Color lightSecondary = Color(0xFF1A2B49);
  static const Color lightAccent = Color(0xFFC83E24);
  static const Color lightOnBackground = Color(0xFF141820);
  static const Color lightOnSurface = Color(0xFF4D5564);
  static const Color lightMuted = Color(0xFF646E7E);
  static const Color lightIncome = Color(0xFF157A4B);
  static const Color lightExpense = Color(0xFFB93228);
  static const Color lightWarning = Color(0xFFA65E08);

  // Dark Palette (Deep Ink Obsidian + Luminous Sky Ink)
  static const Color darkBackground = Color(0xFF0E1117);
  static const Color darkSurface = Color(0xFF151A23);
  static const Color darkPrimary = Color(0xFF7AB8FF);
  static const Color darkOnPrimary = Color(0xFF0B1526);
  static const Color darkPrimaryContainer = Color(0xFF1D2C44);
  static const Color darkSecondary = Color(0xFF7AB8FF);
  static const Color darkAccent = Color(0xFFF07256);
  static const Color darkOnBackground = Color(0xFFEEF2F6);
  static const Color darkOnSurface = Color(0xFFA9B3C4);
  static const Color darkMuted = Color(0xFF8490A3);
  static const Color darkIncome = Color(0xFF56C291);
  static const Color darkExpense = Color(0xFFEE6E67);
  static const Color darkWarning = Color(0xFFE5B052);

  static ColorScheme get lightScheme => const ColorScheme(
        brightness: Brightness.light,
        primary: lightPrimary,
        onPrimary: lightOnPrimary,
        primaryContainer: lightPrimaryContainer,
        onPrimaryContainer: Color(0xFF1A2B49),
        secondary: lightSecondary,
        onSecondary: Colors.white,
        secondaryContainer: Color(0xFFE4EAF4),
        onSecondaryContainer: Color(0xFF1A2B49),
        surface: lightSurface,
        onSurface: lightOnBackground,
        onSurfaceVariant: lightOnSurface,
        surfaceContainerLowest: Color(0xFFFFFFFF),
        surfaceContainerLow: Color(0xFFFAF9F5),
        surfaceContainer: Color(0xFFF7F6F2),
        surfaceContainerHigh: Color(0xFFECE9E1),
        surfaceContainerHighest: Color(0xFFE3DFD4),
        error: lightExpense,
        onError: Colors.white,
        errorContainer: Color(0xFFFBEAE8),
        onErrorContainer: lightExpense,
        outline: Color(0x26141820),
        outlineVariant: Color(0x14141820),
      );

  static ColorScheme get darkScheme => const ColorScheme(
        brightness: Brightness.dark,
        primary: darkPrimary,
        onPrimary: darkOnPrimary,
        primaryContainer: darkPrimaryContainer,
        onPrimaryContainer: Color(0xFFB8D8FF),
        secondary: darkSecondary,
        onSecondary: Color(0xFF0B1526),
        secondaryContainer: Color(0xFF1D2C44),
        onSecondaryContainer: Color(0xFFB8D8FF),
        surface: darkSurface,
        onSurface: darkOnBackground,
        onSurfaceVariant: darkOnSurface,
        surfaceContainerLowest: Color(0xFF0E1117),
        surfaceContainerLow: Color(0xFF151A23),
        surfaceContainer: Color(0xFF1B2230),
        surfaceContainerHigh: Color(0xFF202735),
        surfaceContainerHighest: Color(0xFF293244),
        error: darkExpense,
        onError: Color(0xFF2B1818),
        errorContainer: Color(0xFF2B1818),
        onErrorContainer: darkExpense,
        outline: Color(0x26EEF2F6),
        outlineVariant: Color(0x14EEF2F6),
      );
}
