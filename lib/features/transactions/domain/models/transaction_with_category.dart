import '../../../../core/database/app_database.dart';

class TransactionWithCategory {
  final Transaction transaction;
  final Category? category;
  final CategoryGroup? group;

  TransactionWithCategory({
    required this.transaction,
    this.category,
    this.group,
  });
}
