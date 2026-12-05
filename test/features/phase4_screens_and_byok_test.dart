import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakuin_app/core/theme/app_theme.dart';
import 'package:sakuin_app/core/widgets/sakuin_glass_container.dart';
import 'package:sakuin_app/core/widgets/sakuin_index_notch.dart';
import 'package:sakuin_app/features/onboarding/presentation/onboarding_screen.dart';
import 'package:sakuin_app/features/security/presentation/pin_lock_screen.dart';
import 'package:sakuin_app/features/settings/domain/ai_provider_config.dart';
import 'package:sakuin_app/features/settings/presentation/ai_byok_config_screen.dart';
import 'package:sakuin_app/features/settings/providers/ai_config_provider.dart';
import 'package:sakuin_app/features/wallets/domain/wallet_model.dart';
import 'package:sakuin_app/features/wallets/presentation/wallets_screen.dart';
import 'package:sakuin_app/features/wallets/providers/wallet_providers.dart';
import 'package:sakuin_app/services/llm/byok_chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeByokChatService extends ByokChatService {
  final Map<ByokProvider, String> _keys = {};

  @override
  Future<void> saveApiKey(ByokProvider provider, String apiKey) async {
    _keys[provider] = apiKey.trim();
  }

  @override
  Future<String?> readApiKey(ByokProvider provider) async {
    return _keys[provider];
  }

  @override
  Future<void> deleteApiKey(ByokProvider provider) async {
    _keys.remove(provider);
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ByokModelCatalog & AiConfigNotifier', () {
    test('exposes verified Dec 2026 models and Gemma 4 local options', () {
      final geminiIds = ByokModelCatalog.defaultModelsFor(ByokProvider.gemini)
          .map((m) => m.id)
          .toList();
      final openaiIds = ByokModelCatalog.defaultModelsFor(ByokProvider.openai)
          .map((m) => m.id)
          .toList();
      final claudeIds = ByokModelCatalog.defaultModelsFor(ByokProvider.claude)
          .map((m) => m.id)
          .toList();

      expect(
        geminiIds,
        containsAll([
          'gemini-3.8-flash',
          'gemini-3.5-flash-lite',
          'gemini-4-argon',
          'gemini-4-neon',
        ]),
      );
      expect(
        openaiIds,
        containsAll(['gpt-6.2-sol', 'gpt-6-luna', 'gpt-6.2-astra']),
      );
      expect(
        claudeIds,
        containsAll(['claude-sonnet-5-5', 'claude-haiku-5-5', 'claude-opus-5-5']),
      );
      expect(
        ByokModelCatalog.localModels.map((m) => m.id),
        containsAll(['gemma-4-e2b', 'gemma-4-e4b']),
      );
    });

    test('switches engine mode and auto-selects provider recommended model',
        () async {
      final fakeService = _FakeByokChatService();
      final container = ProviderContainer(
        overrides: [
          byokChatServiceProvider.overrideWithValue(fakeService),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(aiConfigProvider.notifier);
      await notifier.setEngineMode(AiEngineMode.byok);
      expect(container.read(aiConfigProvider).engineMode, AiEngineMode.byok);

      await notifier.setProvider(ByokProvider.claude);
      final cfg = container.read(aiConfigProvider);
      expect(cfg.provider, ByokProvider.claude);
      expect(cfg.selectedModelId, 'claude-sonnet-5-5');
    });
  });

  group('AiByokConfigScreen', () {
    testWidgets('toggles to BYOK Cloud and displays selectable Dec 2026 models',
        (tester) async {
      final fakeService = _FakeByokChatService();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            byokChatServiceProvider.overrideWithValue(fakeService),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const AiByokConfigScreen(),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('ai_engine_mode_toggle')), findsOneWidget);

      await tester.tap(find.text('ai_config.mode_byok'));
      await tester.pump();

      expect(find.text('Gemini 3.8 Flash'), findsOneWidget);
      expect(find.text('Google Gemini'), findsOneWidget);
      expect(find.text('Anthropic Claude'), findsOneWidget);

      await tester.tap(find.text('Anthropic Claude'));
      await tester.pump();
      expect(find.text('Claude Sonnet 5.5'), findsOneWidget);
    });
  });

  group('PinLockScreen', () {
    testWidgets('renders Selective Liquid Glass circular keypad buttons',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const PinLockScreen(mode: PinLockMode.setup),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SakuinGlassContainer), findsNWidgets(10));
    });
  });

  group('WalletsScreen', () {
    testWidgets('renders SakuinIndexNotch, collapsible headers, and monograms',
        (tester) async {
      final now = DateTime.now();
      final physical = WalletModel(
        id: 1,
        name: 'Kas Fisik',
        walletType: 'physical',
        balance: 1500000,
        createdAt: now,
        updatedAt: now,
      );
      final digitalRoot = WalletModel(
        id: 2,
        name: 'Dompet Digital',
        walletType: 'digital',
        balance: 3500000,
        createdAt: now,
        updatedAt: now,
      );
      final gopay = WalletModel(
        id: 3,
        name: 'GoPay',
        walletType: 'digital',
        parentId: 2,
        provider: 'gopay',
        balance: 2000000,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            totalBalanceProvider.overrideWith((ref) => Stream.value(5000000.0)),
            physicalWalletProvider.overrideWith((ref) => Stream.value(physical)),
            digitalRootWalletProvider
                .overrideWith((ref) => Stream.value(digitalRoot)),
            digitalSubWalletsProvider
                .overrideWith((ref) => Stream.value([gopay])),
            allWalletsProvider.overrideWith(
              (ref) => Stream.value([physical, digitalRoot, gopay]),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const WalletsScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SakuinIndexNotch), findsOneWidget);
      expect(find.text('KF'), findsOneWidget);
      expect(find.text('GP'), findsOneWidget);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('supports adding a custom wallet in Step 2', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const OnboardingScreen(),
          ),
        ),
      );
      await tester.pump();

      // Advance from Step 1 to Step 2
      await tester.tap(find.text('onboarding.btn_next'));
      await tester.pumpAndSettle();

      final addCustomBtn =
          find.byKey(const Key('onboarding_add_custom_wallet_btn'));
      expect(addCustomBtn, findsOneWidget);

      await tester.ensureVisible(addCustomBtn);
      await tester.tap(addCustomBtn);
      await tester.pumpAndSettle();

      await tester.enterText(
        find
            .descendant(
              of: find.byType(AlertDialog),
              matching: find.byType(TextField),
            )
            .first,
        'SeaBank Tabungan',
      );
      await tester.tap(find.text('common.save'));
      await tester.pumpAndSettle();

      expect(find.text('SeaBank Tabungan'), findsOneWidget);
    });
  });
}
