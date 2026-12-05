// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'pending_mutation_dao.dart';

// ignore_for_file: type=lint
mixin _$PendingMutationDaoMixin on DatabaseAccessor<AppDatabase> {
  $PendingMutationsTable get pendingMutations =>
      attachedDatabase.pendingMutations;
  PendingMutationDaoManager get managers => PendingMutationDaoManager(this);
}

class PendingMutationDaoManager {
  final _$PendingMutationDaoMixin _db;
  PendingMutationDaoManager(this._db);
  $$PendingMutationsTableTableManager get pendingMutations =>
      $$PendingMutationsTableTableManager(
        _db.attachedDatabase,
        _db.pendingMutations,
      );
}
