import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/widgets/money_form_field.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart' show insertTestCategory;

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

Finder key(String name) => find.byKey(ValueKey(name));

/// A debit card endorsed for $300 on 1 March 2026, starting again every year.
/// Today in the tests is 11 October 2026.
Future<int> debitCard(
  AppDatabase db, {
  String name = 'City debit',
  int limit = 30000,
  DollarReset reset = DollarReset.yearly,
  DateTime? start,
  int? usedBefore,
}) => db.accountsDao.insertAccount(
  AccountsCompanion.insert(
    name: name,
    type: AccountType.card,
    usdLimit: Value(limit),
    usdReset: Value(reset),
    usdCycleStart: Value(
      reset.hasPeriod ? (start ?? DateTime(2026, 3, 1)) : null,
    ),
    usdUsedBefore: Value(usedBefore),
  ),
);

/// An entry on [account] with [cents] dollars written beside the taka.
Future<void> spendUsd(
  AppDatabase db,
  int account,
  int categoryId,
  int cents, {
  DateTime? on,
  TransactionType type = TransactionType.expense,
}) async {
  await db.transactionsDao.insertTransaction(
    TransactionsCompanion.insert(
      type: type,
      amount: 100000,
      accountId: account,
      categoryId: Value(categoryId),
      date: on ?? DateTime(2026, 10, 5, 9),
      usdAmount: Value(cents),
    ),
  );
}

Future<void> openAccountForm(WidgetTester tester) async {
  await openFromMore(tester, 'Accounts');
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
}

void main() {
  group('the account form', () {
    testWithDatabase(
      'a debit card has a dollar allowance, and how it starts again',
      (tester, db) async {
        useTallScreen(tester);
        await pumpAppWithDatabase(tester, db);
        await openAccountForm(tester);
        expect(key('usd-limit'), findsNothing);

        await tester.tap(key('type-card'));
        await tester.pumpAndSettle();
        expect(find.text('Dollar allowance (optional)'), findsOneWidget);
        // Nothing more until there is an amount.
        expect(key('usd-reset'), findsNothing);

        await tester.enterText(
          find.widgetWithText(TextFormField, 'Dollar allowance (optional)'),
          '300',
        );
        await tester.pumpAndSettle();

        expect(key('usd-reset'), findsOneWidget);
        expect(find.text('Every year'), findsWidgets);
        expect(key('usd-endorsed-on'), findsOneWidget);
        expect(key('usd-used-before'), findsOneWidget);
        expect(
          find.textContaining('Starts again every year on'),
          findsOneWidget,
        );
      },
    );

    testWithDatabase('saves the allowance, the day and what was used', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openAccountForm(tester);

      await tester.tap(key('type-card'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Name'),
        'Visa debit',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Dollar allowance (optional)'),
        '300',
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(
          TextFormField,
          'Already used in this period (optional)',
        ),
        '20',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add account'));
      await tester.pumpAndSettle();

      final card = (await db.accountsDao.getAll()).firstWhere(
        (a) => a.name == 'Visa debit',
      );
      expect(card.type, AccountType.card);
      expect(card.usdLimit, 30000);
      expect(card.usdReset, DollarReset.yearly);
      expect(card.usdCycleStart, DateTime(2026, 10, 11));
      expect(card.usdUsedBefore, 2000);
    });

    testWithDatabase('a credit card starts again when its bill is paid', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openAccountForm(tester);

      await tester.tap(key('type-creditCard'));
      await tester.pumpAndSettle();
      expect(find.text('Limit in dollars (optional)'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Limit in dollars (optional)'),
        '74',
      );
      await tester.pumpAndSettle();

      expect(find.text('When the bill is paid'), findsWidgets);
      expect(key('usd-endorsed-on'), findsNothing);
      expect(key('usd-used-before'), findsNothing);

      await tester.tap(key('usd-reset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Every month').last);
      await tester.pumpAndSettle();

      expect(key('usd-endorsed-on'), findsOneWidget);
      expect(key('usd-used-before'), findsOneWidget);
      expect(find.textContaining('Starts again on day 11'), findsOneWidget);
    });

    testWithDatabase('a bank account has no dollar limit', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openAccountForm(tester);

      await tester.tap(key('type-bank'));
      await tester.pumpAndSettle();

      expect(key('usd-limit'), findsNothing);
    });
  });

  group('the wallet card', () {
    testWithDatabase(
      'shows what is left of the allowance and when it starts again',
      (tester, db) async {
        useTallScreen(tester);
        final id = await debitCard(db);
        final b = await seedBasics(db);
        await spendUsd(db, id, b.food, 5000);
        await pumpAppWithDatabase(tester, db);
        await openFromMore(tester, 'Accounts');

        expect(textOf(tester, 'dollar-left-$id'), '\$250.00 left of \$300.00');
        expect(textOf(tester, 'dollar-resets-$id'), 'Starts again in 141 days');
      },
    );

    testWithDatabase('counts what was used before, and takes a refund off', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db, usedBefore: 2000);
      final b = await seedBasics(db);
      final refund = await insertTestCategory(
        db,
        name: 'Refund',
        type: CategoryType.income,
      );
      await spendUsd(db, id, b.food, 5000);
      await spendUsd(
        db,
        id,
        refund,
        1000,
        on: DateTime(2026, 10, 6, 9),
        type: TransactionType.income,
      );
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');

      // 20 before + 50 spent - 10 refunded = 60 used.
      expect(textOf(tester, 'dollar-left-$id'), '\$240.00 left of \$300.00');
    });

    testWithDatabase('an entry of an earlier period is not counted', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db);
      final b = await seedBasics(db);
      await spendUsd(db, id, b.food, 9000, on: DateTime(2026, 2, 20, 9));
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');

      expect(textOf(tester, 'dollar-left-$id'), '\$300.00 left of \$300.00');
    });

    testWithDatabase('says so when the allowance is passed', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db, limit: 2000);
      final b = await seedBasics(db);
      await spendUsd(db, id, b.food, 2500);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');

      expect(
        textOf(tester, 'dollar-left-$id'),
        'Over the dollar allowance by \$5.00',
      );
    });

    testWithDatabase('a card that never starts again says nothing of a date', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db, reset: DollarReset.never);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');

      expect(key('dollar-left-$id'), findsOneWidget);
      expect(key('dollar-resets-$id'), findsNothing);
    });

    testWithDatabase(
      'a credit line has no bar, an allowance on a credit card has',
      (tester, db) async {
        useTallScreen(tester);
        final line = await db.accountsDao.insertAccount(
          AccountsCompanion.insert(
            name: 'EBL',
            type: AccountType.creditCard,
            creditLimit: const Value(11120000),
            usdLimit: const Value(7400),
          ),
        );
        final allowance = await db.accountsDao.insertAccount(
          AccountsCompanion.insert(
            name: 'Visa',
            type: AccountType.creditCard,
            creditLimit: const Value(5000000),
            usdLimit: const Value(30000),
            usdReset: const Value(DollarReset.yearly),
            usdCycleStart: Value(DateTime(2026, 3, 1)),
          ),
        );
        await seedBasics(db);
        await pumpAppWithDatabase(tester, db);
        await openFromMore(tester, 'Accounts');

        expect(textOf(tester, 'card-limits-$line'), contains('\$74.00'));
        expect(key('dollar-allowance-$line'), findsNothing);
        expect(key('dollar-allowance-$allowance'), findsOneWidget);
        expect(key('card-limits-$allowance'), findsNothing);
      },
    );
  });

  group('the account page', () {
    testWithDatabase('shows the allowance, what is used and the period', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db);
      final b = await seedBasics(db);
      await spendUsd(db, id, b.food, 5000);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');
      await tester.tap(find.text('City debit').first);
      await tester.pumpAndSettle();

      expect(key('dollar-allowance-details'), findsOneWidget);
      expect(textOf(tester, 'allowance-limit'), '\$300.00');
      expect(textOf(tester, 'allowance-used'), '\$50.00');
      expect(textOf(tester, 'allowance-left'), '\$250.00');
      expect(textOf(tester, 'allowance-period'), '1 Mar 2026 to 28 Feb 2027');
      expect(textOf(tester, 'allowance-days'), 'In 141 days');
    });

    testWithDatabase('a plain account has no such box', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Accounts');
      await tester.tap(find.text('Cash').first);
      await tester.pumpAndSettle();

      expect(key('dollar-allowance-details'), findsNothing);
    });
  });

  group('the add form', () {
    testWithDatabase('says how many dollars are left after this entry', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await debitCard(db);
      final b = await seedBasics(db);
      await spendUsd(db, 1, b.food, 5000);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await typeAmount(tester, '3050');
      await showDollars(tester);
      await tester.enterText(key('usd-field'), '25');
      await tester.pump();

      expect(
        textOf(tester, 'usd-allowance-after'),
        'Dollars left after this: \$225.00',
      );
    });

    testWithDatabase('warns when the entry goes over the allowance', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await debitCard(db, limit: 2000);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await typeAmount(tester, '3050');
      await showDollars(tester);
      await tester.enterText(key('usd-field'), '25');
      await tester.pump();

      expect(
        textOf(tester, 'usd-allowance-after'),
        'Over the dollar allowance by \$5.00',
      );
    });

    testWithDatabase('says nothing for a date outside the period', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await debitCard(db, start: DateTime(2026, 10, 12));
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await typeAmount(tester, '3050');
      await showDollars(tester);
      await tester.enterText(key('usd-field'), '25');
      await tester.pump();
      expect(key('usd-allowance-after'), findsOneWidget);

      // Yesterday is the period before the one that starts tomorrow.
      await tester.tap(key('date-yesterday'));
      await tester.pumpAndSettle();
      expect(key('usd-allowance-after'), findsOneWidget);
    });

    testWithDatabase('saves the dollars on a cash account', (tester, db) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await typeAmount(tester, '1250');
      await showDollars(tester);
      await tester.enterText(key('usd-field'), '10');
      await tester.pump();
      expect(find.text('About ৳125.00 for each dollar.'), findsOneWidget);
      await chooseCategory(tester, b.food);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final rows = await db.transactionsDao.getAll();
      expect(rows.single.usdAmount, 1000);
    });

    testWithDatabase('Light and Standard keep the dollar field away', (
      tester,
      db,
    ) async {
      for (final mode in ['simple', 'medium']) {
        useTallScreen(tester);
        await db.settingsDao.put(PreferenceKeys.featureMode, mode);
        await pumpAppWithDatabase(tester, db);
        await openAddForm(tester);
        expect(key('usd-field'), findsNothing, reason: mode);
        expect(key('usd-add'), findsNothing, reason: mode);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    });
  });

  group('the dollar box of the add form', () {
    testWithDatabase('waits behind a button on every kind of account', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await debitCard(db);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      expect(key('usd-field'), findsNothing);
      expect(find.text('Paid in dollars?'), findsOneWidget);

      await tester.tap(key('usd-add'));
      await tester.pumpAndSettle();

      expect(key('usd-field'), findsOneWidget);
      expect(key('usd-add'), findsNothing);
    });

    testWithDatabase('asks about a refund in its own words', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();

      expect(find.text('Refunded in dollars?'), findsOneWidget);
    });

    testWithDatabase('the close button folds it away and forgets the dollars', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);
      await showDollars(tester);
      await tester.enterText(key('usd-field'), '25');
      await tester.pump();

      await tester.tap(key('usd-close'));
      await tester.pumpAndSettle();

      expect(key('usd-field'), findsNothing);
      expect(key('usd-add'), findsOneWidget);
      await showDollars(tester);
      expect(
        tester.widget<MoneyFormField>(key('usd-field')).controller.text,
        isEmpty,
      );
    });

    testWithDatabase('an entry that already has dollars shows them', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final id = await debitCard(db);
      final b = await seedBasics(db);
      await spendUsd(db, id, b.food, 2500);
      await pumpAppWithDatabase(tester, db);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Transactions'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ListTile).first);
      await tester.pumpAndSettle();

      expect(key('usd-field'), findsOneWidget);
      expect(
        tester.widget<MoneyFormField>(key('usd-field')).controller.text,
        '25',
      );
    });
  });
}
