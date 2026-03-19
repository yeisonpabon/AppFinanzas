import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';

final categoryDaoProvider = Provider((ref) {
  final db = ref.watch(databaseProvider);
  return db.categoryDao;
});

final categoryGroupsProvider =
    StreamProvider.family<List<CategoryGroup>, ({String userId, String type})>(
        (ref, arg) {
  return ref.watch(categoryDaoProvider).watchGroups(arg.userId, arg.type);
});

final subcategoriesProvider =
    StreamProvider.family<List<Category>, String>((ref, groupId) {
  return ref.watch(categoryDaoProvider).watchSubcategories(groupId);
});

final categoryGroupFromCategoryProvider =
    FutureProvider.family<CategoryGroup?, String>((ref, categoryId) {
  return ref.watch(categoryDaoProvider).getCategoryGroupFromCategoryId(categoryId);
});
