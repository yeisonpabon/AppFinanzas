import 'package:drift/drift.dart';
import '../app_database.dart';

part 'category_dao.g.dart';

@DriftAccessor(tables: [CategoryGroups, Categories])
class CategoryDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryDaoMixin {
  CategoryDao(super.db);

  // --- GROUPS ---

  Stream<List<CategoryGroup>> watchGroups(String userId, String type) {
    return (select(categoryGroups)
          ..where((g) => g.userId.equals(userId) & g.type.equals(type)))
        .watch();
  }

  Future<int> insertGroup(CategoryGroupsCompanion entry) {
    return into(categoryGroups).insert(entry);
  }

  Future<int> countUserGroups(String userId) async {
    final result = await (select(categoryGroups)
          ..where((g) => g.userId.equals(userId)))
        .get();
    return result.length;
  }

  Future<CategoryGroup?> getCategoryGroupFromCategoryId(String categoryId) async {
    final cat = await (select(categories)..where((c) => c.id.equals(categoryId))).getSingleOrNull();
    if (cat == null) return null;
    return (select(categoryGroups)..where((g) => g.id.equals(cat.groupId))).getSingleOrNull();
  }

  // --- SUBCATEGORIES ---

  Stream<List<Category>> watchSubcategories(String groupId) {
    return (select(categories)..where((c) => c.groupId.equals(groupId)))
        .watch();
  }

  Future<int> insertSubcategory(CategoriesCompanion entry) {
    return into(categories).insert(entry);
  }

  Future<void> deleteSubcategory(String id) {
    return (delete(categories)..where((c) => c.id.equals(id))).go();
  }

  Future<Category> getOrCreateGeneralCategory(String groupId, String userId) async {
    // Try to find an existing category named 'General' in this group
    final existing = await (select(categories)
          ..where((c) => c.groupId.equals(groupId) & c.name.equals('General')))
        .getSingleOrNull();

    if (existing != null) return existing;

    // Create a new one if it doesn't exist
    final id = 'gen_${DateTime.now().millisecondsSinceEpoch}';
    final entry = CategoriesCompanion.insert(
      id: id,
      groupId: groupId,
      name: 'General',
      iconName: const Value('tag'),
    );

    await insertSubcategory(entry);
    
    return Category(
      id: id,
      groupId: groupId,
      name: 'General',
      iconName: 'tag',
      isSynced: false,
    );
  }

  Future<void> deleteGroup(String id) {
    // Note: Depends on cascade delete in DB or manual cleanup
    return (delete(categoryGroups)..where((g) => g.id.equals(id))).go();
  }

  // --- SYNC HELPERS ---

  Future<List<CategoryGroup>> getUnsyncedGroups(String userId) {
    return (select(categoryGroups)..where((g) => g.userId.equals(userId) & g.isSynced.equals(false))).get();
  }

  Future<List<Category>> getUnsyncedCategories() {
    return (select(categories)..where((c) => c.isSynced.equals(false))).get();
  }

  Future<void> markGroupAsSynced(String id) {
    return (update(categoryGroups)..where((g) => g.id.equals(id))).write(
      const CategoryGroupsCompanion(isSynced: Value(true)),
    );
  }

  Future<void> markCategoryAsSynced(String id) {
    return (update(categories)..where((c) => c.id.equals(id))).write(
      const CategoriesCompanion(isSynced: Value(true)),
    );
  }

  Future<void> upsertGroupFromSync(CategoryGroup entry) {
    return into(categoryGroups).insertOnConflictUpdate(entry);
  }

  Future<void> upsertCategoryFromSync(Category entry) {
    return into(categories).insertOnConflictUpdate(entry);
  }
}
