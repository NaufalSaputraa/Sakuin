import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'color_schemes.dart';
import 'sakuin_theme_colors.dart';
import 'typography.dart';

class AppTheme {
  /// Build a light [ThemeData] from an explicit [ColorScheme].
  static ThemeData light({
    ColorScheme? scheme,
    bool useDynamicSurfaces = false,
  }) {
    final s = scheme ?? SakuinColors.lightScheme;
    final typography = SakuinTypography.textTheme(
      useDynamicSurfaces ? s.onSurface : SakuinColors.lightOnBackground,
      useDynamicSurfaces ? s.onSurfaceVariant : SakuinColors.lightMuted,
    );
    final ext = _resolveExtension(
      base: SakuinThemeColors.light,
      scheme: s,
      useDynamicSurfaces: useDynamicSurfaces,
    );

    return _build(
      scheme: s,
      sakuinColors: ext,
      typography: typography,
      scaffoldBg: ext.bgCanvas,
      brightness: Brightness.light,
    );
  }

  /// Build a dark [ThemeData] from an explicit [ColorScheme].
  static ThemeData dark({
    ColorScheme? scheme,
    bool useDynamicSurfaces = false,
  }) {
    final s = scheme ?? SakuinColors.darkScheme;
    final typography = SakuinTypography.textTheme(
      useDynamicSurfaces ? s.onSurface : SakuinColors.darkOnBackground,
      useDynamicSurfaces ? s.onSurfaceVariant : SakuinColors.darkMuted,
    );
    final ext = _resolveExtension(
      base: SakuinThemeColors.dark,
      scheme: s,
      useDynamicSurfaces: useDynamicSurfaces,
    );

    return _build(
      scheme: s,
      sakuinColors: ext,
      typography: typography,
      scaffoldBg: ext.bgCanvas,
      brightness: Brightness.dark,
    );
  }

  static SakuinThemeColors _resolveExtension({
    required SakuinThemeColors base,
    required ColorScheme scheme,
    required bool useDynamicSurfaces,
  }) {
    if (!useDynamicSurfaces) {
      return base.copyWith(
        accentPrimary: scheme.primary,
        accentOnPrimary: scheme.onPrimary,
        accentContainer: scheme.primaryContainer,
        accentOnContainer: scheme.onPrimaryContainer,
      );
    }

    return base.copyWith(
      bgCanvas: scheme.surface,
      bgSurface: scheme.surfaceContainerLow,
      bgElevated: scheme.surfaceContainer,
      bgSubtle: scheme.surfaceContainerHigh,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      borderHairline: scheme.outlineVariant,
      borderStrong: scheme.outline,
      accentPrimary: scheme.primary,
      accentOnPrimary: scheme.onPrimary,
      accentContainer: scheme.primaryContainer,
      accentOnContainer: scheme.onPrimaryContainer,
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
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.primary,
          minimumSize: const Size(0, 48),
          side: BorderSide(color: sakuinColors.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: scheme.primary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: sakuinColors.bgSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: sakuinColors.borderHairline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: sakuinColors.borderHairline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.5),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: sakuinColors.bgSurface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: sakuinColors.bgSurface,
        indicatorColor: sakuinColors.accentContainer,
        elevation: 0,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return sakuinColors.accentContainer;
            }
            return null;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return sakuinColors.accentOnContainer;
            }
            return sakuinColors.textSecondary;
          }),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: sakuinColors.borderHairline,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}
