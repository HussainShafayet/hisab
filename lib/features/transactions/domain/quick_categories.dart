import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/transactions/domain/add_transaction_options.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// The categories to choose with one tap: the ones used often, and after them
/// the first groups of the list, so a new person has a grid too. The app's
/// own ones for loans and corrections are never picked by hand.
List<Category> quickCategories(
  AddTransactionOptions options,
  TransactionType type,
) {
  const notByHand = {
    balanceAdjustmentCategoryName,
    loanCategoryName,
    investmentCategoryName,
    investmentProfitCategoryName,
  };
  final usable = [
    for (final c in options.categoriesFor(type))
      if (!c.isArchived && !notByHand.contains(c.name)) c,
  ];
  final byId = {for (final c in usable) c.id: c};
  final often = [for (final id in options.frequentIdsFor(type)) ?byId[id]];
  final groups = [
    for (final c in usable)
      if (c.parentId == null && !often.contains(c)) c,
  ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  return [...often, ...groups].take(7).toList();
}
