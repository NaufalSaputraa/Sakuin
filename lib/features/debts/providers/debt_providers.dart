import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../data/debt_repository.dart';
import '../domain/debt_model.dart';
import '../domain/debt_repository_interface.dart';

final debtRepositoryProvider = Provider<DebtRepositoryInterface>((ref) {
  final db = ref.watch(databaseProvider);
  return DebtRepository(db);
});

final watchDebtsProvider = StreamProvider.autoDispose<List<DebtModel>>((ref) {
  return ref.watch(debtRepositoryProvider).watchDebts();
});

final watchDebtPaymentsProvider =
    StreamProvider.autoDispose.family<List<DebtPaymentModel>, int>((ref, debtId) {
  return ref.watch(debtRepositoryProvider).watchPaymentsForDebt(debtId);
});

class DebtNotifier extends AsyncNotifier<List<DebtModel>> {
  @override
  FutureOr<List<DebtModel>> build() async {
    return ref.watch(debtRepositoryProvider).getDebts();
  }

  Future<int> createDebt(DebtModel debt) async {
    final repo = ref.read(debtRepositoryProvider);
    final id = await repo.createDebt(debt);
    state = AsyncValue.data(await repo.getDebts());
    return id;
  }

  Future<void> updateDebt(DebtModel debt) async {
    final repo = ref.read(debtRepositoryProvider);
    await repo.updateDebt(debt);
    state = AsyncValue.data(await repo.getDebts());
  }

  Future<void> recordPayment({
    required int debtId,
    required double amount,
    int? walletId,
    bool syncedToWallet = false,
    String? note,
  }) async {
    final repo = ref.read(debtRepositoryProvider);
    await repo.recordPayment(
      debtId: debtId,
      amount: amount,
      walletId: walletId,
      syncedToWallet: syncedToWallet,
      note: note,
    );
    state = AsyncValue.data(await repo.getDebts());
  }

  Future<void> deleteDebt(int id) async {
    final repo = ref.read(debtRepositoryProvider);
    await repo.deleteDebt(id);
    state = AsyncValue.data(await repo.getDebts());
  }
}

final debtNotifierProvider =
    AsyncNotifierProvider<DebtNotifier, List<DebtModel>>(DebtNotifier.new);
