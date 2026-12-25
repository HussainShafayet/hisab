import 'package:hishab/features/categories/domain/category_label.dart'
    as labels;
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/note_label.dart' as notes;
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// A transaction together with the names the UI needs to show it.
class TransactionItem {
  const TransactionItem({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.accountName,
    required this.date,
    required this.note,
    required this.createdAt,
    this.isAdjustment = false,
    this.usdAmount,
    this.tagId,
    this.tagName,
    this.feeling,
    this.toAccountId,
    this.toAccountName,
    this.categoryId,
    this.categoryName,
    this.categoryIcon,
    this.categoryColor,
    this.categoryParentId,
    this.hasReceipt = false,
  });

  final int id;
  final TransactionType type;

  /// In poisha, always positive. The sign comes from [type].
  final int amount;

  final int accountId;
  final String accountName;

  /// Transfers only.
  final int? toAccountId;
  final String? toAccountName;

  /// Null for transfers.
  final int? categoryId;
  final String? categoryName;

  /// [categoryName] as it is shown.
  String? get categoryLabel => switch (categoryName) {
    final name? => labels.categoryLabel(name),
    null => null,
  };
  final String? categoryIcon;

  /// [note] as it is shown: a note the app wrote is in the app's language.
  String get noteLabel => notes.noteLabel(note, ofLoan: isAdjustment);
  final int? categoryColor;

  /// The parent of the category, when the category is a sub-category.
  final int? categoryParentId;

  /// Local time.
  final DateTime date;
  final String note;

  /// When the transaction was first saved. Kept so a deleted transaction can
  /// be restored exactly.
  final DateTime createdAt;

  /// A correction recorded by "Adjust balance". It counts in the account's
  /// balance but not in income, expense or budget totals.
  final bool isAdjustment;

  /// In US cents: the dollars behind a credit card entry, if any.
  final int? usdAmount;

  /// The trip or event the transaction belongs to, if any.
  final int? tagId;
  final String? tagName;

  /// How an expense felt, if the person said.
  final Feeling? feeling;

  /// Whether a photo of its receipt is saved with it.
  final bool hasReceipt;
}
