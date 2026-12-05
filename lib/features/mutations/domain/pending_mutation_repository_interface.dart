import '../../../core/utils/result.dart';
import 'pending_mutation_model.dart';

abstract class PendingMutationRepositoryInterface {
  Stream<List<PendingMutationModel>> watchPending();
  Stream<int> watchPendingCount();
  Future<Result<int, AppError>> addPending({
    required String packageName,
    required String sourceTitle,
    required String rawText,
    required String parsedTitle,
    double? parsedAmount,
    required String parsedType,
    String? parsedWalletProvider,
    String? parsedCategoryKey,
    DateTime? receivedAt,
  });
  Future<Result<bool, AppError>> updateStatus(int id, String status);
  Future<Result<int, AppError>> dismissAllPending();
}
