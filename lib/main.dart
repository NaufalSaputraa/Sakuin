import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:easy_localization/easy_localization.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'core/routing/app_router.dart';
import 'features/security/presentation/pin_lock_screen.dart';
import 'features/security/providers/app_lock_provider.dart';
import 'features/share/providers/share_import_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('en'),
        Locale('id'),
      ],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: const Locale('en'),
      child: const ProviderScope(
        child: SakuinApp(),
      ),
    ),
  );
}

class SakuinApp extends ConsumerStatefulWidget {
  const SakuinApp({super.key});

  @override
  ConsumerState<SakuinApp> createState() => _SakuinAppState();
}

class _SakuinAppState extends ConsumerState<SakuinApp>
    with WidgetsBindingObserver {
  DateTime? _pausedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Share Import (cold start): pick up text shared from banking /
    // e-wallet apps when Sakuin was launched via a SHARE intent. This also
    // subscribes the warm-start stream for the whole session; the native
    // intent is reset right after it has been handled.
    ref.read(shareImportProvider.notifier).init();
    ref.read(appLockProvider.notifier).init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _pausedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final pausedAt = _pausedAt;
      _pausedAt = null;
      if (pausedAt != null &&
          DateTime.now().difference(pausedAt).inSeconds >= 5) {
        ref.read(appLockProvider.notifier).lock();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accentState = ref.watch(accentColorProvider);
    final dynamicState = ref.watch(dynamicWallpaperProvider);
    final themeModeState = ref.watch(themeModeProvider);
    final lockState = ref.watch(appLockProvider);

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightScheme = resolveMaterial3ColorScheme(
          brightness: Brightness.light,
          accentState: accentState,
          dynamicState: dynamicState,
          platformDynamicScheme: lightDynamic,
        );
        final darkScheme = resolveMaterial3ColorScheme(
          brightness: Brightness.dark,
          accentState: accentState,
          dynamicState: dynamicState,
          platformDynamicScheme: darkDynamic,
        );

        return MaterialApp.router(
          title: 'Sakuin',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(
            scheme: lightScheme,
            useDynamicSurfaces: dynamicState.enabled,
          ),
          darkTheme: AppTheme.dark(
            scheme: darkScheme,
            useDynamicSurfaces: dynamicState.enabled,
          ),
          themeMode: themeModeState.mode,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          routerConfig: appRouter,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final overlayStyle = (isDark
                    ? SystemUiOverlayStyle.light
                    : SystemUiOverlayStyle.dark)
                .copyWith(statusBarColor: Colors.transparent);

            final content = (lockState.isEnabled && lockState.isLocked)
                ? Stack(
                    children: [
                      ?child,
                      const Positioned.fill(
                        child: PinLockScreen(mode: PinLockMode.unlock),
                      ),
                    ],
                  )
                : (child ?? const SizedBox.shrink());

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: content,
            );
          },
        );
      },
    );
  }
}
