import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/dashboard/domain/quick_entries.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

final _today = DateTime(2026, 10, 20);

TransactionItem _tx(
  int id,
  int amount, {
  String note = 'Rickshaw',
  int category = 1,
  int account = 1,
  DateTime? date,
}) => TransactionItem(
  id: id,
  type: TransactionType.expense,
  amount: amount,
  accountId: account,
  accountName: 'Cash',
  date: date ?? DateTime(2026, 10, 10, 9),
  note: note,
  createdAt: DateTime(2026, 10, 10),
  categoryId: category,
  categoryName: 'Transport',
);

List<QuickEntry> _of(List<TransactionItem> items) =>
    quickEntriesOf(items, today: _today, accounts: {1}, categories: {1});

void main() {
  test('what is written three times, the most often first', () {
    final found = _of([
      for (var i = 0; i < 3; i++) _tx(i, 3000),
      for (var i = 3; i < 7; i++) _tx(i, 2000, note: 'Tea'),
      _tx(7, 12000, note: 'Lunch'),
      _tx(8, 12000, note: 'Lunch'),
    ]);

    expect(found.map((e) => (e.label, e.amount, e.count)), [
      ('Tea', 2000, 4),
      ('Rickshaw', 3000, 3),
    ]);
  });

  test('not old ones, nor on an account or category put away', () {
    expect(
      _of([for (var i = 0; i < 3; i++) _tx(i, 1, date: DateTime(2026, 5))]),
      isEmpty,
    );
    expect(_of([for (var i = 0; i < 3; i++) _tx(i, 1, account: 2)]), isEmpty);
    expect(_of([for (var i = 0; i < 3; i++) _tx(i, 1, category: 2)]), isEmpty);
  });

  test('without a note it is named after its category', () {
    final found = _of([for (var i = 0; i < 3; i++) _tx(i, 1, note: ' ')]);

    expect(found.single.label, 'Transport');
    expect(found.single.note, '');
  });
}
