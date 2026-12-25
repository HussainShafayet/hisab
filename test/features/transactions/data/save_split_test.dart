import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late TransactionsRepository repo;
  late Basics b;

  setUp(() async {
    db = createTestDatabase();
    repo = TransactionsRepository(db);
    b = await seedBasics(db);
  });
  tearDown(() => db.close());

  TransactionInput whole() => TransactionInput(
    type: TransactionType.expense,
    amount: 1000,
    accountId: b.cash,
    categoryId: b.food,
    date: DateTime(2026, 10, 11, 12),
  );

  Future<List<TransactionRow>> rows() => db.select(db.transactions).get();

  test('saves one expense for each part', () async {
    await repo.saveSplit(whole(), [
      (categoryId: b.food, amount: 600),
      (categoryId: b.food, amount: 400),
    ]);

    expect([for (final r in await rows()) r.amount], [600, 400]);
  });

  test('an entry being edited becomes the first part', () async {
    final id = await repo.addTransaction(whole());

    await repo.saveSplit(whole(), [
      (categoryId: b.food, amount: 600),
      (categoryId: b.food, amount: 400),
    ], editId: id);

    final saved = await rows();
    expect(saved, hasLength(2));
    expect(saved.first.id, id);
    expect([for (final r in saved) r.amount], [600, 400]);
  });

  test('a part that cannot be saved saves nothing', () async {
    // The second category does not exist.
    await expectLater(
      repo.saveSplit(whole(), [
        (categoryId: b.food, amount: 600),
        (categoryId: 9999, amount: 400),
      ]),
      throwsA(anything),
    );

    expect(await rows(), isEmpty);
  });
}
