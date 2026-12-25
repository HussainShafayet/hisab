import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/reports/data/reports_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ReportsRepository repo;
  late int cash;
  late int outside;
  late int food;
  late int salary;
  final now = DateTime(2026, 10, 11, 12);

  setUp(() async {
    db = createTestDatabase();
    repo = ReportsRepository(db);
    cash = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Cash',
        type: AccountType.cash,
        openingBalance: const Value(100000),
      ),
    );
    outside = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Not counted',
        type: AccountType.bank,
        includeInTotal: const Value(false),
      ),
    );
    food = await insertTestCategory(db, name: 'Food');
    salary = await insertTestCategory(
      db,
      name: 'Salary',
      type: CategoryType.income,
    );
  });
  tearDown(() => db.close());

  Future<void> add(
    TransactionType type,
    int amount,
    DateTime date, {
    int? from,
    int? to,
  }) => addTransaction(
    db,
    type: type,
    amount: amount,
    accountId: from ?? cash,
    toAccountId: to,
    categoryId: switch (type) {
      TransactionType.income => salary,
      TransactionType.expense => food,
      TransactionType.transfer => null,
    },
    date: date,
  );

  Future<List<(int, int)>> history() async => [
    for (final p in await repo.balanceHistory(now)) (p.month.month, p.balance),
  ];

  test('nothing without an entry', () async {
    expect(await history(), isEmpty);
  });

  test('the balance at the end of each month, the last one is now', () async {
    await add(TransactionType.income, 50000, DateTime(2026, 8, 5));
    await add(TransactionType.expense, 20000, DateTime(2026, 8, 31, 23, 59));
    await add(TransactionType.expense, 30000, DateTime(2026, 9));
    await add(TransactionType.expense, 5000, DateTime(2026, 10, 10));

    expect(await history(), [(8, 130000), (9, 100000), (10, 95000)]);
    expect(
      (await repo.balanceHistory(now)).last.balance,
      await AccountsRepository(db).totalBalance(),
    );
  });

  test('money moved out of the counted accounts lowers it, money moved '
      'between them does not', () async {
    final bkash = await insertTestAccount(db, name: 'bKash');
    await add(TransactionType.income, 10000, DateTime(2026, 8, 5));
    await add(
      TransactionType.transfer,
      40000,
      DateTime(2026, 9, 5),
      to: outside,
    );
    await add(TransactionType.transfer, 7000, DateTime(2026, 9, 6), to: bkash);
    await add(
      TransactionType.transfer,
      15000,
      DateTime(2026, 10, 5),
      from: outside,
      to: cash,
    );

    expect(await history(), [(8, 110000), (9, 70000), (10, 85000)]);
  });

  test('no more than six months', () async {
    await add(TransactionType.expense, 100, DateTime(2025));
    final points = await history();
    expect(points.map((p) => p.$1), [5, 6, 7, 8, 9, 10]);
  });
}
