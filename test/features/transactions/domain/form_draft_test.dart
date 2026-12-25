import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/form_draft.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

void main() {
  final savedAt = DateTime(2026, 12, 25, 21, 30);

  test('a draft reads back as it was written', () {
    final text = FormDraft(
      savedAt: savedAt,
      editId: 7,
      type: TransactionType.expense,
      amount: '1200+350',
      note: 'বাজার',
      fee: '15',
      usd: '3.50',
      accountId: 1,
      toAccountId: 2,
      categoryId: 3,
      tagId: 4,
      feeling: Feeling.want,
      day: DateTime(2026, 12, 24),
      minutes: 605,
      split: const [(categoryId: 3, amount: 100), (categoryId: 5, amount: 50)],
      smsSource: 'bkash',
      smsWalletIsTo: true,
      receiptTakenOff: true,
    ).encode();

    final draft = FormDraft.decode(text)!;
    expect(draft.encode(), text);
    expect(draft.note, 'বাজার');
    expect(draft.minutes, 605);
    expect(draft.split, [
      (categoryId: 3, amount: 100),
      (categoryId: 5, amount: 50),
    ]);
  });

  test('what is not a draft is left alone', () {
    expect(FormDraft.decode('no'), isNull);
    expect(FormDraft.decode('{}'), isNull);
  });

  test('an old draft is not brought back', () {
    final draft = FormDraft(
      savedAt: savedAt,
      type: TransactionType.expense,
      day: savedAt,
    );
    expect(draft.isFresh(savedAt.add(const Duration(hours: 2))), isTrue);
    expect(draft.isFresh(savedAt.add(const Duration(days: 2))), isFalse);
    expect(draft.isFresh(savedAt.subtract(const Duration(hours: 1))), isFalse);
  });
}
