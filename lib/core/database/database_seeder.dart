import 'package:drift/drift.dart';
import '../database/app_database.dart';
import 'package:uuid/uuid.dart';

class DatabaseSeeder {
  final AppDatabase db;
  final _uuid = const Uuid();

  DatabaseSeeder(this.db);

  Future<void> seed(String userId) async {
    // 1. Check if categories already exist for this user
    final existingGroups = await (db.select(db.categoryGroups)
          ..where((g) => g.userId.equals(userId)))
        .get();

    if (existingGroups.isNotEmpty) {
      print('Database already has data for user $userId. Skipping seed.');
      return;
    }

    print('Seeding database for user $userId...');

    // 2. Create Default Category Groups and Categories
    final groups = [
      {'name': 'Comida', 'type': 'expense', 'icon': 'utensils', 'color': '#FF9500', 'sub': ['Restaurantes', 'Supermercado', 'Café']},
      {'name': 'Transporte', 'type': 'expense', 'icon': 'car', 'color': '#5AC8FA', 'sub': ['Gasolina', 'Uber/Taxi', 'Mantenimiento']},
      {'name': 'Vivienda', 'type': 'expense', 'icon': 'home', 'color': '#AF52DE', 'sub': ['Alquiler', 'Servicios', 'Reparaciones']},
      {'name': 'Ocio', 'type': 'expense', 'icon': 'gamepad-2', 'color': '#FF2D55', 'sub': ['Cine', 'Suscripciones', 'Deportes']},
      {'name': 'Salario', 'type': 'income', 'icon': 'briefcase', 'color': '#34C759', 'sub': ['Sueldo Base', 'Bonos', 'Extra']},
    ];

    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);

    for (var groupData in groups) {
      final groupId = _uuid.v4();
      await db.into(db.categoryGroups).insert(CategoryGroupsCompanion.insert(
            id: groupId,
            userId: userId,
            name: groupData['name'] as String,
            type: groupData['type'] as String,
            iconName: Value(groupData['icon'] as String),
            colorHex: Value(groupData['color'] as String),
          ));

      final subcategories = groupData['sub'] as List<String>;
      String? firstCatId;

      for (var subName in subcategories) {
        final catId = _uuid.v4();
        if (firstCatId == null) firstCatId = catId;
        
        await db.into(db.categories).insert(CategoriesCompanion.insert(
              id: catId,
              groupId: groupId,
              name: subName,
              iconName: const Value('tag'),
            ));

        // 3. Create some sample transactions for expenses
        if (groupData['type'] == 'expense' && subName == subcategories[0]) {
          await db.into(db.transactions).insert(TransactionsCompanion.insert(
                userId: userId,
                title: 'Gasto de prueba: ${groupData['name']}',
                amount: 25.0 + (now.day % 10),
                categoryId: Value(catId),
                date: now.subtract(Duration(days: now.day % 5)),
              ));
        } else if (groupData['type'] == 'income') {
           await db.into(db.transactions).insert(TransactionsCompanion.insert(
                userId: userId,
                title: 'Ingreso inicial',
                amount: 3000.0,
                isExpense: const Value(false),
                categoryId: Value(catId),
                date: firstDayOfMonth,
              ));
        }
      }

      // 4. Create a sample budget for the first category group (expense)
      if (groupData['type'] == 'expense' && groupData['name'] == 'Comida') {
        await db.into(db.budgets).insert(BudgetsCompanion.insert(
          userId: userId,
          categoryId: Value(firstCatId),
          limitAmount: 500.0,
          month: now.month,
          year: now.year,
        ));
      }
    }

    // 5. Initialize a streak
    await db.into(db.streaks).insert(StreaksCompanion.insert(
      userId: userId,
      currentStreak: const Value(3),
      longestStreak: const Value(7),
      lastRecordDate: Value(now),
    ));

    print('Seeding completed successfully.');
  }
}
