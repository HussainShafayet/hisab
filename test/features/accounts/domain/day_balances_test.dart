import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/day_balances.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

TransactionItem _item(
  TransactionType type,
  int amount,
  DateTime date, {
  int account = 1,
  int? to,
  bool adjustment = false,
}) => TransactionItem(
  id: 1,
  type: type,
  amount: amount,
  accountId: account,
  accountName: 'A$account',
  toAccountId: to,
  date: date,
  note: '',
  createdAt: date,
  isAdjustment: adjustment,
);

void main() {
  const income = TransactionType.income;
  const expense = TransactionType.expense;
  const transfer = TransactionType.transfer;
  final today = DateTime(2026, 10, 5, 15);

  test('this month runs from its start to today and ends at the balance', () {
    final balances = dayBalances(
      accountId: 1,
      balanceNow: 9000,
      month: DateTime(2026, 10),
      today: today,
      inMonth: [
        _item(income, 10000, DateTime(2026, 10, 1, 9)),
        _item(expense, 500, DateTime(2026, 10, 3, 9)),
        _item(expense, 1500, DateTime(2026, 10, 3, 20)),
        _item(expense, 1000, DateTime(2026, 10, 4), adjustment: true),
      ],
      later: const [],
    );

    expect(balances, [2000, 12000, 12000, 10000, 9000, 9000]);
  });

  test('a month before takes off what came after it', () {
    final balances = dayBalances(
      accountId: 1,
      balanceNow: 9000,
      month: DateTime(2026, 9),
      today: today,
      inMonth: [_item(transfer, 300, DateTime(2026, 9, 30, 23), to: 2)],
      later: [
        _item(income, 4000, DateTime(2026, 10, 1)),
        _item(transfer, 1000, DateTime(2026, 10, 2), account: 2, to: 1),
        _item(expense, 700, DateTime(2026, 10, 2), account: 2),
      ],
    );

    expect(balances, hasLength(31));
    expect(balances.first, 4300);
    expect(balances[29], 4300);
    expect(balances.last, 4000);
  });

  test('an entry dated ahead is shown on its day', () {
    final balances = dayBalances(
      accountId: 1,
      balanceNow: 800,
      month: DateTime(2026, 10),
      today: today,
      inMonth: [_item(expense, 200, DateTime(2026, 10, 7))],
      later: const [],
    );

    expect(balances, hasLength(8));
    expect(balances[6], 1000);
    expect(balances.last, 800);
  });
}
