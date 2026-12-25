// One person with years of entries: how long do the reads behind the main
// screens take, and is the money still right? In memory, on this computer; a
// cheap phone is several times slower. Small by default. For more:
//
//   STRESS_ENTRIES=50000 flutter test test/stress/many_entries_test.dart
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/dashboard/data/dashboard_repository.dart';
import 'package:hishab/features/reports/data/reports_repository.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../helpers/test_database.dart';

void main() {
  final asked = int.tryParse(Platform.environment['STRESS_ENTRIES'] ?? '');
  final count = asked ?? 2000;

  test('$count entries over five years', () async {
    final db = createTestDatabase(seedDefaults: true);
    addTearDown(db.close);
    final random = Random(7);
    final now = DateTime(2026, 12, 25, 12);
    final accountId = await insertTestAccount(db, name: 'Busy');
    final categories = [
      for (final c in await db.categoriesDao.getAll())
        if (c.type == CategoryType.expense) c.id,
    ];
    var spent = 0;
    await db.batch((batch) {
      batch.insertAll(db.transactions, [
        for (var i = 0; i < count; i++)
          () {
            final amount = 1 + random.nextInt(100000);
            spent += amount;
            return TransactionsCompanion.insert(
              type: TransactionType.expense,
              amount: amount,
              accountId: accountId,
              categoryId: Value(categories[random.nextInt(categories.length)]),
              date: now.subtract(
                Duration(minutes: random.nextInt(5 * 365 * 24 * 60)),
              ),
              note: Value('Entry $i'),
            );
          }(),
      ]);
    });

    final took = <String, int>{};
    Future<T> timed<T>(String what, Future<T> Function() read) async {
      final watch = Stopwatch()..start();
      final result = await read();
      took[what] = watch.elapsedMilliseconds;
      return result;
    }

    final entries = TransactionsRepository(db);
    final reports = ReportsRepository(db);
    final total = await timed(
      'balances',
      () => AccountsRepository(db).totalBalance(),
    );
    expect(total, -spent);
    await timed('Home', () => DashboardRepository(db).load(now));
    final month = monthRange(now);
    await timed('one month of entries', () {
      return entries.getBetween(month.start, month.end);
    });
    final all = await timed('all entries', () {
      return entries.getBetween(DateTime(2020), DateTime(2028));
    });
    expect(all, hasLength(count));
    await timed('month report', () => reports.loadReport(month));
    await timed('year report', () => reports.loadReport(yearRange(2026)));
    final text = await timed('make a backup', () async {
      return (await BackupRepository(db).buildBackup(now)).encode();
    });
    final other = createTestDatabase();
    addTearDown(other.close);
    await timed('restore it', () {
      return BackupRepository(other).restore(BackupData.decode(text));
    });
    expect(await AccountsRepository(other).totalBalance(), -spent);

    if (asked != null) {
      // ignore: avoid_print
      print('$count entries, ms: $took; backup ${text.length ~/ 1024} KB');
    }
  }, timeout: Timeout.none);
}
