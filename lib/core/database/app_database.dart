import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import 'daos/transaction_dao.dart';
import 'daos/budget_dao.dart';
import 'daos/streak_dao.dart';
import 'daos/category_dao.dart';

import 'app_database_shared.dart' as platform;

part 'app_database.g.dart';

class Users extends Table {
  TextColumn get id => text()(); // Supabase UID
  TextColumn get email => text()();
  @JsonKey('display_name')
  TextColumn get displayName => text().nullable()();
  @JsonKey('member_since')
  DateTimeColumn get memberSince => dateTime().nullable()();
  @JsonKey('created_at')
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {id};
}

class Transactions extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  @JsonKey('user_id')
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get title => text()();
  RealColumn get amount => real()();
  @JsonKey('is_expense')
  BoolColumn get isExpense => boolean().withDefault(const Constant(true))();
  @JsonKey('category_id')
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  TextColumn get note => text().nullable()();
  DateTimeColumn get date => dateTime()();
  @JsonKey('is_synced')
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Budgets extends Table {
  TextColumn get id => text().clientDefault(() => const Uuid().v4())();
  @JsonKey('user_id')
  TextColumn get userId => text().references(Users, #id)();
  @JsonKey('category_id')
  TextColumn get categoryId => text().nullable().references(Categories, #id)();
  @JsonKey('limit_amount')
  RealColumn get limitAmount => real()();
  IntColumn get month => integer()();
  IntColumn get year => integer()();
  @JsonKey('is_synced')
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Streaks extends Table {
  @JsonKey('user_id')
  TextColumn get userId => text().references(Users, #id)();
  @JsonKey('current_streak')
  IntColumn get currentStreak => integer().withDefault(const Constant(0))();
  @JsonKey('longest_streak')
  IntColumn get longestStreak => integer().withDefault(const Constant(0))();
  @JsonKey('last_record_date')
  DateTimeColumn get lastRecordDate => dateTime().nullable()();
  @JsonKey('is_synced')
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {userId};
}

class CategoryGroups extends Table {
  TextColumn get id => text()();
  @JsonKey('user_id')
  TextColumn get userId => text().references(Users, #id)();
  TextColumn get name => text()();
  TextColumn get type => text()(); // 'income' or 'expense'
  @JsonKey('icon_name')
  TextColumn get iconName => text().withDefault(const Constant('tag'))();
  @JsonKey('color_hex')
  TextColumn get colorHex => text().withDefault(const Constant('#00FF87'))();
  @JsonKey('is_synced')
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

class Categories extends Table {
  TextColumn get id => text()();
  @JsonKey('group_id')
  TextColumn get groupId => text().references(CategoryGroups, #id)();
  TextColumn get name => text()();
  @JsonKey('icon_name')
  TextColumn get iconName => text().nullable()();
  @JsonKey('is_synced')
  BoolColumn get isSynced => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [Users, Transactions, Budgets, Streaks, CategoryGroups, Categories],
  daos: [TransactionDao, BudgetDao, StreakDao, CategoryDao],
)
class AppDatabase extends _$AppDatabase {
  // Ahora usamos la conexión de plataforma
  AppDatabase() : super(platform.openPlatformConnection());

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.createTable(categories);
      }
      if (from < 3) {
        // Upgrade to hierarchical categories
        await m.createTable(categoryGroups);
        await m.addColumn(transactions, transactions.categoryId);
        await m.addColumn(categories, categories.groupId);
        await m.addColumn(budgets, budgets.categoryId);
      }
      if (from < 4) {
        // Recreate tables with UUID IDs
        await m.drop(transactions);
        await m.drop(budgets);
        await m.createTable(transactions);
        await m.createTable(budgets);
        await m.addColumn(streaks, streaks.isSynced);
      }
    },
  );
}
