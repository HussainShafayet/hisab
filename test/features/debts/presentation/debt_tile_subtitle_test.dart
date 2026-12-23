import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/presentation/widgets/debt_tile.dart';

Debt _debt({
  DebtDirection direction = DebtDirection.lent,
  String note = '',
  DateTime? openedOn,
}) => Debt(
  id: 1,
  person: 'Rabbi Bhai',
  direction: direction,
  amount: 10000,
  openedOn: openedOn ?? DateTime(2026, 12, 23),
  note: note,
);

void main() {
  group('the line under a person in the loan list', () {
    test('says who owes, and when it was given', () {
      expect(debtTileSubtitle(_debt()), 'Owes you · 23 Dec');
      expect(
        debtTileSubtitle(_debt(direction: DebtDirection.borrowed)),
        'You owe · 23 Dec',
      );
    });

    test('adds the note when there is one', () {
      expect(
        debtTileSubtitle(_debt(note: 'transportation')),
        'Owes you · 23 Dec · transportation',
      );
    });

    test('leaves out a note of only spaces', () {
      expect(debtTileSubtitle(_debt(note: '   ')), 'Owes you · 23 Dec');
    });

    test('tells two loans of one person apart', () {
      final first = debtTileSubtitle(_debt(openedOn: DateTime(2026, 11, 5)));
      final second = debtTileSubtitle(_debt(openedOn: DateTime(2026, 12, 23)));
      expect(first, isNot(second));
    });
  });
}
