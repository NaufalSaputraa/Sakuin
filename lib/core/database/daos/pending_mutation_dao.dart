import 'package:drift/drift.dart';
import '../app_database.dart';
import '../tables.dart';

part 'pending_mutation_dao.g.dart';

@DriftAccessor(tables: [PendingMutations])
class PendingMutationDao extends DatabaseAccessor<AppDatabase>
    with _$PendingMutationDaoMixin {
  PendingMutationDao(super.db);

  Stream<List<PendingMutationEntry>> watchPending() {
    return (select(pendingMutations)
          ..where((m) => m.status.equals('pending'))
          ..orderBy([
            (m) => OrderingTerm(expression: m.receivedAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  Stream<int> watchPendingCount() {
    return watchPending().map((list) => list.length);
  }

  Future<int> insertPending(PendingMutationsCompanion companion) {
    return into(pendingMutations).insert(companion);
  }

  Future<int> updateStatus(int id, String status) {
    return (update(pendingMutations)..where((m) => m.id.equals(id)))
        .write(PendingMutationsCompanion(status: Value(status)));
  }

  Future<int> dismissAllPending() {
    return (update(pendingMutations)..where((m) => m.status.equals('pending')))
        .write(const PendingMutationsCompanion(status: Value('dismissed')));
  }

  Future<int> deleteById(int id) {
    return (delete(pendingMutations)..where((m) => m.id.equals(id))).go();
  }
}
