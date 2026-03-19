import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';

final streakDaoProvider = Provider((ref) {
  final db = ref.watch(databaseProvider);
  return db.streakDao;
});

final userStreakProvider = StreamProvider.family<Streak?, String>((
  ref,
  userId,
) {
  return ref.watch(streakDaoProvider).watchStreakForUser(userId);
});
