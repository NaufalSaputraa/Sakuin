import 'package:flutter/material.dart';

/// Semantic color tokens for Sakuin's V2-B (Indigo Ink & Vermilion Seal)
/// design system, supporting both Light (Warm Paper) and Dark (Deep Ink Obsidian)
/// modes with WCAG AA contrast.
@immutable
class SakuinThemeColors extends ThemeExtension<SakuinThemeColors> {
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgElevated;
  final Color bgSubtle;
  final Color heroSurface;
  final Color heroOnSurface;
  final Color heroSparkline;
  final Color borderHairline;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accentPrimary;
  final Color accentOnPrimary;
  final Color accentContainer;
  final Color accentOnContainer;
  final Color sealPrimary;
  final Color sealOnPrimary;
  final Color income;
  final Color incomeBg;
  final Color expense;
  final Color expenseBg;
  final Color warning;
  final Color warningBg;
  final Color catFood;
  final Color catFoodBg;
  final Color catTrans;
  final Color catUtil;
  final Color glassFill;
  final Color glassStroke;
  final Color glassPillActive;
  final Color glassShadow;

  const SakuinThemeColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgElevated,
    required this.bgSubtle,
    required this.heroSurface,
    required this.heroOnSurface,
    required this.heroSparkline,
    required this.borderHairline,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accentPrimary,
    required this.accentOnPrimary,
    required this.accentContainer,
    required this.accentOnContainer,
    required this.sealPrimary,
    required this.sealOnPrimary,
    required this.income,
    required this.incomeBg,
    required this.expense,
    required this.expenseBg,
    required this.warning,
    required this.warningBg,
    required this.catFood,
    required this.catFoodBg,
    required this.catTrans,
    required this.catUtil,
    required this.glassFill,
    required this.glassStroke,
    required this.glassPillActive,
    required this.glassShadow,
  });

  static const light = SakuinThemeColors(
    bgCanvas: Color(0xFFF7F6F2),
    bgSurface: Color(0xFFFFFFFF),
    bgElevated: Color(0xFFFAF9F5),
    bgSubtle: Color(0xFFECE9E1),
    heroSurface: Color(0xFF1746D6),
    heroOnSurface: Color(0xFFFFFFFF),
    heroSparkline: Color(0xFF93C5FD),
    borderHairline: Color(0x14141820),
    borderStrong: Color(0x26141820),
    textPrimary: Color(0xFF141820),
    textSecondary: Color(0xFF4D5564),
    textMuted: Color(0xFF646E7E),
    accentPrimary: Color(0xFF1A2B49),
    accentOnPrimary: Color(0xFFFFFFFF),
    accentContainer: Color(0xFFE4EAF4),
    accentOnContainer: Color(0xFF1A2B49),
    sealPrimary: Color(0xFFC83E24),
    sealOnPrimary: Color(0xFFFFFFFF),
    income: Color(0xFF157A4B),
    incomeBg: Color(0xFFE4F4EC),
    expense: Color(0xFFB93228),
    expenseBg: Color(0xFFFBEAE8),
    warning: Color(0xFFA65E08),
    warningBg: Color(0xFFFDF3E3),
    catFood: Color(0xFFB8321A),
    catFoodBg: Color(0xFFFBEAE6),
    catTrans: Color(0xFF1A2B49),
    catUtil: Color(0xFFA65E08),
    glassFill: Color(0x8CFFFFFF),
    glassStroke: Color(0xD9FFFFFF),
    glassPillActive: Color(0x1F1A2B49),
    glassShadow: Color(0x14141820),
  );

  static const dark = SakuinThemeColors(
    bgCanvas: Color(0xFF0E1117),
    bgSurface: Color(0xFF151A23),
    bgElevated: Color(0xFF1B2230),
    bgSubtle: Color(0xFF202735),
    heroSurface: Color(0xFF142654),
    heroOnSurface: Color(0xFFEEF2F6),
    heroSparkline: Color(0xFF7AB8FF),
    borderHairline: Color(0x14EEF2F6),
    borderStrong: Color(0x26EEF2F6),
    textPrimary: Color(0xFFEEF2F6),
    textSecondary: Color(0xFFA9B3C4),
    textMuted: Color(0xFF8490A3),
    accentPrimary: Color(0xFF7AB8FF),
    accentOnPrimary: Color(0xFF0B1526),
    accentContainer: Color(0xFF1D2C44),
    accentOnContainer: Color(0xFFB8D8FF),
    sealPrimary: Color(0xFFEEF2F6),
    sealOnPrimary: Color(0xFF0E1117),
    income: Color(0xFF56C291),
    incomeBg: Color(0xFF13261E),
    expense: Color(0xFFEE6E67),
    expenseBg: Color(0xFF2B1818),
    warning: Color(0xFFE5B052),
    warningBg: Color(0xFF282013),
    catFood: Color(0xFFF07256),
    catFoodBg: Color(0xFF2E1C18),
    catTrans: Color(0xFF7AB8FF),
    catUtil: Color(0xFFE5B052),
    glassFill: Color(0x9E151A23),
    glassStroke: Color(0x2EEEF2F6),
    glassPillActive: Color(0x267AB8FF),
    glassShadow: Color(0x5C000000),
  );

  @override
  SakuinThemeColors copyWith({
    Color? bgCanvas,
    Color? bgSurface,
    Color? bgElevated,
    Color? bgSubtle,
    Color? heroSurface,
    Color? heroOnSurface,
    Color? heroSparkline,
    Color? borderHairline,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accentPrimary,
    Color? accentOnPrimary,
    Color? accentContainer,
    Color? accentOnContainer,
    Color? sealPrimary,
    Color? sealOnPrimary,
    Color? income,
    Color? incomeBg,
    Color? expense,
    Color? expenseBg,
    Color? warning,
    Color? warningBg,
    Color? catFood,
    Color? catFoodBg,
    Color? catTrans,
    Color? catUtil,
    Color? glassFill,
    Color? glassStroke,
    Color? glassPillActive,
    Color? glassShadow,
  }) {
    return SakuinThemeColors(
      bgCanvas: bgCanvas ?? this.bgCanvas,
      bgSurface: bgSurface ?? this.bgSurface,
      bgElevated: bgElevated ?? this.bgElevated,
      bgSubtle: bgSubtle ?? this.bgSubtle,
      heroSurface: heroSurface ?? this.heroSurface,
      heroOnSurface: heroOnSurface ?? this.heroOnSurface,
      heroSparkline: heroSparkline ?? this.heroSparkline,
      borderHairline: borderHairline ?? this.borderHairline,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      accentOnPrimary: accentOnPrimary ?? this.accentOnPrimary,
      accentContainer: accentContainer ?? this.accentContainer,
      accentOnContainer: accentOnContainer ?? this.accentOnContainer,
      sealPrimary: sealPrimary ?? this.sealPrimary,
      sealOnPrimary: sealOnPrimary ?? this.sealOnPrimary,
      income: income ?? this.income,
      incomeBg: incomeBg ?? this.incomeBg,
      expense: expense ?? this.expense,
      expenseBg: expenseBg ?? this.expenseBg,
      warning: warning ?? this.warning,
      warningBg: warningBg ?? this.warningBg,
      catFood: catFood ?? this.catFood,
      catFoodBg: catFoodBg ?? this.catFoodBg,
      catTrans: catTrans ?? this.catTrans,
      catUtil: catUtil ?? this.catUtil,
      glassFill: glassFill ?? this.glassFill,
      glassStroke: glassStroke ?? this.glassStroke,
      glassPillActive: glassPillActive ?? this.glassPillActive,
      glassShadow: glassShadow ?? this.glassShadow,
    );
  }

  @override
  SakuinThemeColors lerp(ThemeExtension<SakuinThemeColors>? other, double t) {
    if (other is! SakuinThemeColors) return this;
    return SakuinThemeColors(
      bgCanvas: Color.lerp(bgCanvas, other.bgCanvas, t)!,
      bgSurface: Color.lerp(bgSurface, other.bgSurface, t)!,
      bgElevated: Color.lerp(bgElevated, other.bgElevated, t)!,
      bgSubtle: Color.lerp(bgSubtle, other.bgSubtle, t)!,
      heroSurface: Color.lerp(heroSurface, other.heroSurface, t)!,
      heroOnSurface: Color.lerp(heroOnSurface, other.heroOnSurface, t)!,
      heroSparkline: Color.lerp(heroSparkline, other.heroSparkline, t)!,
      borderHairline: Color.lerp(borderHairline, other.borderHairline, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      accentOnPrimary: Color.lerp(accentOnPrimary, other.accentOnPrimary, t)!,
      accentContainer: Color.lerp(accentContainer, other.accentContainer, t)!,
      accentOnContainer:
          Color.lerp(accentOnContainer, other.accentOnContainer, t)!,
      sealPrimary: Color.lerp(sealPrimary, other.sealPrimary, t)!,
      sealOnPrimary: Color.lerp(sealOnPrimary, other.sealOnPrimary, t)!,
      income: Color.lerp(income, other.income, t)!,
      incomeBg: Color.lerp(incomeBg, other.incomeBg, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      expenseBg: Color.lerp(expenseBg, other.expenseBg, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningBg: Color.lerp(warningBg, other.warningBg, t)!,
      catFood: Color.lerp(catFood, other.catFood, t)!,
      catFoodBg: Color.lerp(catFoodBg, other.catFoodBg, t)!,
      catTrans: Color.lerp(catTrans, other.catTrans, t)!,
      catUtil: Color.lerp(catUtil, other.catUtil, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassStroke: Color.lerp(glassStroke, other.glassStroke, t)!,
      glassPillActive: Color.lerp(glassPillActive, other.glassPillActive, t)!,
      glassShadow: Color.lerp(glassShadow, other.glassShadow, t)!,
    );
  }
}

/// Convenient accessor for [SakuinThemeColors] with a safe brightness fallback.
extension SakuinThemeContext on BuildContext {
  SakuinThemeColors get sakuinColors {
    final ext = Theme.of(this).extension<SakuinThemeColors>();
    if (ext != null) return ext;
    return Theme.of(this).brightness == Brightness.dark
        ? SakuinThemeColors.dark
        : SakuinThemeColors.light;
  }
}
