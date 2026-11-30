import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/data/balance_audit_repository.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';

import '../../../helpers/test_database.dart';

final _at = DateTime(2026, 10, 11, 12);

void main() {
  late AppDatabase db;
  late BalanceAuditRepository repo;
  late int cash;

  setUp(() async {
    db = createTestDatabase();
    repo = BalanceAuditRepository(db);
    cash = await insertTestAccount(db, name: 'Cash');
  });
  tearDown(() => db.close());

  Future<int> balance() async {
    final accounts = await AccountsRepository(db).watchAccounts().first;
    return accounts.single.balance;
  }

  test('a check keeps what was counted against what was written', () async {
    final audit = await repo.check(cash, counted: 24600, at: _at);

    expect(audit.expected, 0);
    expect(audit.adjusted, isFalse);
    expect(await balance(), 0);
    expect((await repo.getAll(cash)).single.counted, 24600);
  });

  test('adjusting writes the correction and the check together', () async {
    final audit = await repo.check(cash, counted: 24600, at: _at, adjust: true);

    expect(audit.adjusted, isTrue);
    expect(await balance(), 24600);
  });

  test('adjusting a matching count writes no correction', () async {
    await repo.check(cash, counted: 0, at: _at, adjust: true);

    expect((await repo.getAll(cash)).single.adjusted, isFalse);
    expect(await db.transactionsDao.getAll(), isEmpty);
  });

  test('an account that is gone is refused, and nothing is saved', () async {
    await expectLater(
      repo.check(999, counted: 1, at: _at),
      throwsValidation('Account not found'),
    );
    expect(await repo.getAll(999), isEmpty);
  });

  test('the checks travel in a backup', () {
    expect(isDeviceSetting(balanceAuditKey(1)), isFalse);
  });
}
