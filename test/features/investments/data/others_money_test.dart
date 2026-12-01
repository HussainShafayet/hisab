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

final day = DateTime(2026, 10, 5);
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
    farm = await repo.createInvestment(name: 'Farm', startedOn: day);
  });
  tearDown(() => db.close());

  Future<int> add(
    InvestmentEntryKind kind,
    int amount, {
    String note = '',
    int? account,
  }) => repo.addEntry(
    farm,
    kind: kind,
    amount: amount,
    date: day,
    note: note,
    accountId: account,
  );

  Future<int> putIn(int amount) => add(InvestmentEntryKind.putIn, amount);
  Future<int> theirs(int amount, {String name = 'Karim', int? account}) =>
      add(InvestmentEntryKind.othersIn, amount, note: name, account: account);
  Future<int> giveBack(int amount, {String name = 'Karim', int? account}) =>
      add(InvestmentEntryKind.othersBack, amount, note: name, account: account);
  Future<int> takeBack(int amount) => add(InvestmentEntryKind.takeBack, amount);

  Future<InvestmentItem> item() async => (await repo.getInvestment(farm))!;

  Future<int> balance() async => (await AccountsRepository(
    db,
  ).watchAccounts().first).firstWhere((a) => a.account.id == cash).balance;

  /// Put in, taken back and still in, of your own money.
  Future<(int, int, int)> own() async {
    final i = await item();
    return (i.ownPutIn, i.ownTakenBack, i.ownStillIn);
  }

  test('their part is not counted as yours', () async {
    await putIn(1000000);
    await theirs(300000);

    final i = await item();
    expect(i.putIn, 1000000);
    expect(i.othersHeld, 300000);
    expect(await own(), (700000, 0, 700000));
    expect(i.ownValue, 700000);
    expect(i.totalReturn, 0);
    expect(investmentTotals([i]).putIn, 700000);
  });

  test('the percent is on your own money', () async {
    await putIn(1000000);
    await theirs(500000);
    await add(InvestmentEntryKind.profit, 50000);

    final i = await item();
    expect(i.roiPercent, 10);
    expect(factsOf(i, today: now).recoveredPercent, 10);
  });

  test('taken back and handed back leaves your money as it was', () async {
    await putIn(1000000);
    await theirs(300000);

    await takeBack(300000);
    await giveBack(300000);

    expect((await item()).othersHeld, 0);
    expect(await own(), (700000, 0, 700000));
    expect((await item()).totalReturn, 0);
  });

  test('handing back from your own pocket makes that part yours', () async {
    await putIn(1000000);
    await theirs(300000);

    await giveBack(300000);

    expect(await own(), (1000000, 0, 1000000));
    expect((await item()).totalReturn, 0);
  });

  test('all taken out waits to be handed back', () async {
    await putIn(1000000);
    await theirs(300000);

    await takeBack(1000000);

    expect(await own(), (700000, 700000, 0));
    expect((await item()).othersHeld, 300000);
  });

  test('moving an account is neither income nor spending', () async {
    await putIn(1000000);
    final marked = await theirs(300000, account: cash);
    expect(await balance(), 300000);
    await giveBack(100000, account: cash);

    expect(await balance(), 200000);
    final sums = await ReportsRepository(db).totals(monthRange(day));
    expect((sums.income, sums.expense), (0, 0));
    await expectLater(
      repo.deleteEntry(marked),
      throwsA(isA<ValidationException>()),
    );
  });

  test('no more can be marked than is in it', () async {
    await putIn(100000);
    await theirs(60000);

    await expectLater(
      theirs(40001, name: 'Rahim'),
      throwsA(isA<ValidationException>()),
    );
    await theirs(40000, name: 'Rahim');
  });

  test('needs a name, and hands back only what is theirs', () async {
    await putIn(100000);
    await expectLater(
      theirs(100, name: '  '),
      throwsA(isA<ValidationException>()),
    );
    await theirs(50000);

    await expectLater(giveBack(50001), throwsA(isA<ValidationException>()));
    await expectLater(
      giveBack(1, name: 'Rahim'),
      throwsA(isA<ValidationException>()),
    );
  });

  test('names are matched without minding spaces or capitals', () async {
    await putIn(100000);
    await theirs(20000);
    await theirs(10000, name: ' karim ');
    await giveBack(25000, name: 'KARIM');

    final owners = othersMoney(
      (await db.investmentsDao.getEntries(farm)).map(
        (e) => InvestmentEntry(
          id: e.id,
          investmentId: e.investmentId,
          kind: e.kind,
          amount: e.amount,
          date: e.date,
          note: e.note,
        ),
      ),
    );
    expect(owners, [(person: 'Karim', held: 5000)]);
  });

  test('a backup keeps them', () async {
    await putIn(1000000);
    await theirs(300000, account: cash);
    final data = await BackupRepository(db).buildBackup(now);

    final other = createTestDatabase();
    addTearDown(other.close);
    await BackupRepository(other).restore(BackupData.decode(data.encode()));

    final restored = await InvestmentsRepository(other).getInvestment(farm);
    expect(restored!.othersHeld, 300000);
  });
}
