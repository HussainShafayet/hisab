import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/investments/domain/investment_facts.dart';
import 'package:hishab/features/reports/data/reports_repository.dart';

import '../../../helpers/test_database.dart';

final september = DateTime(2026, 9, 10);
final october = DateTime(2026, 10, 5);
final now = DateTime(2026, 10, 11, 14, 30);

void main() {
  late AppDatabase db;
  late InvestmentsRepository repo;
  late int cash;
  late int farm;

  setUp(() async {
    db = createTestDatabase();
    repo = InvestmentsRepository(db);
    cash = await insertTestAccount(db, name: 'Cash');
    farm = await repo.createInvestment(name: 'Farm', startedOn: september);
  });
  tearDown(() => db.close());

  Future<int> profit(int amount, {int? account, DateTime? date}) =>
      repo.addEntry(
        farm,
        kind: InvestmentEntryKind.profit,
        amount: amount,
        date: date ?? september,
        accountId: account,
      );

  Future<int> share(int source, int amount, {int? account}) => repo.shareProfit(
    source,
    amount: amount,
    date: october,
    note: 'Karim',
    accountId: account,
  );

  Future<int> balance() async => (await AccountsRepository(
    db,
  ).watchAccounts().first).firstWhere((a) => a.account.id == cash).balance;

  Future<(int, int)> totals(DateTime month) async {
    final sums = await ReportsRepository(db).totals(monthRange(month));
    return (sums.income, sums.expense);
  }

  Future<InvestmentItem> item() async => (await repo.getInvestment(farm))!;

  test(
    'a share leaves the account and is neither spending nor income',
    () async {
      final source = await profit(300000, account: cash);

      await share(source, 300000, account: cash);

      expect(await balance(), 0);
      expect(await totals(september), (0, 0));
      expect(await totals(october), (0, 0));
      final farmNow = await item();
      expect(farmNow.profit, 300000);
      expect(farmNow.shared, 300000);
      expect(farmNow.ownProfit, 0);
      expect(farmNow.totalReturn, 0);
      expect(await repo.watchEntries(farm).first, hasLength(2));
    },
  );

  test('a part of a profit leaves the rest as income of its month', () async {
    final source = await profit(500000, account: cash);

    await share(source, 300000, account: cash);

    expect(await balance(), 200000);
    expect(await totals(september), (200000, 0));
  });

  test('removing the share makes it income again', () async {
    final source = await profit(500000, account: cash);
    final paid = await share(source, 300000, account: cash);

    await repo.deleteEntry(paid);

    expect(await balance(), 500000);
    expect(await totals(september), (500000, 0));
    expect((await item()).shared, 0);
    expect(await db.transactionsDao.getAll(), hasLength(1));
  });

  test('shares can be removed in any order', () async {
    final source = await profit(500000, account: cash);
    final first = await share(source, 200000, account: cash);
    final rest = await share(source, 300000, account: cash);
    expect(await totals(september), (0, 0));

    await repo.deleteEntry(first);
    expect(await totals(september), (200000, 0));
    await repo.deleteEntry(rest);

    expect(await totals(september), (500000, 0));
    expect(await balance(), 500000);
    expect(await db.transactionsDao.getAll(), hasLength(1));
  });

  test('a share that moves no account still comes off income', () async {
    final source = await profit(300000, account: cash);

    await share(source, 100000);

    expect(await balance(), 300000);
    expect(await totals(september), (200000, 0));
  });

  test('a share of a profit that was only recorded can be paid', () async {
    final source = await profit(300000);

    final paid = await share(source, 100000, account: cash);

    expect(await balance(), -100000);
    expect(await totals(september), (0, 0));
    expect(await totals(october), (0, 0));
    await repo.deleteEntry(paid);
    expect(await balance(), 0);
  });

  test('no more than what is left of the profit can be shared', () async {
    final source = await profit(300000, account: cash);
    await share(source, 200000);

    await expectLater(
      share(source, 100001),
      throwsA(isA<ValidationException>()),
    );
    await expectLater(share(source, 0), throwsA(isA<ValidationException>()));
    expect((await item()).shared, 200000);
  });

  test('only a profit can be shared', () async {
    final putIn = await repo.addEntry(
      farm,
      kind: InvestmentEntryKind.putIn,
      amount: 100000,
      date: september,
    );

    await expectLater(share(putIn, 100), throwsA(isA<ValidationException>()));
  });

  test('a profit with a share cannot be removed first', () async {
    final source = await profit(300000, account: cash);
    await share(source, 100000, account: cash);

    await expectLater(
      repo.deleteEntry(source),
      throwsA(isA<ValidationException>()),
    );
    expect(await repo.watchEntries(farm).first, hasLength(2));
  });

  test('deleting the investment removes every change it made', () async {
    final source = await profit(500000, account: cash);
    await share(source, 300000, account: cash);

    await repo.deleteInvestment(farm);

    expect(await balance(), 0);
    expect(await db.transactionsDao.getAll(), isEmpty);
  });

  test('the shareable profits say what is left of each', () async {
    final first = await profit(300000);
    final second = await profit(100000);
    await share(first, 200000);
    await share(second, 100000);

    final left = shareableProfits(await repo.watchEntries(farm).first);

    expect([for (final p in left) (p.entry.id, p.left)], [(first, 100000)]);
  });

  test('the monthly profit loses the share in the profit month', () async {
    final source = await profit(300000);
    await share(source, 100000);

    final months = profitByMonth(
      await repo.watchEntries(farm).first,
      today: now,
      months: 2,
    );

    expect([for (final m in months) m.amount], [200000, 0]);
  });

  test('a backup keeps the shares, and they can still be removed', () async {
    final source = await profit(500000, account: cash);
    final paid = await share(source, 300000, account: cash);
    final data = await BackupRepository(db).buildBackup(now);

    final other = createTestDatabase();
    addTearDown(other.close);
    await BackupRepository(other).restore(BackupData.decode(data.encode()));
    await InvestmentsRepository(other).deleteEntry(paid);

    final sums = await ReportsRepository(other).totals(monthRange(september));
    expect(sums.income, 500000);
  });
}
