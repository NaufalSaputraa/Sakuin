import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/result.dart';
import '../../categories/domain/category_model.dart';
import '../../categories/providers/category_providers.dart';
import '../../transactions/providers/transaction_providers.dart';
import '../../wallets/domain/wallet_model.dart';
import '../../wallets/providers/wallet_providers.dart';
import '../data/pending_mutation_repository.dart';
import '../domain/pending_mutation_model.dart';
import '../domain/pending_mutation_repository_interface.dart';

final pendingMutationRepositoryProvider =
    Provider<PendingMutationRepositoryInterface>((ref) {
  final db = ref.watch(databaseProvider);
  return PendingMutationRepository(db);
});

final watchPendingMutationsProvider =
    StreamProvider.autoDispose<List<PendingMutationModel>>((ref) {
  final repo = ref.watch(pendingMutationRepositoryProvider);
  return repo.watchPending();
});

final pendingMutationsCountProvider = Provider.autoDispose<int>((ref) {
  return ref.watch(watchPendingMutationsProvider).asData?.value.length ?? 0;
});

class PendingMutationActionsNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<Result<int, AppError>> recordNow(PendingMutationModel mutation) async {
    final amount = mutation.parsedAmount ?? 0.0;
    if (amount <= 0) {
      return Failure(AppError.validation('Invalid mutation amount'));
    }

    final wallets = ref.read(allWalletsProvider).asData?.value ?? <WalletModel>[];
    final categories =
        ref.read(allCategoriesProvider).asData?.value ?? <CategoryModel>[];

    int? walletId;
    if (mutation.parsedWalletProvider != null) {
      final match = wallets.where((w) {
        if (mutation.parsedWalletProvider == 'physical') return w.isPhysical;
        return w.provider == mutation.parsedWalletProvider;
      }).firstOrNull;
      walletId = match?.id;
    }
    walletId ??= (wallets.isNotEmpty ? wallets.first.id : 1);

    int? categoryId;
    if (mutation.parsedCategoryKey != null) {
      categoryId = categories
          .where((c) => c.key == mutation.parsedCategoryKey)
          .firstOrNull
          ?.id;
    }

    final res = await ref.read(transactionActionsProvider.notifier).createTransaction(
          walletId: walletId,
          categoryId: categoryId,
          amount: amount,
          transactionType: mutation.parsedType,
          title: mutation.parsedTitle,
          merchant: mutation.sourceTitle.isNotEmpty
              ? mutation.sourceTitle
              : mutation.parsedTitle,
          sourceInput: 'notification',
          rawInput: mutation.rawText,
          transactionDate: mutation.receivedAt,
        );

    if (res.isSuccess) {
      await markRecorded(mutation.id);
    }
    return res;
  }

  Future<void> markRecorded(int id) async {
    await ref.read(pendingMutationRepositoryProvider).updateStatus(id, 'recorded');
  }

  Future<void> dismiss(int id) async {
    await ref.read(pendingMutationRepositoryProvider).updateStatus(id, 'dismissed');
  }

  Future<void> dismissAll() async {
    await ref.read(pendingMutationRepositoryProvider).dismissAllPending();
  }
}

final pendingMutationActionsProvider =
    NotifierProvider<PendingMutationActionsNotifier, void>(
  PendingMutationActionsNotifier.new,
);
