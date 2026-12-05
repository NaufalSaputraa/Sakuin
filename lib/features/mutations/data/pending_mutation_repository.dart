import 'package:drift/drift.dart';
import '../../../core/database/app_database.dart';
import '../../../core/utils/result.dart';
import '../../transactions/domain/transaction_model.dart';
import '../domain/pending_mutation_model.dart';
import '../domain/pending_mutation_repository_interface.dart';

class PendingMutationRepository implements PendingMutationRepositoryInterface {
  final AppDatabase _db;

  PendingMutationRepository(this._db);

  PendingMutationModel _toDomain(PendingMutationEntry entry) {
    return PendingMutationModel(
      id: entry.id,
      packageName: entry.packageName,
      sourceTitle: entry.sourceTitle,
      rawText: entry.rawText,
      parsedTitle: entry.parsedTitle,
      parsedAmount: entry.parsedAmount,
      parsedType: TransactionType.fromString(entry.parsedType),
      parsedWalletProvider: entry.parsedWalletProvider,
      parsedCategoryKey: entry.parsedCategoryKey,
      status: entry.status,
      receivedAt: entry.receivedAt,
      createdAt: entry.createdAt,
    );
  }

  @override
  Stream<List<PendingMutationModel>> watchPending() {
    return _db.pendingMutationDao
        .watchPending()
        .map((list) => list.map(_toDomain).toList());
  }

  @override
  Stream<int> watchPendingCount() {
    return _db.pendingMutationDao.watchPendingCount();
  }

  @override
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
  }) async {
    try {
      final id = await _db.pendingMutationDao.insertPending(
        PendingMutationsCompanion.insert(
          packageName: packageName,
          sourceTitle: sourceTitle,
          rawText: rawText,
          parsedTitle: parsedTitle,
          parsedAmount: Value(parsedAmount),
          parsedType: Value(parsedType),
          parsedWalletProvider: Value(parsedWalletProvider),
          parsedCategoryKey: Value(parsedCategoryKey),
          receivedAt: Value(receivedAt ?? DateTime.now()),
        ),
      );
      return Success(id);
    } catch (e) {
      return Failure(AppError.database(e.toString()));
    }
  }

  @override
  Future<Result<bool, AppError>> updateStatus(int id, String status) async {
    try {
      final updated = await _db.pendingMutationDao.updateStatus(id, status);
      return Success(updated > 0);
    } catch (e) {
      return Failure(AppError.database(e.toString()));
    }
  }

  @override
  Future<Result<int, AppError>> dismissAllPending() async {
    try {
      final count = await _db.pendingMutationDao.dismissAllPending();
      return Success(count);
    } catch (e) {
      return Failure(AppError.database(e.toString()));
    }
  }
}
