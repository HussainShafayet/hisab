import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

/// A cash account holding ৳30,000 at the start, and the categories.
Future<({int cash, int food, int salary})> seed(AppDatabase db) async {
  final cash = await db.accountsDao.insertAccount(
    AccountsCompanion.insert(
      name: 'Cash',
      type: AccountType.cash,
      openingBalance: const Value(3000000),
    ),
  );
  final basics = await seedBasics(db);
  return (cash: cash, food: basics.food, salary: basics.salary);
}

Future<void> addSalary(AppDatabase db, int cash, int salary, DateTime due) =>
    db.recurringDao.insertRule(
      RecurringRulesCompanion.insert(
        title: 'Salary',
        type: TransactionType.income,
        amount: 5000000,
        accountId: cash,
        categoryId: salary,
        frequency: RecurrenceFrequency.monthly,
        startDate: DateTime(2026, 1, 1),
        nextDue: due,
      ),
    );

void main() {
  // "Now" in widget tests is Sunday 11 October 2026.
  group('How long your money lasts on Home', () {
    testWithDatabase('tells the days and the day it runs out', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final s = await seed(db);
      // ৳9,000 over the 10 days since 1 Oct: ৳900 a day; ৳21,000 is left.
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 900000,
        accountId: s.cash,
        categoryId: s.food,
        date: DateTime(2026, 10, 1, 9),
      );
      await pumpAppWithDatabase(tester, db);

      expect(find.text('How long your money lasts'), findsOneWidget);
      expect(textOf(tester, 'lasts-days'), 'About 23 days');
      expect(textOf(tester, 'lasts-until'), 'Runs out around 3 Nov');
      expect(
        textOf(tester, 'lasts-rate'),
        'Counted from ৳900.00 a day, your average of the last 10 days.',
      );
      expect(find.byKey(const ValueKey('lasts-income')), findsNothing);
    });

    testWithDatabase('says the money reaches the next income', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final s = await seed(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 900000,
        accountId: s.cash,
        categoryId: s.food,
        date: DateTime(2026, 10, 1, 9),
      );
      await addSalary(db, s.cash, s.salary, DateTime(2026, 11, 1));
      await pumpAppWithDatabase(tester, db);

      expect(
        textOf(tester, 'lasts-income'),
        'Next income: Salary on 1 Nov (in 21 days).',
      );
      expect(textOf(tester, 'lasts-verdict'), 'The money lasts until then.');
    });

    testWithDatabase('says by how many days it runs out before the income', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final s = await seed(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 900000,
        accountId: s.cash,
        categoryId: s.food,
        date: DateTime(2026, 10, 1, 9),
      );
      await addSalary(db, s.cash, s.salary, DateTime(2026, 12, 1));
      await pumpAppWithDatabase(tester, db);

      expect(
        textOf(tester, 'lasts-verdict'),
        'The money runs out 28 days before it.',
      );
    });

    testWithDatabase('asks for about a week of spending first', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final s = await seed(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 50000,
        accountId: s.cash,
        categoryId: s.food,
        date: DateTime(2026, 10, 8, 9),
      );
      await pumpAppWithDatabase(tester, db);

      expect(
        textOf(tester, 'lasts-note'),
        'Write down your spending for about a week, and Taka Gelo Koi tells you '
        'how long your money lasts.',
      );
      expect(find.byKey(const ValueKey('lasts-days')), findsNothing);
    });

    testWithDatabase('stays away before anything was written down', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seed(db);
      await pumpAppWithDatabase(tester, db);

      expect(find.byKey(const ValueKey('money-lasts')), findsNothing);
    });

    testWithDatabase('can be put away from Home', (tester, db) async {
      useTallScreen(tester);
      final s = await seed(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 900000,
        accountId: s.cash,
        categoryId: s.food,
        date: DateTime(2026, 10, 1, 9),
      );
      await pumpAppWithDatabase(tester, db);
      expect(find.byKey(const ValueKey('money-lasts')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home-customize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-section-moneyLasts')));
      await tester.pumpAndSettle();
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('money-lasts')), findsNothing);
      expect((await db.settingsDao.getAll())['home_hidden'], 'moneyLasts');
    });
  });
}
