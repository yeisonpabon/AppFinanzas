import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/app_database.dart';
import '../providers/database_provider.dart';
import 'supabase_service.dart';

class SyncService {
  final SupabaseClient _client;
  final AppDatabase _db;

  SyncService(this._client, this._db);

  Future<void> syncAll(String userId) async {
    await pushLocalChanges(userId);
    await pullRemoteData(userId);
  }

  /// Pushes all unsynced local data to Supabase
  Future<void> pushLocalChanges(String userId) async {
    // 1. Sync Category Groups
    final unsyncedGroups = await _db.categoryDao.getUnsyncedGroups(userId);
    for (final group in unsyncedGroups) {
      try {
        await _client.from('category_groups').upsert(group.toJson());
        await _db.categoryDao.markGroupAsSynced(group.id);
      } catch (e) {
        print('Error syncing group ${group.id}: $e');
      }
    }

    // 2. Sync Categories
    final unsyncedCategories = await _db.categoryDao.getUnsyncedCategories();
    for (final cat in unsyncedCategories) {
      try {
        await _client.from('categories').upsert(cat.toJson());
        await _db.categoryDao.markCategoryAsSynced(cat.id);
      } catch (e) {
        print('Error syncing category ${cat.id}: $e');
      }
    }

    // 3. Sync Transactions
    final unsyncedTransactions = await _db.transactionDao.getUnsyncedTransactions(userId);
    for (final tx in unsyncedTransactions) {
      try {
        await _client.from('transactions').upsert(tx.toJson());
        await _db.transactionDao.markAsSynced(tx.id);
      } catch (e) {
        print('Error syncing transaction ${tx.id}: $e');
      }
    }

    // 4. Sync Budgets
    final unsyncedBudgets = await _db.budgetDao.getUnsyncedBudgets(userId);
    for (final budget in unsyncedBudgets) {
      try {
        await _client.from('budgets').upsert(budget.toJson());
        await _db.budgetDao.markAsSynced(budget.id);
      } catch (e) {
        print('Error syncing budget ${budget.id}: $e');
      }
    }

    // 5. Sync Streaks
    final unsyncedStreak = await _db.streakDao.getUnsyncedStreak(userId);
    if (unsyncedStreak != null) {
      try {
        await _client.from('streaks').upsert(unsyncedStreak.toJson());
        await _db.streakDao.markAsSynced(userId);
      } catch (e) {
        print('Error syncing streak: $e');
      }
    }
  }

  /// Pulls all user data from Supabase and updates local DB
  Future<void> pullRemoteData(String userId) async {
    print('Starting pullRemoteData for user: $userId');
    try {
      // Pull Groups
      final remoteGroups = await _client.from('category_groups').select().eq('user_id', userId);
      print('Fetched ${remoteGroups.length} groups from Supabase');
      for (final json in remoteGroups) {
        await _db.categoryDao.upsertGroupFromSync(CategoryGroup.fromJson(json));
      }

      // Pull Categories
      final remoteCategories = await _client.from('categories').select(); 
      print('Fetched ${remoteCategories.length} categories from Supabase');
      for (final json in remoteCategories) {
        await _db.categoryDao.upsertCategoryFromSync(Category.fromJson(json));
      }

      // Pull Transactions
      final remoteTransactions = await _client.from('transactions').select().eq('user_id', userId);
      print('Fetched ${remoteTransactions.length} transactions from Supabase');
      for (final json in remoteTransactions) {
        await _db.transactionDao.upsertFromSync(Transaction.fromJson(json));
      }

      // Pull Budgets
      final remoteBudgets = await _client.from('budgets').select().eq('user_id', userId);
      print('Fetched ${remoteBudgets.length} budgets from Supabase');
      for (final json in remoteBudgets) {
        await _db.budgetDao.upsertFromSync(Budget.fromJson(json));
      }

      // Pull Streaks
      final remoteStreaks = await _client.from('streaks').select().eq('user_id', userId);
      print('Fetched ${remoteStreaks.length} streaks from Supabase');
      if (remoteStreaks.isNotEmpty) {
        await _db.streakDao.upsertFromSync(Streak.fromJson(remoteStreaks.first));
      }
      print('pullRemoteData completed successfully');
    } catch (e) {
      print('Error pulling remote data: $e');
      rethrow;
    }
  }
}

final syncServiceProvider = Provider<SyncService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final db = ref.watch(databaseProvider);
  return SyncService(client, db);
});
