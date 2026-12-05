import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'color_schemes.dart';
import 'sakuin_theme_colors.dart';
import 'typography.dart';

class AppTheme {
  /// Build a [ThemeData] from an explicit [ColorScheme].
  static ThemeData light({ColorScheme? scheme}) {
    final s = scheme ?? SakuinColors.lightScheme;
    final typography = SakuinTypography.textTheme(
      SakuinColors.lightOnBackground,
      SakuinColors.lightMuted,
    );
    final ext = SakuinThemeColors.light.copyWith(
      accentPrimary: s.primary,
      accentOnPrimary: s.onPrimary,
      accentContainer: s.primaryContainer,
      accentOnContainer: s.onPrimaryContainer,
    );

    return _build(
      scheme: s,
      sakuinColors: ext,
      typography: typography,
      scaffoldBg: ext.bgCanvas,
      brightness: Brightness.light,
    );
  }

  static ThemeData dark({ColorScheme? scheme}) {
    final s = scheme ?? SakuinColors.darkScheme;
    final typography = SakuinTypography.textTheme(
      SakuinColors.darkOnBackground,
      SakuinColors.darkMuted,
    );
    final ext = SakuinThemeColors.dark.copyWith(
      accentPrimary: s.primary,
      accentOnPrimary: s.onPrimary,
      accentContainer: s.primaryContainer,
      accentOnContainer: s.onPrimaryContainer,
    );

    return _build(
      scheme: s,
      sakuinColors: ext,
      typography: typography,
      scaffoldBg: ext.bgCanvas,
      brightness: Brightness.dark,
    );
  }

  static ThemeData get lightTheme => light();
  static ThemeData get darkTheme => dark();

  static ThemeData _build({
    required ColorScheme scheme,
    required SakuinThemeColors sakuinColors,
    required TextTheme typography,
    required Color scaffoldBg,
    required Brightness brightness,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffoldBg,
      textTheme: typography,
      extensions: [sakuinColors],
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: (brightness == Brightness.light
                ? SystemUiOverlayStyle.dark
                : SystemUiOverlayStyle.light)
            .copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: typography.headlineSmall,
        iconTheme: IconThemeData(color: sakuinColors.textPrimary),
      ),
      cardTheme: CardThemeData(
        color: sakuinColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: sakuinColors.borderHairline, width: 1),
        ),
        margin: EdgeInsets.zero,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: sakuinColors.bgSurface,
        elevation: 4,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: sakuinColors.bgSubtle,
        selectedColor: sakuinColors.accentContainer,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        labelStyle: typography.labelMedium,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        elevation: 3,
        shape: const StadiumBorder(),
      ),
    );
  }
}
