import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../budget/presentation/budget_screen_test.dart'
    show openBudget, setBudget, spend;

/// What each mode offers inside the screens (step 3): the add form, the list,
/// Reports, Budget, Home, Backup, Accounts, Categories and Loans. The default
/// mode is Full, so a test that names none sees everything.
Future<void> pumpIn(WidgetTester tester, AppDatabase db, String? mode) async {
  useTallScreen(tester);
  if (mode != null) await db.settingsDao.put(PreferenceKeys.featureMode, mode);
  await pumpAppWithDatabase(tester, db);
}

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

Future<void> openAddForm(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Add transaction'));
  await tester.pumpAndSettle();
}

Finder key(String name) => find.byKey(ValueKey(name));

void main() {
  group('the add form', () {
    testWithDatabase('Light has the quick line and nothing else extra', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openAddForm(tester);

      expect(key('quick-type-field'), findsOneWidget);
      expect(key('paste-sms'), findsNothing);
      expect(key('add-several'), findsNothing);
      expect(key('more-details'), findsNothing);
    });

    testWithDatabase('Standard adds the SMS button and Add several', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openAddForm(tester);

      expect(key('paste-sms'), findsOneWidget);
      expect(key('add-several'), findsOneWidget);
      // Only the receipt is folded away: no trip and no feeling to give yet.
      await tester.tap(key('more-details'));
      await tester.pumpAndSettle();
      expect(key('receipt-add'), findsOneWidget);
      expect(find.text('Trip or event (optional)'), findsNothing);
      expect(key('feeling-need'), findsNothing);
    });

    testWithDatabase('Full has the trip and feeling fold too', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'advanced');
      await openAddForm(tester);

      expect(key('paste-sms'), findsOneWidget);
      expect(key('add-several'), findsOneWidget);
      expect(key('more-details'), findsOneWidget);
    });

    testWithDatabase('a trip that exists puts the fold back in Standard', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await db.into(db.tags).insert(TagsCompanion.insert(name: 'Cox'));
      await pumpIn(tester, db, 'medium');
      await openAddForm(tester);

      expect(key('more-details'), findsOneWidget);
    });
  });

  group('the list of transactions', () {
    Future<int> oneEntry(AppDatabase db) async {
      final b = await seedBasics(db);
      return addTransaction(
        db,
        type: TransactionType.expense,
        amount: 5000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 10, 9),
      );
    }

    testWithDatabase('Light has no filter button, Standard has', (
      tester,
      db,
    ) async {
      await oneEntry(db);
      await pumpIn(tester, db, 'simple');
      await openTab(tester, 'Transactions');
      expect(find.byTooltip('Filter'), findsNothing);
      expect(find.byTooltip('Search'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'medium');
      await openTab(tester, 'Transactions');
      expect(find.byTooltip('Filter'), findsOneWidget);
    });

    testWithDatabase('Select several comes with Full only', (tester, db) async {
      final id = await oneEntry(db);
      await pumpIn(tester, db, 'medium');
      await openTab(tester, 'Transactions');
      await tester.longPress(key('transaction-$id'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
      expect(key('action-select'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'advanced');
      await openTab(tester, 'Transactions');
      await tester.longPress(key('transaction-$id'));
      await tester.pumpAndSettle();
      expect(key('action-select'), findsOneWidget);
    });
  });

  group('Reports', () {
    Future<void> someMoney(AppDatabase db) async {
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 5000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 9, 9),
      );
      await addTransaction(
        db,
        type: TransactionType.income,
        amount: 20000,
        accountId: b.cash,
        categoryId: b.salary,
        date: DateTime(2026, 10, 8, 9),
      );
    }

    testWithDatabase('Light has the month and the expenses only', (
      tester,
      db,
    ) async {
      await someMoney(db);
      await pumpIn(tester, db, 'simple');
      await openTab(tester, 'Reports');

      expect(key('report-mode'), findsNothing);
      expect(key('pie-expense'), findsNothing);
      expect(key('pie-income'), findsNothing);
      expect(key('savings-rate'), findsNothing);
    });

    testWithDatabase('Standard has the year, the income side, savings', (
      tester,
      db,
    ) async {
      await someMoney(db);
      await pumpIn(tester, db, 'medium');
      await openTab(tester, 'Reports');

      expect(key('report-mode'), findsOneWidget);
      expect(key('pie-income'), findsOneWidget);
      expect(key('savings-rate'), findsOneWidget);
    });
  });

  group('Budget', () {
    Future<void> aBudget(AppDatabase db) async {
      final b = await seedBasics(db);
      await setBudget(db, '2026-10', 100000);
      for (var day = 1; day <= 11; day++) {
        await spend(db, b, b.food, 5000, DateTime(2026, 10, day));
      }
    }

    testWithDatabase('Light has the bar, not the pace or carry over', (
      tester,
      db,
    ) async {
      await aBudget(db);
      await pumpIn(tester, db, 'simple');
      await openBudget(tester);

      expect(key('overall-budget'), findsOneWidget);
      expect(key('overall-pace'), findsNothing);
      expect(key('overall-projection'), findsNothing);
      expect(key('rollover-switch'), findsNothing);
    });

    testWithDatabase('Standard has the pace, the month end and carry over', (
      tester,
      db,
    ) async {
      await aBudget(db);
      await pumpIn(tester, db, 'medium');
      await openBudget(tester);

      expect(key('overall-pace'), findsOneWidget);
      expect(key('overall-projection'), findsOneWidget);
      expect(key('rollover-switch'), findsOneWidget);
    });
  });

  group('Home', () {
    testWithDatabase('Can I afford it? is a Standard button', (
      tester,
      db,
    ) async {
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 1000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 9, 5),
      );
      await pumpIn(tester, db, 'simple');
      expect(key('afford-button'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'medium');
      expect(key('afford-button'), findsOneWidget);
    });
  });

  group('Backup', () {
    testWithDatabase('CSV import is a Standard row, export stays', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openFromMore(tester, 'Backup & export');
      await tester.scrollUntilVisible(
        key('export-csv'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(key('export-csv'), findsOneWidget);
      expect(key('import-csv'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'medium');
      await openFromMore(tester, 'Backup & export');
      await tester.scrollUntilVisible(
        key('import-csv'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(key('import-csv'), findsOneWidget);
    });
  });

  group('Accounts, Categories and Loans', () {
    testWithDatabase('a credit card is a Standard kind of account', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openFromMore(tester, 'Accounts');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Mobile banking'), findsOneWidget);
      expect(find.text('Credit card'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'medium');
      await openFromMore(tester, 'Accounts');
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(find.text('Credit card'), findsOneWidget);
    });

    testWithDatabase('merging categories is Full only', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openFromMore(tester, 'Categories');
      expect(key('tidy-categories'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'advanced');
      await openFromMore(tester, 'Categories');
      expect(key('tidy-categories'), findsOneWidget);
    });

    testWithDatabase('Split a bill sits on Loans only in Full', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openFromMore(tester, 'Loans');
      expect(key('split-bill'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, 'advanced');
      await openFromMore(tester, 'Loans');
      expect(key('split-bill'), findsOneWidget);
    });
  });
}
