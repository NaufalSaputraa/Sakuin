import 'package:flutter_test/flutter_test.dart';
import 'package:sakuin_app/services/notifications/budget_alert_service.dart';

void main() {
  group('evaluateBudgetThreshold', () {
    test('returns null when limit is zero or negative', () {
      expect(evaluateBudgetThreshold(spent: 100000, limit: 0), isNull);
      expect(evaluateBudgetThreshold(spent: 100000, limit: -5000), isNull);
    });

    test('returns null when spent is below 80%', () {
      expect(evaluateBudgetThreshold(spent: 799999, limit: 1000000), isNull);
      expect(evaluateBudgetThreshold(spent: 0, limit: 1000000), isNull);
    });

    test('returns 80 when spent is between 80% and <100%', () {
      expect(evaluateBudgetThreshold(spent: 800000, limit: 1000000), 80);
      expect(evaluateBudgetThreshold(spent: 950000, limit: 1000000), 80);
    });

    test('returns 100 when spent reaches or exceeds 100%', () {
      expect(evaluateBudgetThreshold(spent: 1000000, limit: 1000000), 100);
      expect(evaluateBudgetThreshold(spent: 1250000, limit: 1000000), 100);
    });
  });
}
