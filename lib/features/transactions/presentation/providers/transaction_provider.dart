import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/database_provider.dart';
import '../../domain/models/transaction_with_category.dart';

final transactionDaoProvider = Provider((ref) {
  final db = ref.watch(databaseProvider);
  return db.transactionDao;
});

final transactionsProvider =
    StreamProvider<List<TransactionWithCategory>>((ref) {
  return ref.watch(transactionDaoProvider).watchAllTransactionsWithCategory();
});

final monthlyTransactionsProvider = StreamProvider.family<
    List<TransactionWithCategory>, ({int month, int year})>((
  ref,
  arg,
) {
  return ref
      .watch(transactionDaoProvider)
      .watchMonthlyTransactions(arg.month, arg.year);
});

final antSpendingProvider = StreamProvider.family<List<TransactionWithCategory>,
    ({int month, int year})>((
  ref,
  arg,
) {
  return ref
      .watch(transactionDaoProvider)
      .watchMonthlyTransactions(arg.month, arg.year)
      .map((txs) => txs
          .where((t) =>
              t.transaction.isExpense == true && t.transaction.amount < 10.0)
          .toList());
});

final transactionsInRangeProvider = StreamProvider.family<
    List<TransactionWithCategory>, ({DateTime start, DateTime end})>((
  ref,
  arg,
) {
  return ref
      .watch(transactionDaoProvider)
      .watchTransactionsInRange(arg.start, arg.end);
});
