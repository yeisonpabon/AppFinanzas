import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';

final budgetDaoProvider = Provider((ref) {
  final db = ref.watch(databaseProvider);
  return db.budgetDao;
});

final budgetsProvider =
    StreamProvider.family<List<Budget>, ({int month, int year})>((ref, arg) {
      return ref
          .watch(budgetDaoProvider)
          .watchBudgetsForMonth(arg.month, arg.year);
    });

final categorySpentProvider =
    FutureProvider.family<double, ({String categoryId, int month, int year})>((
      ref,
      arg,
    ) {
      return ref
          .watch(budgetDaoProvider)
          .getSpentByCategory(arg.categoryId, arg.month, arg.year);
    });

final totalBudgetSpentProvider =
    FutureProvider.family<double, ({int month, int year})>((ref, arg) {
  return ref
      .watch(budgetDaoProvider)
      .getTotalBudgetedSpent(arg.month, arg.year);
});

final budgetedGroupIdsProvider =
    FutureProvider.family<Set<String>, ({int month, int year})>((ref, arg) {
  return ref
      .watch(budgetDaoProvider)
      .getBudgetedGroupIds(arg.month, arg.year);
});
