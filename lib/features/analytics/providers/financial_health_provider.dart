import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../budget/providers/budget_providers.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../domain/financial_health_model.dart';

final financialHealthProvider = Provider.autoDispose<FinancialHealthModel>((ref) {
  final budgetAsync = ref.watch(primaryBudgetProvider);
  final expenseAsync = ref.watch(currentMonthExpenseProvider);
  final incomeAsync = ref.watch(currentMonthIncomeProvider);

  final budget = budgetAsync.asData?.value;
  final spent = expenseAsync.asData?.value ?? 0.0;
  final income = incomeAsync.asData?.value ?? 0.0;
  final limit = budget?.amount ?? 3000000.0;

  final now = DateTime.now();
  final currentDay = now.day > 0 ? now.day : 1;
  final daysInMonth = DateTime(now.year, now.month + 1, 0).day;

  // 1. Daily Burn Rate
  final dailyBurnRate = currentDay > 0 ? spent / currentDay : 0.0;
  final projectedMonthEndExpense = dailyBurnRate * daysInMonth;
  final remainingBudget = limit - spent;

  // 2. Depletion Date Projection
  DateTime? depletionDate;
  bool isSafe = true;
  double projectedRemaining = (limit - projectedMonthEndExpense);

  if (dailyBurnRate > 0 && remainingBudget > 0) {
    final daysUntilDepleted = remainingBudget / dailyBurnRate;
    final depletionDay = currentDay + daysUntilDepleted.toInt();
    if (depletionDay <= daysInMonth) {
      depletionDate = DateTime(now.year, now.month, depletionDay.clamp(1, daysInMonth));
      isSafe = false;
    }
  } else if (remainingBudget <= 0) {
    depletionDate = now;
    isSafe = false;
  }

  // 3. Score Calculations:
  // Pillar 1: Budget Adherence (0 - 40 pts)
  double budgetScore = 40.0;
  if (limit > 0) {
    final progress = spent / limit;
    final expectedProgress = currentDay / daysInMonth;
    if (progress <= expectedProgress) {
      budgetScore = 40.0;
    } else if (progress < 1.0) {
      // Linear penalty for running ahead of schedule
      final diff = progress - expectedProgress;
      budgetScore = (40.0 - (diff * 50.0)).clamp(10.0, 40.0);
    } else {
      budgetScore = 0.0;
    }
  }

  // Pillar 2: Savings Momentum (0 - 30 pts)
  double savingsScore = 20.0; // Baseline fallback
  if (income > 0) {
    final savingsRatio = (income - spent) / income;
    if (savingsRatio >= 0.20) {
      // Optimal >= 20%
      savingsScore = 30.0;
    } else if (savingsRatio > 0) {
      savingsScore = (savingsRatio / 0.20) * 30.0;
    } else {
      savingsScore = 0.0;
    }
  } else if (spent == 0) {
    savingsScore = 25.0;
  }

  // Pillar 3: Spending Velocity & Burn Stability (0 - 30 pts)
  double velocityScore = 30.0;
  if (projectedMonthEndExpense <= limit) {
    velocityScore = 30.0;
  } else {
    final overageRatio = (projectedMonthEndExpense - limit) / limit;
    velocityScore = (30.0 - (overageRatio * 40.0)).clamp(0.0, 30.0);
  }

  final totalScore = (budgetScore + savingsScore + velocityScore).round().clamp(0, 100);

  HealthGrade grade;
  if (totalScore >= 90) {
    grade = HealthGrade.prime;
  } else if (totalScore >= 75) {
    grade = HealthGrade.healthy;
  } else if (totalScore >= 50) {
    grade = HealthGrade.warning;
  } else {
    grade = HealthGrade.critical;
  }

  return FinancialHealthModel(
    overallScore: totalScore,
    grade: grade,
    budgetScore: budgetScore,
    savingsScore: savingsScore,
    velocityScore: velocityScore,
    dailyBurnRate: dailyBurnRate,
    projectedMonthEndExpense: projectedMonthEndExpense,
    estimatedDepletionDate: depletionDate,
    isSafeUntilMonthEnd: isSafe,
    projectedRemainingBudget: projectedRemaining.clamp(0.0, double.infinity),
  );
});

