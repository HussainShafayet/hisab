import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// An expense written again and again, ready to write with one tap.
class QuickEntry {
  const QuickEntry({
    required this.label,
    required this.amount,
    required this.accountId,
    required this.categoryId,
    required this.note,
    required this.count,
  });

  /// The note, or the category's name when there is none.
  final String label;

  /// In poisha.
  final int amount;
  final int accountId;
  final int categoryId;
  final String note;

  /// How many times it was written in the days looked at.
  final int count;
}

/// How many days back such an entry is looked for.
const quickEntryDays = 60;

/// It has to be written this many times: same amount, account, category and
/// note.
const quickEntryMinCount = 3;

/// The expenses of the last [quickEntryDays] days up to [today] that repeat,
/// the most often written first, then the latest. Only on [accounts] and
/// [categories] that can still be used; card dollars and balance corrections
/// do not count.
List<QuickEntry> quickEntriesOf(
  Iterable<TransactionItem> items, {
  required DateTime today,
  required Set<int> accounts,
  required Set<int> categories,
  int take = 3,
}) {
  final day = dateOnly(today);
  final from = DateTime(day.year, day.month, day.day - quickEntryDays + 1);
  final end = DateTime(day.year, day.month, day.day + 1);
  final groups = <String, List<TransactionItem>>{};
  for (final item in items) {
    final category = item.categoryId;
    if (item.type != TransactionType.expense ||
        item.isAdjustment ||
        item.usdAmount != null ||
        category == null ||
        !categories.contains(category) ||
        !accounts.contains(item.accountId)) {
      continue;
    }
    final date = item.date.toLocal();
    if (date.isBefore(from) || !date.isBefore(end)) continue;
    final key =
        '$category|${item.accountId}|${item.amount}|'
        '${item.note.trim().toLowerCase()}';
    groups.putIfAbsent(key, () => []).add(item);
  }
  final repeated =
      [
        for (final group in groups.values)
          if (group.length >= quickEntryMinCount)
            group..sort((a, b) => b.date.compareTo(a.date)),
      ]..sort((a, b) {
        final byCount = b.length.compareTo(a.length);
        return byCount != 0 ? byCount : b.first.date.compareTo(a.first.date);
      });
  return [
    for (final group in repeated.take(take))
      QuickEntry(
        label: group.first.note.trim().isNotEmpty
            ? group.first.note.trim()
            : group.first.categoryName ?? '',
        amount: group.first.amount,
        accountId: group.first.accountId,
        categoryId: group.first.categoryId!,
        note: group.first.note.trim(),
        count: group.length,
      ),
  ];
}
