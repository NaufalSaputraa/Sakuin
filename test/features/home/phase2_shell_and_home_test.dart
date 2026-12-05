import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakuin_app/core/providers/navigation_providers.dart';
import 'package:sakuin_app/core/providers/privacy_provider.dart';
import 'package:sakuin_app/core/theme/app_theme.dart';
import 'package:sakuin_app/core/widgets/sakuin_glass_container.dart';
import 'package:sakuin_app/core/widgets/sakuin_index_notch.dart';
import 'package:sakuin_app/features/budget/domain/budget_model.dart';
import 'package:sakuin_app/features/budget/providers/budget_providers.dart';
import 'package:sakuin_app/features/home/presentation/widgets/balance_hero_card.dart';
import 'package:sakuin_app/features/home/presentation/widgets/budget_progress_widget.dart';
import 'package:sakuin_app/features/home/presentation/widgets/main_scaffold.dart';
import 'package:sakuin_app/features/home/presentation/widgets/smart_input_bar.dart';
import 'package:sakuin_app/features/transactions/providers/transaction_providers.dart';
import 'package:sakuin_app/features/wallets/domain/wallet_model.dart';
import 'package:sakuin_app/features/wallets/providers/wallet_providers.dart';
import 'package:sakuin_app/services/notifications/mutation_notification_listener_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoOpMutationDetectorNotifier extends MutationDetectorNotifier {
  @override
  Future<void> init() async {}
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SmartInputBar (Smart Capture Capsule)', () {
    testWidgets('renders inside SakuinGlassContainer and fires all 4 callbacks',
        (tester) async {
      var tapped = false;
      var cameraTapped = false;
      var micTapped = false;
      var numpadTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: SmartInputBar(
              onTap: () => tapped = true,
              onCameraTap: () => cameraTapped = true,
              onMicTap: () => micTapped = true,
              onNumpadTap: () => numpadTapped = true,
            ),
          ),
        ),
      );

      expect(find.byKey(const Key('smart_capture_capsule')), findsOneWidget);
      expect(find.byType(SakuinGlassContainer), findsOneWidget);

      await tester.tap(find.text('input.placeholder'));
      await tester.tap(find.byIcon(Icons.document_scanner_outlined));
      await tester.tap(find.byIcon(Icons.mic_none_rounded));
      await tester.tap(find.byKey(const Key('smart_capture_numpad_btn')));

      expect(tapped, isTrue);
      expect(cameraTapped, isTrue);
      expect(micTapped, isTrue);
      expect(numpadTapped, isTrue);
    });
  });

  group('BudgetProgressWidget', () {
    testWidgets('renders Today Pace Marker and masks values in privacy mode',
        (tester) async {
      final now = DateTime.now();
      final testBudget = BudgetModel(
        id: 1,
        name: 'Anggaran Bulanan',
        budgetType: BudgetType.limit,
        amount: 3000000,
        period: 'monthly',
        startDate: DateTime(now.year, now.month, 1),
        endDate: DateTime(now.year, now.month + 1, 0),
        createdAt: now,
      );

      final container = ProviderContainer(
        overrides: [
          primaryBudgetProvider.overrideWith((ref) => Stream.value(testBudget)),
          currentMonthExpenseProvider.overrideWith((ref) => Stream.value(1500000.0)),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: BudgetProgressWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('budget_today_pace_marker')), findsOneWidget);
      expect(find.text('Anggaran Bulanan'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);

      await container.read(hideBalanceProvider.notifier).setHidden(true);
      await tester.pump();
      expect(find.text('••••••••'), findsOneWidget);
    });
  });

  group('BalanceHeroCard', () {
    testWidgets('renders SakuinIndexNotch and toggles privacy masking',
        (tester) async {
      final now = DateTime.now();
      final physicalWallet = WalletModel(
        id: 1,
        name: 'Kas Fisik',
        walletType: 'physical',
        balance: 1800000,
        createdAt: now,
        updatedAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            totalBalanceProvider.overrideWith((ref) => Stream.value(10000000.0)),
            physicalWalletProvider.overrideWith((ref) => Stream.value(physicalWallet)),
            currentMonthIncomeProvider.overrideWith((ref) => Stream.value(8400000.0)),
            currentMonthExpenseProvider.overrideWith((ref) => Stream.value(3120000.0)),
          ],
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp(
              theme: AppTheme.light(),
              home: const Scaffold(
                body: BalanceHeroCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(SakuinIndexNotch), findsOneWidget);
      expect(find.text('••••'), findsNothing);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(find.text('••••••••'), findsOneWidget);
      expect(find.text('home.income: ••••'), findsOneWidget);
      expect(find.text('home.expense: ••••'), findsOneWidget);
    });
  });

  group('MainScaffold (Floating 4-Tab Nav Dock)', () {
    testWidgets('renders 4-tab dock, hides on keyboard, and fires tabRetapProvider',
        (tester) async {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          ShellRoute(
            builder: (context, state, child) => MainScaffold(child: child),
            routes: [
              GoRoute(
                path: '/',
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: Center(child: Text('HomeBody')),
                ),
              ),
              GoRoute(
                path: '/transactions',
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: Center(child: Text('TxBody')),
                ),
              ),
              GoRoute(
                path: '/analytics',
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: Center(child: Text('AnalyticsBody')),
                ),
              ),
              GoRoute(
                path: '/chat',
                pageBuilder: (_, _) => const NoTransitionPage(
                  child: Center(child: Text('ChatBody')),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);

      final container = ProviderContainer(
        overrides: [
          mutationDetectorProvider.overrideWith(
            () => _NoOpMutationDetectorNotifier(),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.byKey(const Key('floating_nav_dock')), findsOneWidget);
      expect(container.read(tabRetapProvider).tick, 0);

      // Re-tapping active Home tab increments tabRetapProvider
      await tester.tap(find.byIcon(Icons.home_rounded));
      await tester.pump();
      expect(container.read(tabRetapProvider).tabIndex, 0);
      expect(container.read(tabRetapProvider).tick, 1);

      // Keyboard open hides floating nav dock
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MediaQuery(
            data: const MediaQueryData(
              disableAnimations: true,
              viewInsets: EdgeInsets.only(bottom: 300),
            ),
            child: MaterialApp.router(
              theme: AppTheme.light(),
              routerConfig: router,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('floating_nav_dock')), findsNothing);
    });
  });
}
