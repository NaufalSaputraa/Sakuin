import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/result.dart';
import '../../../services/notifications/budget_alert_service.dart';
import '../data/transaction_repository.dart';
import '../domain/transaction_model.dart';
import '../domain/transaction_repository_interface.dart';
import '../../budget/domain/budget_period.dart';
import '../../budget/providers/budget_providers.dart';
import '../../categories/providers/category_providers.dart';
import '../../wallets/providers/wallet_providers.dart';

final transactionRepositoryProvider = Provider<TransactionRepositoryInterface>((ref) {
  final db = ref.watch(databaseProvider);
  return TransactionRepository(db);
});

/// Exposes update/delete mutations for transactions and invalidates the
/// dependent streams (recent list, monthly totals, heatmap) so the UI refreshes.
final transactionActionsProvider = NotifierProvider<TransactionActionsNotifier, void>(() {
  return TransactionActionsNotifier();
});

class TransactionActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<Result<int, AppError>> deleteTransaction(int id) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.deleteTransaction(id);
    if (result.isSuccess) _invalidateDependent();
    return result;
  }

  Future<Result<int, AppError>> updateTransaction({
    required int id,
    required int walletId,
    int? categoryId,
    required double amount,
    required TransactionType transactionType,
    required String title,
    String? description,
    String? merchant,
    int? transferToWalletId,
    DateTime? transactionDate,
    String currency = 'IDR',
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.updateTransaction(
      id: id,
      walletId: walletId,
      categoryId: categoryId,
      amount: amount,
      transactionType: transactionType,
      title: title,
      description: description,
      merchant: merchant,
      transferToWalletId: transferToWalletId,
      transactionDate: transactionDate,
      currency: currency,
    );
    if (result.isSuccess) {
      _invalidateDependent();
      if (transactionType == TransactionType.expense) {
        unawaited(
          ref
              .read(budgetAlertServiceProvider)
              .checkAndNotify(categoryId: categoryId),
        );
      }
    }
    return result;
  }

  Future<Result<int, AppError>> createTransaction({
    required int walletId,
    int? categoryId,
    required double amount,
    required TransactionType transactionType,
    required String title,
    String? description,
    String? merchant,
    String sourceInput = 'manual',
    String? rawInput,
    int? transferToWalletId,
    DateTime? transactionDate,
    String currency = 'IDR',
  }) async {
    final repo = ref.read(transactionRepositoryProvider);
    final result = await repo.createTransaction(
      walletId: walletId,
      categoryId: categoryId,
      amount: amount,
      transactionType: transactionType,
      title: title,
      description: description,
      merchant: merchant,
      sourceInput: sourceInput,
      rawInput: rawInput,
      transferToWalletId: transferToWalletId,
      transactionDate: transactionDate,
      currency: currency,
    );
    if (result.isSuccess) {
      _invalidateDependent();
      if (transactionType == TransactionType.expense) {
        unawaited(
          ref
              .read(budgetAlertServiceProvider)
              .checkAndNotify(categoryId: categoryId),
        );
      }
    }
    return result;
  }

  void _invalidateDependent() {
    ref.invalidate(recentTransactionsProvider);
    ref.invalidate(allTransactionsProvider);
    ref.invalidate(currentMonthIncomeProvider);
    ref.invalidate(currentMonthExpenseProvider);
    ref.invalidate(heatmapTransactionsProvider);
    ref.invalidate(allWalletsProvider);
    ref.invalidate(totalBalanceProvider);
  }
}

/// Stream of all transactions across all dates for analytics and full-history reports.
final allTransactionsProvider = StreamProvider.autoDispose<List<TransactionModel>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final categoriesAsync = ref.watch(allCategoriesProvider);
  final walletsAsync = ref.watch(allWalletsProvider);

  // Broad range covering all recorded transactions
  final startDate = DateTime(2020, 1, 1);
  final endDate = DateTime(2035, 12, 31);

  return repo.watchByDateRange(startDate, endDate).map((transactions) {
    final categories = categoriesAsync.asData?.value ?? [];
    final wallets = walletsAsync.asData?.value ?? [];

    final categoryMap = {for (final c in categories) c.id: c};
    final walletMap = {for (final w in wallets) w.id: w};

    return transactions.map((tx) {
      final category = tx.categoryId != null ? categoryMap[tx.categoryId] : null;
      final wallet = walletMap[tx.walletId];

      return TransactionModel(
        id: tx.id,
        walletId: tx.walletId,
        categoryId: tx.categoryId,
        amount: tx.amount,
        transactionType: tx.transactionType,
        title: tx.title,
        description: tx.description,
        merchant: tx.merchant,
        sourceInput: tx.sourceInput,
        rawInput: tx.rawInput,
        transferToWalletId: tx.transferToWalletId,
        transactionDate: tx.transactionDate,
        createdAt: tx.createdAt,
        updatedAt: tx.updatedAt,
        walletName: wallet?.name,
        categoryName: category?.name,
        categoryIcon: category?.icon,
        categoryColor: category?.color,
      );
    }).toList();
  });
});

final recentTransactionsProvider = StreamProvider.autoDispose<List<TransactionModel>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final categoriesAsync = ref.watch(allCategoriesProvider);
  final walletsAsync = ref.watch(allWalletsProvider);

  return repo.watchRecent(limit: 20).map((transactions) {
    final categories = categoriesAsync.asData?.value ?? [];
    final wallets = walletsAsync.asData?.value ?? [];

    final categoryMap = {for (final c in categories) c.id: c};
    final walletMap = {for (final w in wallets) w.id: w};

    return transactions.map((tx) {
      final category = tx.categoryId != null ? categoryMap[tx.categoryId] : null;
      final wallet = walletMap[tx.walletId];

      return TransactionModel(
        id: tx.id,
        walletId: tx.walletId,
        categoryId: tx.categoryId,
        amount: tx.amount,
        transactionType: tx.transactionType,
        title: tx.title,
        description: tx.description,
        merchant: tx.merchant,
        sourceInput: tx.sourceInput,
        rawInput: tx.rawInput,
        transferToWalletId: tx.transferToWalletId,
        transactionDate: tx.transactionDate,
        createdAt: tx.createdAt,
        updatedAt: tx.updatedAt,
        walletName: wallet?.name,
        categoryName: category?.name,
        categoryIcon: category?.icon,
        categoryColor: category?.color,
      );
    }).toList();
  });
});

final currentMonthIncomeProvider = StreamProvider.autoDispose<double>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchTotalIncomeForMonth(DateTime.now());
});

final currentMonthExpenseProvider = StreamProvider.autoDispose<double>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  return repo.watchTotalExpenseForMonth(DateTime.now());
});

/// Stream of transactions for the last 52 weeks (364 days) for heatmap visualization.
final heatmapTransactionsProvider = StreamProvider.autoDispose<List<TransactionModel>>((ref) {
  final repo = ref.watch(transactionRepositoryProvider);
  final categoriesAsync = ref.watch(allCategoriesProvider);
  final walletsAsync = ref.watch(allWalletsProvider);

  final now = DateTime.now();
  final startDate = now.subtract(const Duration(days: 364)); // 52 weeks

  return repo.watchByDateRange(startDate, now).map((transactions) {
    final categories = categoriesAsync.asData?.value ?? [];
    final wallets = walletsAsync.asData?.value ?? [];

    final categoryMap = {for (final c in categories) c.id: c};
    final walletMap = {for (final w in wallets) w.id: w};

    return transactions.map((tx) {
      final category = tx.categoryId != null ? categoryMap[tx.categoryId] : null;
      final wallet = walletMap[tx.walletId];

      return TransactionModel(
        id: tx.id,
        walletId: tx.walletId,
        categoryId: tx.categoryId,
        amount: tx.amount,
        transactionType: tx.transactionType,
        title: tx.title,
        description: tx.description,
        merchant: tx.merchant,
        sourceInput: tx.sourceInput,
        rawInput: tx.rawInput,
        transferToWalletId: tx.transferToWalletId,
        transactionDate: tx.transactionDate,
        createdAt: tx.createdAt,
        updatedAt: tx.updatedAt,
        walletName: wallet?.name,
        categoryName: category?.name,
        categoryIcon: category?.icon,
        categoryColor: category?.color,
      );
    }).toList();
  });
});

/// Total expense within the active budget period (or current month when no
/// budget is set). Period-aware: aligns to the budget's [BudgetModel.startDate]
/// and [BudgetModel.period] so weekly/daily budgets forecast correctly instead
/// of always using the calendar month.
final periodExpenseProvider = StreamProvider.autoDispose<double>((ref) {
  final budgetAsync = ref.watch(primaryBudgetProvider);
  final bounds = computePeriodBounds(budgetAsync.value);
  final repo = ref.watch(transactionRepositoryProvider);

  return repo.watchByDateRange(bounds.start, DateTime.now()).map((list) {
    return list
        .where((t) => t.isExpense)
        .fold(0.0, (sum, t) => sum + t.amount);
  });
});
