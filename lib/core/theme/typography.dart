import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// V2-B typography system pairing `Poppins` (headings & hero figures),
/// `Inter` (UI & ledger rows), and `IBM Plex Mono` (micro index metadata).
class SakuinTypography {
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static TextStyle numericStyle({
    required double fontSize,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    bool display = false,
  }) {
    final builder = display ? GoogleFonts.poppins : GoogleFonts.inter;
    return builder(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularFigures,
    ).copyWith(
      fontWeight: fontWeight,
      fontFeatures: tabularFigures,
    );
  }

  static TextStyle microIndex(Color color) {
    return GoogleFonts.ibmPlexMono(
      fontSize: 11,
      height: 14 / 11,
      fontWeight: FontWeight.w500,
      color: color,
      fontFeatures: tabularFigures,
      letterSpacing: 0.2,
    );
  }

  static TextTheme textTheme(Color textColor, Color mutedColor) {
    final base = GoogleFonts.interTextTheme();

    return base.copyWith(
      displayLarge: GoogleFonts.poppins(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: -0.3,
        fontFeatures: tabularFigures,
      ),
      displayMedium: GoogleFonts.poppins(
        fontSize: 26,
        height: 34 / 26,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: -0.2,
        fontFeatures: tabularFigures,
      ),
      headlineMedium: GoogleFonts.poppins(
        fontSize: 20,
        height: 28 / 20,
        fontWeight: FontWeight.w600,
        color: textColor,
        letterSpacing: -0.2,
      ),
      headlineSmall: GoogleFonts.poppins(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      titleLarge: GoogleFonts.poppins(
        fontSize: 16,
        height: 22 / 16,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      titleMedium: GoogleFonts.inter(
        fontSize: 15,
        height: 21 / 15,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      titleSmall: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
        color: textColor,
      ),
      bodyLarge: GoogleFonts.inter(
        fontSize: 15,
        height: 22 / 15,
        fontWeight: FontWeight.w400,
        color: textColor,
      ),
      bodyMedium: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
        color: textColor,
      ),
      bodySmall: GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
        color: mutedColor,
      ),
      labelLarge: GoogleFonts.inter(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: textColor,
      ),
      labelMedium: GoogleFonts.inter(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
        color: mutedColor,
      ),
      labelSmall: microIndex(mutedColor),
    );
  }
}
