import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// What the entry form still needs, in the order it is asked for. The button at
/// the bottom of the form names it, so nobody has to guess what comes next.
enum EntryStep { amount, account, toAccount, category, ready }

/// The first thing that is missing. [amount] is in poisha, null while it cannot
/// be read. A split has its categories in its parts.
EntryStep nextEntryStep({
  required TransactionType type,
  required int? amount,
  required int? accountId,
  required int? toAccountId,
  required int? categoryId,
  bool isSplit = false,
}) {
  if (amount == null || amount <= 0) return EntryStep.amount;
  if (accountId == null) return EntryStep.account;
  if (type == TransactionType.transfer) {
    return toAccountId == null ? EntryStep.toAccount : EntryStep.ready;
  }
  return categoryId == null && !isSplit ? EntryStep.category : EntryStep.ready;
}
