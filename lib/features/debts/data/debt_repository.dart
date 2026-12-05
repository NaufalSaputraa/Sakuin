import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../domain/debt_model.dart';
import '../domain/debt_repository_interface.dart';

class DebtRepository implements DebtRepositoryInterface {
  final AppDatabase _db;

  DebtRepository(this._db);

  DebtModel _toModel(DebtEntry entry) {
    return DebtModel(
      id: entry.id,
      personName: entry.personName,
      debtType: DebtType.fromString(entry.debtType),
      totalAmount: entry.totalAmount,
      paidAmount: entry.paidAmount,
      walletId: entry.walletId,
      note: entry.note,
      dueDate: entry.dueDate,
      isSettled: entry.isSettled,
      createdAt: entry.createdAt,
      updatedAt: entry.updatedAt,
    );
  }

  DebtPaymentModel _toPaymentModel(DebtPaymentEntry entry) {
    return DebtPaymentModel(
      id: entry.id,
      debtId: entry.debtId,
      amount: entry.amount,
      walletId: entry.walletId,
      syncedToWallet: entry.syncedToWallet,
      note: entry.note,
      paidAt: entry.paidAt,
    );
  }

  @override
  Stream<List<DebtModel>> watchDebts() {
    return _db.debtDao
        .watchAllDebts()
        .map((list) => list.map(_toModel).toList());
  }

  @override
  Future<List<DebtModel>> getDebts() async {
    final entries = await _db.debtDao.getAllDebts();
    return entries.map(_toModel).toList();
  }

  @override
  Future<DebtModel?> getDebtById(int id) async {
    final entry = await _db.debtDao.getDebtById(id);
    return entry != null ? _toModel(entry) : null;
  }

  @override
  Future<int> createDebt(DebtModel debt) {
    return _db.debtDao.insertDebt(
      DebtsCompanion.insert(
        personName: debt.personName,
        debtType: debt.debtType.toDbString(),
        totalAmount: debt.totalAmount,
        paidAmount: Value(debt.paidAmount),
        walletId: Value(debt.walletId),
        note: Value(debt.note),
        dueDate: Value(debt.dueDate),
        isSettled: Value(debt.isSettled),
        createdAt: Value(debt.createdAt),
        updatedAt: Value(debt.updatedAt),
      ),
    );
  }

  @override
  Future<bool> updateDebt(DebtModel debt) {
    return _db.debtDao.updateDebt(
      DebtEntry(
        id: debt.id,
        personName: debt.personName,
        debtType: debt.debtType.toDbString(),
        totalAmount: debt.totalAmount,
        paidAmount: debt.paidAmount,
        walletId: debt.walletId,
        note: debt.note,
        dueDate: debt.dueDate,
        isSettled: debt.isSettled,
        createdAt: debt.createdAt,
        updatedAt: DateTime.now(),
      ),
    );
  }

  @override
  Future<void> deleteDebt(int id) {
    return _db.debtDao.deleteDebt(id);
  }

  @override
  Stream<List<DebtPaymentModel>> watchPaymentsForDebt(int debtId) {
    return _db.debtDao
        .watchPaymentsForDebt(debtId)
        .map((list) => list.map(_toPaymentModel).toList());
  }

  @override
  Future<int> recordPayment({
    required int debtId,
    required double amount,
    int? walletId,
    bool syncedToWallet = false,
    String? note,
  }) {
    return _db.debtDao.insertPaymentAndUpdateDebt(
      DebtPaymentsCompanion.insert(
        debtId: debtId,
        amount: amount,
        walletId: Value(walletId),
        syncedToWallet: Value(syncedToWallet),
        note: Value(note),
      ),
    );
  }
}
