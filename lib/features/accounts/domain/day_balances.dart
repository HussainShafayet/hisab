import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// What [item] does to the balance of [accountId], in poisha. A balance fix
/// counts too: it moves the balance, even if no money moved.
int balanceChangeOf(TransactionItem item, int accountId) {
  var change = 0;
  switch (item.type) {
    case TransactionType.income:
      if (item.accountId == accountId) change += item.amount;
    case TransactionType.expense:
      if (item.accountId == accountId) change -= item.amount;
    case TransactionType.transfer:
      if (item.accountId == accountId) change -= item.amount;
      if (item.toAccountId == accountId) change += item.amount;
  }
  return change;
}

/// The balance of [accountId] through [month], in poisha: first what it held
/// when the month began, then at the end of day 1, day 2 and so on, up to today
/// in the month of [today].
///
/// It is worked out backwards from [balanceNow], so it always ends at the
/// balance the person knows: [later] are the entries after the month and
/// [inMonth] those in it. Entries of other accounts change nothing.
List<int> dayBalances({
  required int accountId,
  required int balanceNow,
  required DateTime month,
  required DateTime today,
  required Iterable<TransactionItem> inMonth,
  required Iterable<TransactionItem> later,
}) {
  int sum(Iterable<TransactionItem> items) =>
      items.fold(0, (sum, item) => sum + balanceChangeOf(item, accountId));

  final byDay = <int, int>{};
  // An entry dated ahead is in the balance already, so its day is shown too.
  var last = monthStart(today) == monthStart(month)
      ? today.day
      : daysInMonth(month);
  for (final item in inMonth) {
    final day = item.date.toLocal().day;
    byDay[day] = (byDay[day] ?? 0) + balanceChangeOf(item, accountId);
    if (day > last) last = day;
  }
  var balance = balanceNow - sum(later) - sum(inMonth);
  return [
    balance,
    for (var day = 1; day <= last; day++) balance += byDay[day] ?? 0,
  ];
}
