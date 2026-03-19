import 'package:drift/drift.dart';
import '../app_database.dart';

part 'streak_dao.g.dart';

@DriftAccessor(tables: [Streaks, Users])
class StreakDao extends DatabaseAccessor<AppDatabase> with _$StreakDaoMixin {
  StreakDao(super.db);

  Stream<Streak?> watchStreakForUser(String userId) {
    return (select(
      streaks,
    )..where((s) => s.userId.equals(userId))).watchSingleOrNull();
  }

  Future<int> insertOrUpdateStreak(StreaksCompanion entry) {
    return into(streaks).insertOnConflictUpdate(entry);
  }

  Future<Streak?> getUnsyncedStreak(String userId) {
    return (select(streaks)..where((s) => s.userId.equals(userId) & s.isSynced.equals(false))).getSingleOrNull();
  }

  Future<void> markAsSynced(String userId) {
    return (update(streaks)..where((s) => s.userId.equals(userId))).write(
      const StreaksCompanion(isSynced: Value(true)),
    );
  }

  Future<void> upsertFromSync(Streak entry) {
    return into(streaks).insertOnConflictUpdate(entry);
  }
}
