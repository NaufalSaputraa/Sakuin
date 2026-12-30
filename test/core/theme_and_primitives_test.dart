import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakuin_app/core/providers/privacy_provider.dart';
import 'package:sakuin_app/core/theme/app_theme.dart';
import 'package:sakuin_app/core/theme/color_schemes.dart';
import 'package:sakuin_app/core/theme/sakuin_theme_colors.dart';
import 'package:sakuin_app/core/theme/theme_provider.dart';
import 'package:sakuin_app/core/widgets/sakuin_glass_container.dart';
import 'package:sakuin_app/core/widgets/sakuin_index_notch.dart';
import 'package:sakuin_app/core/widgets/sakuin_money_text.dart';
import 'package:sakuin_app/core/widgets/sakuin_press_scale.dart';
import 'package:sakuin_app/core/widgets/sakuin_state_views.dart';
import 'package:sakuin_app/core/widgets/wallet_monogram_badge.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color foreground, Color background) {
  final l1 = foreground.computeLuminance();
  final l2 = background.computeLuminance();
  final bright = math.max(l1, l2);
  final dark = math.min(l1, l2);
  return (bright + 0.05) / (dark + 0.05);
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('V2-B Theme & WCAG AA Contrast', () {
    test('removes legacy Pennywise colors and registers SakuinThemeColors', () {
      const legacyColors = {
        0xFF6B5CE7,
        0xFF8B7CF7,
        0xFF0D0D1A,
        0xFFFFF8F0,
      };
      final lightTheme = AppTheme.light();
      final darkTheme = AppTheme.dark();

      expect(legacyColors.contains(lightTheme.colorScheme.primary.toARGB32()), isFalse);
      expect(legacyColors.contains(darkTheme.colorScheme.primary.toARGB32()), isFalse);
      expect(legacyColors.contains(lightTheme.scaffoldBackgroundColor.toARGB32()), isFalse);
      expect(legacyColors.contains(darkTheme.scaffoldBackgroundColor.toARGB32()), isFalse);

      expect(lightTheme.extension<SakuinThemeColors>(), isNotNull);
      expect(darkTheme.extension<SakuinThemeColors>(), isNotNull);
      expect(SakuinColors.lightScheme.primary, const Color(0xFF1A2B49));
      expect(SakuinColors.darkScheme.primary, const Color(0xFF7AB8FF));
      expect(SakuinThemeColors.light.heroSurface, const Color(0xFF1746D6));
      expect(SakuinThemeColors.dark.heroSurface, const Color(0xFF142654));
    });

    test('Light & Dark V2-B color pairings meet WCAG AA (>= 4.5:1)', () {
      for (final palette in [SakuinThemeColors.light, SakuinThemeColors.dark]) {
        expect(_contrastRatio(palette.textPrimary, palette.bgCanvas), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.textPrimary, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.textSecondary, palette.bgCanvas), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.textSecondary, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.textMuted, palette.bgCanvas), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.textMuted, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.accentOnPrimary, palette.accentPrimary), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.accentOnContainer, palette.accentContainer), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.heroOnSurface, palette.heroSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.income, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.income, palette.incomeBg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.expense, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.expense, palette.expenseBg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.warning, palette.bgSurface), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.warning, palette.warningBg), greaterThanOrEqualTo(4.5));
        expect(_contrastRatio(palette.catFood, palette.catFoodBg), greaterThanOrEqualTo(4.5));
      }
    });
  });

  group('SakuinMoneyText', () {
    testWidgets('splits Rp weight (w400) and tabular digits (w600)', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: SakuinMoneyText(
                amount: 14850000,
                fontSize: 24,
                respectPrivacy: false,
              ),
            ),
          ),
        ),
      );

      final textWidget = tester.widget<Text>(find.byType(Text));
      final rootSpan = textWidget.textSpan! as TextSpan;
      final children = rootSpan.children!;

      expect(rootSpan.toPlainText(), 'Rp 14.850.000');
      expect((children[0] as TextSpan).style?.fontWeight, FontWeight.w400);
      expect((children[1] as TextSpan).style?.fontWeight, FontWeight.w600);
      expect(
        (children[1] as TextSpan).style?.fontFeatures,
        contains(const FontFeature.tabularFigures()),
      );
    });

    testWidgets('supports compact mode, signs, and privacy masking', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final container = ProviderContainer();
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const Scaffold(
              body: Column(
                children: [
                  SakuinMoneyText(amount: 1500000, compact: true, showSign: true),
                  SakuinMoneyText(amount: -50000, respectPrivacy: false),
                  SakuinMoneyText(amount: 50000, isHidden: true),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('+1,5 jt'), findsOneWidget);
      expect(find.text('-Rp 50.000'), findsOneWidget);
      expect(find.text('••••••••'), findsOneWidget);

      await container.read(hideBalanceProvider.notifier).setHidden(true);
      await tester.pump();
      expect(find.text('••••••••'), findsNWidgets(2));
    });
  });

  group('SakuinGlassContainer', () {
    testWidgets('uses BackdropFilter when animations enabled and matte fallback when disabled',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: false),
            child: Scaffold(
              body: SakuinGlassContainer(child: Text('Glass')),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const MediaQuery(
            data: MediaQueryData(disableAnimations: true),
            child: Scaffold(
              body: SakuinGlassContainer(child: Text('Matte')),
            ),
          ),
        ),
      );
      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Matte'), findsOneWidget);
    });
  });

  group('SakuinIndexNotch', () {
    testWidgets('calculates percentages and handles zero/negative safely', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: const Scaffold(
            body: Column(
              children: [
                SakuinIndexNotch(
                  physicalBalance: 180000,
                  digitalBalance: 820000,
                  physicalLabel: 'FISIK',
                  digitalLabel: 'DIGITAL',
                ),
                SakuinIndexNotch(
                  physicalBalance: -500,
                  digitalBalance: 0,
                  physicalLabel: 'FISIK',
                  digitalLabel: 'DIGITAL',
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('FISIK 18%'), findsOneWidget);
      expect(find.text('DIGITAL 82%'), findsOneWidget);
      expect(find.text('FISIK 0%'), findsOneWidget);
      expect(find.text('DIGITAL 0%'), findsOneWidget);
    });
  });

  group('WalletMonogramBadge', () {
    test('resolves standard Indonesian providers and custom names', () {
      expect(WalletMonogramBadge.resolveMonogram(name: 'GoPay', provider: 'gopay'), 'GP');
      expect(WalletMonogramBadge.resolveMonogram(name: 'OVO', provider: 'ovo'), 'OV');
      expect(WalletMonogramBadge.resolveMonogram(name: 'DANA', provider: 'dana'), 'DN');
      expect(WalletMonogramBadge.resolveMonogram(name: 'ShopeePay', provider: 'shopeepay'), 'SP');
      expect(WalletMonogramBadge.resolveMonogram(name: 'Cash', isPhysical: true), 'KF');
      expect(WalletMonogramBadge.resolveMonogram(name: 'Tabungan Nikah'), 'TN');
    });
  });

  group('SakuinEmptyState & SakuinErrorState', () {
    testWidgets('renders copy and fires action/retry callbacks', (tester) async {
      var actionTapped = false;
      var retryTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: Column(
              children: [
                SakuinEmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'Belum ada transaksi',
                  subtitle: 'Catat transaksi pertamamu hari ini.',
                  actionLabel: 'Catat Sekarang',
                  onAction: () => actionTapped = true,
                ),
                SakuinErrorState(
                  title: 'Gagal memuat',
                  message: 'Database tidak merespons.',
                  retryLabel: 'Coba Lagi',
                  onRetry: () => retryTapped = true,
                ),
              ],
            ),
          ),
        ),
      );

      await tester.tap(find.text('Catat Sekarang'));
      await tester.tap(find.text('Coba Lagi'));
      expect(actionTapped, isTrue);
      expect(retryTapped, isTrue);
    });
  });

  group('SakuinPressScale', () {
    testWidgets('preserves inner InkWell tap while scaling on pointer down', (tester) async {
      var tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SakuinPressScale(
              child: Material(
                child: InkWell(
                  onTap: () => tapped = true,
                  child: const SizedBox(width: 100, height: 48, child: Text('Press Me')),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Press Me'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });
  });

  group('Material 3 & Dynamic Color', () {
    test('enables Material 3 and defines core component themes', () {
      final light = AppTheme.light();
      final dark = AppTheme.dark();

      expect(light.useMaterial3, isTrue);
      expect(dark.useMaterial3, isTrue);
      expect(light.filledButtonTheme.style, isNotNull);
      expect(light.outlinedButtonTheme.style, isNotNull);
      expect(light.textButtonTheme.style, isNotNull);
      expect(light.inputDecorationTheme.filled, isTrue);
      expect(light.dialogTheme.shape, isNotNull);
      expect(light.snackBarTheme.behavior, SnackBarBehavior.floating);
      expect(light.navigationBarTheme.indicatorColor, isNotNull);
      expect(light.segmentedButtonTheme.style, isNotNull);
      expect(light.dividerTheme.thickness, 1);
      expect(light.listTileTheme.shape, isNotNull);
    });

    test('resolveMaterial3ColorScheme uses platform dynamic scheme when enabled', () {
      final platformScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF006A6A),
        brightness: Brightness.light,
      );

      final resolved = resolveMaterial3ColorScheme(
        brightness: Brightness.light,
        accentState: const AccentColorState(accentName: 'default'),
        dynamicState: const DynamicWallpaperState(enabled: true),
        platformDynamicScheme: platformScheme,
      );

      expect(resolved, equals(platformScheme));
    });

    test('resolveMaterial3ColorScheme falls back to seeded scheme when platform scheme is null', () {
      final resolved = resolveMaterial3ColorScheme(
        brightness: Brightness.dark,
        accentState: const AccentColorState(accentName: 'default'),
        dynamicState: const DynamicWallpaperState(enabled: true),
      );
      final expectedSeed = ColorScheme.fromSeed(
        seedColor: SakuinColors.darkScheme.primary,
        brightness: Brightness.dark,
      );

      expect(resolved.primary, expectedSeed.primary);
      expect(resolved.surface, expectedSeed.surface);
    });

    test('AppTheme maps tonal surfaces to SakuinThemeColors when useDynamicSurfaces is true', () {
      final dynamicScheme = ColorScheme.fromSeed(
        seedColor: const Color(0xFF2E7D32),
        brightness: Brightness.light,
      );
      final theme = AppTheme.light(
        scheme: dynamicScheme,
        useDynamicSurfaces: true,
      );
      final ext = theme.extension<SakuinThemeColors>()!;

      expect(ext.bgCanvas, dynamicScheme.surface);
      expect(ext.bgSurface, dynamicScheme.surfaceContainerLow);
      expect(ext.bgElevated, dynamicScheme.surfaceContainer);
      expect(ext.bgSubtle, dynamicScheme.surfaceContainerHigh);
      expect(ext.textPrimary, dynamicScheme.onSurface);
      expect(ext.textSecondary, dynamicScheme.onSurfaceVariant);
      expect(ext.accentPrimary, dynamicScheme.primary);
      expect(ext.accentContainer, dynamicScheme.primaryContainer);
    });
  });
}
