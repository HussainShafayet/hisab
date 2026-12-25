import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/transactions/domain/entry_step.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

void main() {
  EntryStep step({
    TransactionType type = TransactionType.expense,
    int? amount = 100,
    int? account = 1,
    int? to,
    int? category,
    bool split = false,
  }) => nextEntryStep(
    type: type,
    amount: amount,
    accountId: account,
    toAccountId: to,
    categoryId: category,
    isSplit: split,
  );

  test('asks for one thing after another', () {
    expect(step(amount: null), EntryStep.amount);
    expect(step(amount: 0, account: null), EntryStep.amount);
    expect(step(amount: -5, category: 2), EntryStep.amount);
    expect(step(account: null), EntryStep.account);
    expect(step(), EntryStep.category);
    expect(step(category: 2), EntryStep.ready);
  });

  test('a split has its categories already', () {
    expect(step(split: true), EntryStep.ready);
  });

  test('a transfer needs the other account and no category', () {
    const transfer = TransactionType.transfer;
    expect(step(type: transfer), EntryStep.toAccount);
    expect(step(type: transfer, to: 2), EntryStep.ready);
  });
}
