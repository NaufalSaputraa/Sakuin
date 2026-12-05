import 'debt_model.dart';

abstract class DebtRepositoryInterface {
  Stream<List<DebtModel>> watchDebts();
  Future<List<DebtModel>> getDebts();
  Future<DebtModel?> getDebtById(int id);
  Future<int> createDebt(DebtModel debt);
  Future<bool> updateDebt(DebtModel debt);
  Future<void> deleteDebt(int id);
  Stream<List<DebtPaymentModel>> watchPaymentsForDebt(int debtId);
  Future<int> recordPayment({
    required int debtId,
    required double amount,
    int? walletId,
    bool syncedToWallet = false,
    String? note,
  });
}
