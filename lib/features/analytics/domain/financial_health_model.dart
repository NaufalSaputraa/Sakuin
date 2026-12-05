import 'package:flutter/material.dart';

enum HealthGrade {
  prime,     // 90 - 100
  healthy,   // 75 - 89
  warning,   // 50 - 74
  critical,  // < 50
}

class FinancialHealthModel {
  final int overallScore; // 0 - 100
  final HealthGrade grade;
  final double budgetScore; // 0 - 40
  final double savingsScore; // 0 - 30
  final double velocityScore; // 0 - 30
  final double dailyBurnRate;
  final double projectedMonthEndExpense;
  final DateTime? estimatedDepletionDate;
  final bool isSafeUntilMonthEnd;
  final double projectedRemainingBudget;

  const FinancialHealthModel({
    required this.overallScore,
    required this.grade,
    required this.budgetScore,
    required this.savingsScore,
    required this.velocityScore,
    required this.dailyBurnRate,
    required this.projectedMonthEndExpense,
    this.estimatedDepletionDate,
    required this.isSafeUntilMonthEnd,
    required this.projectedRemainingBudget,
  });

  Color getGradeColor(bool isDark) {
    switch (grade) {
      case HealthGrade.prime:
        return const Color(0xFF2ECC71); // Emerald
      case HealthGrade.healthy:
        return isDark ? const Color(0xFF8B7CF7) : const Color(0xFF6B5CE7); // Violet
      case HealthGrade.warning:
        return const Color(0xFFF39C12); // Amber
      case HealthGrade.critical:
        return const Color(0xFFE74C3C); // Crimson
    }
  }

  String get gradeLabelKey {
    switch (grade) {
      case HealthGrade.prime:
        return 'health_score.status_prime';
      case HealthGrade.healthy:
        return 'health_score.status_healthy';
      case HealthGrade.warning:
        return 'health_score.status_warning';
      case HealthGrade.critical:
        return 'health_score.status_critical';
    }
  }

  String get descriptionKey {
    switch (grade) {
      case HealthGrade.prime:
        return 'health_score.desc_prime';
      case HealthGrade.healthy:
        return 'health_score.desc_healthy';
      case HealthGrade.warning:
        return 'health_score.desc_warning';
      case HealthGrade.critical:
        return 'health_score.desc_critical';
    }
  }
}

