import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/transactions/domain/expense_split.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

TransactionInput whole(int amount, {int? usd}) => TransactionInput(
  type: TransactionType.expense,
  amount: amount,
  accountId: 1,
  categoryId: 9,
  date: DateTime(2026, 10, 11, 12),
  note: 'Shwapno',
  usdAmount: usd,
  tagId: 4,
  feeling: Feeling.need,
);

void main() {
  test('each part is the whole with its own category and amount', () {
    final parts = splitInputs(whole(1000), [
      (categoryId: 1, amount: 700),
      (categoryId: 2, amount: 300),
    ]);

    expect([for (final p in parts) p.categoryId], [1, 2]);
    expect([for (final p in parts) p.amount], [700, 300]);
    for (final p in parts) {
      expect(p.note, 'Shwapno');
      expect(p.tagId, 4);
      expect(p.feeling, Feeling.need);
      expect(p.accountId, 1);
      expect(p.usdAmount, isNull);
    }
  });

  test('dollars are shared to the cent', () {
    final parts = splitInputs(whole(1000, usd: 100), [
      (categoryId: 1, amount: 333),
      (categoryId: 2, amount: 333),
      (categoryId: 3, amount: 334),
    ]);

    final usd = [for (final p in parts) p.usdAmount!];
    expect(usd.reduce((a, b) => a + b), 100);
    expect(usd, everyElement(inInclusiveRange(33, 34)));
  });

  test('a part too small for a cent has no dollars', () {
    final parts = splitInputs(whole(100000, usd: 1), [
      (categoryId: 1, amount: 10),
      (categoryId: 2, amount: 99990),
    ]);

    expect([for (final p in parts) p.usdAmount], [null, 1]);
  });

  test('refuses parts that do not make the whole', () {
    void refused(List<SplitPart> parts) => expect(
      () => splitInputs(whole(1000), parts),
      throwsA(isA<ValidationException>()),
    );

    refused([(categoryId: 1, amount: 1000)]);
    refused([(categoryId: 1, amount: 700), (categoryId: 2, amount: 200)]);
    refused([(categoryId: 1, amount: 1000), (categoryId: 2, amount: 0)]);
  });
}
