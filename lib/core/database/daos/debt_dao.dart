import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'debt_dao.g.dart';

@DriftAccessor(tables: [Debts, DebtPayments])
class DebtDao extends DatabaseAccessor<AppDatabase> with _$DebtDaoMixin {
  DebtDao(super.db);

  Stream<List<DebtEntry>> watchAllDebts() {
    return (select(debts)
          ..orderBy([
            (d) => OrderingTerm(expression: d.isSettled, mode: OrderingMode.asc),
            (d) => OrderingTerm(expression: d.dueDate, mode: OrderingMode.asc),
            (d) => OrderingTerm(expression: d.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<List<DebtEntry>> getAllDebts() {
    return (select(debts)
          ..orderBy([
            (d) => OrderingTerm(expression: d.isSettled, mode: OrderingMode.asc),
            (d) => OrderingTerm(expression: d.dueDate, mode: OrderingMode.asc),
            (d) => OrderingTerm(expression: d.createdAt, mode: OrderingMode.desc),
          ]))
        .get();
  }

  Future<DebtEntry?> getDebtById(int id) {
    return (select(debts)..where((d) => d.id.equals(id))).getSingleOrNull();
  }

  Future<int> insertDebt(DebtsCompanion companion) {
    return into(debts).insert(companion);
  }

  Future<bool> updateDebt(DebtEntry entry) {
    return update(debts).replace(entry);
  }

  Future<int> deleteDebt(int id) {
    return (delete(debts)..where((d) => d.id.equals(id))).go();
  }

  Stream<List<DebtPaymentEntry>> watchPaymentsForDebt(int debtId) {
    return (select(debtPayments)
          ..where((p) => p.debtId.equals(debtId))
          ..orderBy([
            (p) => OrderingTerm(expression: p.paidAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Future<int> insertPaymentAndUpdateDebt(DebtPaymentsCompanion payment) {
    return db.transaction(() async {
      final paymentId = await into(debtPayments).insert(payment);
      final debtId = payment.debtId.value;
      final debt = await getDebtById(debtId);
      if (debt != null) {
        final newPaid = (debt.paidAmount + payment.amount.value)
            .clamp(0.0, debt.totalAmount);
        final settled = newPaid >= debt.totalAmount;
        await (update(debts)..where((d) => d.id.equals(debtId))).write(
          DebtsCompanion(
            paidAmount: Value(newPaid),
            isSettled: Value(settled),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      return paymentId;
    });
  }
}
