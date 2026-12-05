import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../data/budget_repository.dart';
import '../domain/budget_model.dart';
import '../domain/budget_repository_interface.dart';
import '../../transactions/providers/transaction_providers.dart';

final budgetRepositoryProvider = Provider<BudgetRepositoryInterface>((ref) {
  final db = ref.watch(databaseProvider);
  return BudgetRepository(db);
});

final activeBudgetsProvider = StreamProvider.autoDispose<List<BudgetModel>>((ref) {
  final repo = ref.watch(budgetRepositoryProvider);
  return repo.watchActiveBudgets();
});

/// Primary global budget (limit with no categoryId assigned).
final primaryBudgetProvider = StreamProvider.autoDispose<BudgetModel?>((ref) {
  final budgetsAsync = ref.watch(activeBudgetsProvider);
  return budgetsAsync.when(
    data: (list) {
      final global = list.firstWhere(
        (b) => b.categoryId == null,
        orElse: () => list.isNotEmpty ? list.first : BudgetModel(
          id: -1,
          name: '',
          budgetType: BudgetType.limit,
          amount: 3000000,
          period: 'monthly',
          startDate: DateTime.now(),
          endDate: DateTime.now(),
          isActive: false,
          createdAt: DateTime.now(),
        ),
      );
      return Stream.value(global.id != -1 ? global : null);
    },
    loading: () => Stream.value(null),
    error: (_, _) => Stream.value(null),
  );
});

/// Map of categoryId -> BudgetModel for category-specific envelope limits.
final categoryBudgetsMapProvider = Provider.autoDispose<Map<int, BudgetModel>>((ref) {
  final budgets = ref.watch(activeBudgetsProvider).asData?.value ?? [];
  final map = <int, BudgetModel>{};
  for (final b in budgets) {
    if (b.categoryId != null && b.isActive) {
      map[b.categoryId!] = b;
    }
  }
  return map;
});

/// Computes current month spending aggregated per category ID.
final currentMonthCategorySpendingProvider = Provider.autoDispose<Map<int, double>>((ref) {
  final transactions = ref.watch(allTransactionsProvider).asData?.value ?? [];
  final now = DateTime.now();
  final startOfMonth = DateTime(now.year, now.month, 1);
  final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);

  final spending = <int, double>{};
  for (final tx in transactions) {
    if (tx.isExpense &&
        tx.categoryId != null &&
        tx.transactionDate.isAfter(startOfMonth.subtract(const Duration(seconds: 1))) &&
        tx.transactionDate.isBefore(endOfMonth.add(const Duration(seconds: 1)))) {
      spending[tx.categoryId!] = (spending[tx.categoryId!] ?? 0.0) + tx.amount;
    }
  }
  return spending;
});
