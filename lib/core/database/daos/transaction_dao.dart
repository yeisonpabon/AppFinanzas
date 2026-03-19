import 'package:drift/drift.dart';
import '../app_database.dart';
import '../../../features/transactions/domain/models/transaction_with_category.dart';

part 'transaction_dao.g.dart';

@DriftAccessor(tables: [Transactions, Users, Categories, CategoryGroups])
class TransactionDao extends DatabaseAccessor<AppDatabase>
    with _$TransactionDaoMixin {
  TransactionDao(super.db);

  Stream<List<TransactionWithCategory>> watchAllTransactionsWithCategory() {
    final query = select(transactions).join([
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
          categoryGroups, categoryGroups.id.equalsExp(categories.groupId)),
    ]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithCategory(
          transaction: row.readTable(transactions),
          category: row.readTableOrNull(categories),
          group: row.readTableOrNull(categoryGroups),
        );
      }).toList();
    });
  }

  Stream<List<TransactionWithCategory>> watchTransactionsInRange(
      DateTime start, DateTime end) {
    final query = select(transactions).join([
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
          categoryGroups, categoryGroups.id.equalsExp(categories.groupId)),
    ]);

    query.where(transactions.date.isBetweenValues(start, end));
    query.orderBy([OrderingTerm.desc(transactions.date)]);

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithCategory(
          transaction: row.readTable(transactions),
          category: row.readTableOrNull(categories),
          group: row.readTableOrNull(categoryGroups),
        );
      }).toList();
    });
  }

  Stream<List<TransactionWithCategory>> watchMonthlyTransactions(
      int month, int year) {
    final query = select(transactions).join([
      leftOuterJoin(categories, categories.id.equalsExp(transactions.categoryId)),
      leftOuterJoin(
          categoryGroups, categoryGroups.id.equalsExp(categories.groupId)),
    ]);

    query.where(
        transactions.date.month.equals(month) & transactions.date.year.equals(year));

    return query.watch().map((rows) {
      return rows.map((row) {
        return TransactionWithCategory(
          transaction: row.readTable(transactions),
          category: row.readTableOrNull(categories),
          group: row.readTableOrNull(categoryGroups),
        );
      }).toList();
    });
  }

  Future<int> insertTransaction(TransactionsCompanion entry) {
    return into(transactions).insert(entry);
  }

  Future<List<Transaction>> getUnsyncedTransactions(String userId) {
    return (select(transactions)..where((t) => t.userId.equals(userId) & t.isSynced.equals(false))).get();
  }

  Future<void> markAsSynced(String id) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(
      const TransactionsCompanion(isSynced: Value(true)),
    );
  }

  Future<void> upsertFromSync(Transaction entry) {
    return into(transactions).insertOnConflictUpdate(entry);
  }

  Future<void> updateTransaction(String id, TransactionsCompanion entry) {
    return (update(transactions)..where((t) => t.id.equals(id))).write(entry);
  }

  Future<void> deleteTransaction(String id) {
    return (delete(transactions)..where((t) => t.id.equals(id))).go();
  }
}
