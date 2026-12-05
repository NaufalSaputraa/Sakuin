import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/utils/currency_formatter.dart';
import 'notification_service.dart';

/// Pure threshold evaluator: returns `100`, `80`, or `null`.
int? evaluateBudgetThreshold({
  required double spent,
  required double limit,
}) {
  if (limit <= 0 || spent <= 0) return null;
  final ratio = spent / limit;
  if (ratio >= 1.0) return 100;
  if (ratio >= 0.8) return 80;
  return null;
}

final budgetAlertServiceProvider = Provider<BudgetAlertService>((ref) {
  final db = ref.watch(databaseProvider);
  final notifications = ref.watch(notificationServiceProvider);
  return BudgetAlertService(db: db, notifications: notifications);
});

class BudgetAlertService {
  final AppDatabase db;
  final NotificationService notifications;

  BudgetAlertService({
    required this.db,
    required this.notifications,
  });

  Future<void> checkAndNotify({
    int? categoryId,
    String localeCode = 'id',
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool(AppConstants.budgetAlertsKey) ?? true;
      if (!enabled) return;

      final now = DateTime.now();
      final startOfMonth = DateTime(now.year, now.month, 1);
      final endOfMonth = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
      final activeBudgets = await db.budgetDao.watchActiveBudgets().first;
      final monthTxs = await db.transactionDao.getByDateRange(startOfMonth, endOfMonth);
      final monthExpenses =
          monthTxs.where((t) => t.transactionType == 'expense').toList();

      final totalMonthSpent = monthExpenses.fold<double>(
        0.0,
        (sum, t) => sum + (t.amountBase > 0 ? t.amountBase : t.amount),
      );

      final isEn = localeCode == 'en';

      // 1. Check global monthly budget
      for (final b in activeBudgets.where((b) => b.categoryId == null)) {
        final threshold = evaluateBudgetThreshold(
          spent: totalMonthSpent,
          limit: b.amount,
        );
        if (threshold != null) {
          await _dispatchOnce(
            prefs: prefs,
            year: now.year,
            month: now.month,
            budgetId: b.id,
            threshold: threshold,
            title: isEn
                ? (threshold == 100
                    ? 'Monthly Budget Exceeded!'
                    : 'Monthly Budget at 80%')
                : (threshold == 100
                    ? 'Anggaran Bulanan Terlampaui!'
                    : 'Anggaran Bulanan Mencapai 80%'),
            body: isEn
                ? 'Spent ${RupiahFormatter.format(totalMonthSpent)} of ${RupiahFormatter.format(b.amount)}.'
                : 'Terpakai ${RupiahFormatter.format(totalMonthSpent)} dari batas ${RupiahFormatter.format(b.amount)}.',
          );
        }
      }

      // 2. Check category-specific budget if applicable
      if (categoryId != null) {
        final catBudgets =
            activeBudgets.where((b) => b.categoryId == categoryId);
        if (catBudgets.isNotEmpty) {
          final catSpent = monthExpenses
              .where((t) => t.categoryId == categoryId)
              .fold<double>(
                0.0,
                (sum, t) => sum + (t.amountBase > 0 ? t.amountBase : t.amount),
              );
          for (final b in catBudgets) {
            final threshold = evaluateBudgetThreshold(
              spent: catSpent,
              limit: b.amount,
            );
            if (threshold != null) {
              await _dispatchOnce(
                prefs: prefs,
                year: now.year,
                month: now.month,
                budgetId: b.id,
                threshold: threshold,
                title: isEn
                    ? '${b.name} Budget ${threshold == 100 ? "Exceeded!" : "at 80%"}'
                    : 'Anggaran ${b.name} ${threshold == 100 ? "Terlampaui!" : "Mencapai 80%"}',
                body: isEn
                    ? 'Spent ${RupiahFormatter.format(catSpent)} of ${RupiahFormatter.format(b.amount)}.'
                    : 'Terpakai ${RupiahFormatter.format(catSpent)} dari ${RupiahFormatter.format(b.amount)}.',
              );
            }
          }
        }
      }
    } catch (e) {
      debugPrint('[BudgetAlertService] checkAndNotify error: $e');
    }
  }

  Future<void> _dispatchOnce({
    required SharedPreferences prefs,
    required int year,
    required int month,
    required int budgetId,
    required int threshold,
    required String title,
    required String body,
  }) async {
    final key = 'budget_alert_${year}_${month}_${budgetId}_$threshold';
    if (prefs.getBool(key) ?? false) return;

    await notifications.showBudgetAlertNotification(
      id: 70000 + budgetId * 10 + (threshold == 100 ? 1 : 0),
      title: title,
      body: body,
    );
    await prefs.setBool(key, true);
  }
}
