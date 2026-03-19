import 'package:drift/drift.dart';
import '../app_database.dart';

part 'budget_dao.g.dart';

@DriftAccessor(tables: [Budgets, Users, Transactions, Categories, CategoryGroups])
class BudgetDao extends DatabaseAccessor<AppDatabase> with _$BudgetDaoMixin {
  BudgetDao(super.db);

  Stream<List<Budget>> watchBudgetsForMonth(int month, int year) {
    return (select(budgets)
          ..where((b) => b.month.equals(month) & b.year.equals(year)))
        .watch();
  }

  Future<int> insertBudget(BudgetsCompanion entry) {
    return into(budgets).insert(entry);
  }

  /// Returns the set of group IDs that already have a budget for the given month/year.
  Future<Set<String>> getBudgetedGroupIds(int month, int year) async {
    final monthBudgets = await (select(budgets)
          ..where((b) => b.month.equals(month) & b.year.equals(year)))
        .get();
    final catIds = monthBudgets.map((b) => b.categoryId).whereType<String>().toList();
    if (catIds.isEmpty) return {};
    final cats = await (select(categories)..where((c) => c.id.isIn(catIds))).get();
    return cats.map((c) => c.groupId).toSet();
  }

  Future<void> updateBudgetLimit(String id, double newLimit) {
    return (update(budgets)..where((b) => b.id.equals(id))).write(
      BudgetsCompanion(limitAmount: Value(newLimit), isSynced: const Value(false)),
    );
  }

  Future<void> deleteBudget(String id) {
    return (delete(budgets)..where((b) => b.id.equals(id))).go();
  }

  Future<List<Budget>> getUnsyncedBudgets(String userId) {
    return (select(budgets)..where((b) => b.userId.equals(userId) & b.isSynced.equals(false))).get();
  }

  Future<void> markAsSynced(String id) {
    return (update(budgets)..where((b) => b.id.equals(id))).write(
      const BudgetsCompanion(isSynced: Value(true)),
    );
  }

  Future<void> upsertFromSync(Budget entry) {
    return into(budgets).insertOnConflictUpdate(entry);
  }

  // Calculates spent amount by finding the group of the categoryId,
  // and summing transactions of ALL subcategories in that group.
  Future<double> getSpentByCategory(
    String categoryId,
    int month,
    int year,
  ) async {
    // 1. Find the category to get its groupId
    final categoryRow = await (select(categories)..where((c) => c.id.equals(categoryId))).getSingleOrNull();
    if (categoryRow == null) return 0.0;
    
    final groupId = categoryRow.groupId;

    // 2. Sum transactions where category belongs to the same groupId
    final query = select(transactions).join([
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(
        categories.groupId.equals(groupId) &
            transactions.date.month.equals(month) &
            transactions.date.year.equals(year) &
            transactions.isExpense.equals(true),
      );

    final results = await query.get();
    return results.fold<double>(0.0, (sum, row) => sum + row.readTable(transactions).amount);
  }

  // Calculates the sum of all transactions that belong to ANY budgeted group for the given month/year.
  Future<double> getTotalBudgetedSpent(int month, int year) async {
    // 1. Get all budgets for the current month
    final budgetsQuery = await (select(budgets)
          ..where((b) => b.month.equals(month) & b.year.equals(year)))
        .get();
    
    if (budgetsQuery.isEmpty) return 0.0;

    // 2. Extract their created category IDs
    final categoryIds = budgetsQuery.map((b) => b.categoryId).whereType<String>().toSet();

    // 3. Find unique groupIDs for those categories
    final groupsQuery = await (select(categories)
          ..where((c) => c.id.isIn(categoryIds)))
        .get();
        
    final groupIds = groupsQuery.map((c) => c.groupId).toSet();
    
    if (groupIds.isEmpty) return 0.0;

    // 4. Sum transactions for ANY category that belongs to these groupIds
    final query = select(transactions).join([
      innerJoin(categories, categories.id.equalsExp(transactions.categoryId)),
    ])
      ..where(
        categories.groupId.isIn(groupIds) &
            transactions.date.month.equals(month) &
            transactions.date.year.equals(year) &
            transactions.isExpense.equals(true),
      );

    final results = await query.get();
    return results.fold<double>(0.0, (sum, row) => sum + row.readTable(transactions).amount);
  }
}
