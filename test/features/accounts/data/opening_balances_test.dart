import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late AccountsRepository repo;

  setUp(() {
    db = createTestDatabase();
    repo = AccountsRepository(db);
  });
  tearDown(() => db.close());

  Future<Map<String, int>> balances() async => {
    for (final a in await repo.watchAccounts().first) a.account.name: a.balance,
  };

  test('sets the start of unused wallets and marks the step done', () async {
    final cash = await insertTestAccount(db, name: 'Cash');
    final bank = await insertTestAccount(
      db,
      name: 'Bank',
      type: AccountType.bank,
    );

    await repo.setOpeningBalances({cash: 24600, bank: -5000});

    expect(await balances(), {'Cash': 24600, 'Bank': -5000});
    expect((await db.settingsDao.getAll())[walletsSetKey], 'true');
    expect(isDeviceSetting(walletsSetKey), isTrue);
  });

  test('refuses an account in use, and changes none', () async {
    final b = await seedBasics(db);
    await addTransaction(
      db,
      type: TransactionType.transfer,
      amount: 100,
      accountId: b.cash,
      toAccountId: b.bkash,
      date: DateTime(2026, 10, 5),
    );
    final bank = await insertTestAccount(db, name: 'Bank');
    expect(await repo.idsWithEntries(), {b.cash, b.bkash});

    await expectLater(
      repo.setOpeningBalances({bank: 500, b.bkash: 500}),
      throwsValidation('cannot be set here'),
    );
    expect((await balances())['Bank'], 0);
  });

  test('refuses a credit card', () async {
    final card = await insertTestAccount(
      db,
      name: 'Visa',
      type: AccountType.creditCard,
    );

    await expectLater(
      repo.setOpeningBalances({card: 500}),
      throwsValidation('cannot be set here'),
    );
  });
}
