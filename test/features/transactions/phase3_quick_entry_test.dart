import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakuin_app/core/theme/app_theme.dart';
import 'package:sakuin_app/core/widgets/sakuin_state_views.dart';
import 'package:sakuin_app/features/categories/domain/category_model.dart';
import 'package:sakuin_app/features/categories/providers/category_providers.dart';
import 'package:sakuin_app/features/mutations/domain/pending_mutation_model.dart';
import 'package:sakuin_app/features/mutations/presentation/mutation_inbox_screen.dart';
import 'package:sakuin_app/features/mutations/providers/pending_mutation_providers.dart';
import 'package:sakuin_app/features/transactions/domain/amount_expression_evaluator.dart';
import 'package:sakuin_app/features/transactions/domain/transaction_model.dart';
import 'package:sakuin_app/features/transactions/presentation/quick_entry_sheet.dart';
import 'package:sakuin_app/features/transactions/presentation/widgets/quick_entry_numpad.dart';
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

  group('AmountExpressionEvaluator', () {
    test('evaluates +, -, *, / with precedence and trailing operators', () {
      expect(AmountExpressionEvaluator.evaluate('25000+3000'), 28000);
      expect(AmountExpressionEvaluator.evaluate('50000-12500'), 37500);
      expect(AmountExpressionEvaluator.evaluate('15000*2+5000'), 35000);
      expect(AmountExpressionEvaluator.evaluate('100000/4'), 25000);
      expect(AmountExpressionEvaluator.evaluate('25000+'), 25000);
      expect(AmountExpressionEvaluator.evaluate('10000/0'), isNull);
      expect(AmountExpressionEvaluator.evaluate(''), isNull);
    });

    test('handles 000 shorthand and Indonesian thousand formatting', () {
      var expr = '';
      expr = AmountExpressionEvaluator.appendDigit(expr, '000');
      expect(expr, '');
      expr = AmountExpressionEvaluator.appendDigit(expr, '2');
      expr = AmountExpressionEvaluator.appendDigit(expr, '5');
      expr = AmountExpressionEvaluator.appendDigit(expr, '000');
      expect(expr, '25000');
      expr = AmountExpressionEvaluator.appendOperator(expr, '+');
      expr = AmountExpressionEvaluator.appendDigit(expr, '3');
      expr = AmountExpressionEvaluator.appendDigit(expr, '000');
      expect(AmountExpressionEvaluator.formatDisplay(expr), '25.000 + 3.000');
    });
  });

  group('QuickEntryNumpad', () {
    testWidgets('renders at fixed 276dp height and fires all callbacks',
        (tester) async {
      final events = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light(),
          home: Scaffold(
            body: QuickEntryNumpad(
              onDigit: (d) => events.add('d:$d'),
              onOperator: (op) => events.add('op:$op'),
              onEquals: () => events.add('eq'),
              onBackspace: () => events.add('bs'),
              onClear: () => events.add('clr'),
            ),
          ),
        ),
      );

      final box = tester.getSize(find.byKey(const Key('quick_entry_numpad')));
      expect(box.height, customNumpadHeight);

      await tester.tap(find.text('2'));
      await tester.tap(find.text('000'));
      await tester.tap(find.text('+'));
      await tester.tap(find.text('='));
      await tester.tap(find.byKey(const Key('numpad_backspace')));
      await tester.tap(find.text('C'));

      expect(events, ['d:2', 'd:000', 'op:+', 'eq', 'bs', 'clr']);
    });
  });

  group('QuickEntrySheet', () {
    testWidgets('calculates 25000+3000=28000 in numpad mode and toggles AI mode',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime.now();
      final wallets = [
        WalletModel(
          id: 1,
          name: 'GoPay',
          walletType: 'digital',
          provider: 'gopay',
          balance: 500000,
          createdAt: now,
          updatedAt: now,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('populated_inbox'),
          overrides: [
            allWalletsProvider.overrideWith((ref) => Stream.value(wallets)),
            expenseCategoriesProvider.overrideWith((ref) => Stream.value(<CategoryModel>[])),
            incomeCategoriesProvider.overrideWith((ref) => Stream.value(<CategoryModel>[])),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const Scaffold(
              body: Material(
                child: QuickEntrySheet(startInNumpadMode: true),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      final numpad = find.byKey(const Key('quick_entry_numpad'));
      expect(numpad, findsOneWidget);

      await tester.tap(find.descendant(of: numpad, matching: find.text('2')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('5')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('000')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('+')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('3')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('000')));
      await tester.tap(find.descendant(of: numpad, matching: find.text('=')));
      await tester.pump();

      expect(find.textContaining('28.000'), findsWidgets);

      await tester.tap(find.text('input.mode_ai'));
      await tester.pump();

      expect(find.byKey(const Key('quick_entry_numpad')), findsNothing);
    });
  });

  group('MutationInboxScreen', () {
    testWidgets('shows SakuinEmptyState when empty', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            watchPendingMutationsProvider.overrideWith((ref) => Stream.value([])),
            mutationDetectorProvider.overrideWith(
              () => _NoOpMutationDetectorNotifier(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const MutationInboxScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(SakuinEmptyState), findsOneWidget);
    });

    testWidgets('shows mutation tile with WalletMonogramBadge when populated',
        (tester) async {
      final now = DateTime.now();
      final item = PendingMutationModel(
        id: 1,
        packageName: 'com.gojek.app',
        sourceTitle: 'GoPay',
        rawText: 'Pembayaran Rp 28.000 di Kopi Kenangan berhasil',
        parsedTitle: 'Kopi Kenangan',
        parsedAmount: 28000,
        parsedType: TransactionType.expense,
        parsedWalletProvider: 'gopay',
        status: 'pending',
        receivedAt: now,
        createdAt: now,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            watchPendingMutationsProvider.overrideWith((ref) => Stream.value([item])),
            mutationDetectorProvider.overrideWith(
              () => _NoOpMutationDetectorNotifier(),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
            home: const MutationInboxScreen(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('GP'), findsOneWidget);
      expect(find.text('Kopi Kenangan'), findsOneWidget);
      expect(find.textContaining('28.000'), findsWidgets);
    });
  });
}
