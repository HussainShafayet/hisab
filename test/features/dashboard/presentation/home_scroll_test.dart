import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

/// The list of Home (the other vertical scrollable is not on screen).
Finder homeList() =>
    find.byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical);

ScrollPosition position(WidgetTester tester) =>
    tester.state<ScrollableState>(homeList().first).position;

/// A phone: 360 x 780 points.
void usePhone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Enough on Home for cards of very different heights: entries, a credit card
/// with a dollar limit and a loan.
Future<void> seedHome(AppDatabase db) async {
  final b = await seedBasics(db);
  for (var i = 0; i < 12; i++) {
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: 25000 + i * 1000,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, 1 + i % 10, 9),
    );
  }
  await db.accountsDao.insertAccount(
    AccountsCompanion.insert(
      name: 'EBL CC',
      type: AccountType.creditCard,
      creditLimit: const Value(11112000),
      usdLimit: const Value(7400),
      billDueDay: const Value(20),
    ),
  );
  await db
      .into(db.debts)
      .insert(
        DebtsCompanion.insert(
          person: 'Rahim',
          direction: DebtDirection.lent,
          amount: 500000,
          openedOn: DateTime(2026, 10, 1),
        ),
      );
}

void main() {
  group('scrolling Home', () {
    for (final mode in ['advanced', 'medium', 'simple']) {
      testWithDatabase('keeps one steady length in $mode mode', (
        tester,
        db,
      ) async {
        usePhone(tester);
        await seedHome(db);
        await db.settingsDao.put('feature_mode', mode);
        await pumpAppWithDatabase(tester, db);

        // A list that builds only what is on screen guesses the height of the
        // rest, and the guess changed with every step: the scrollbar and the
        // end of the list jumped about. The whole list is built, so it does not.
        final length = position(tester).maxScrollExtent;
        expect(length, greaterThan(800));
        var before = position(tester).pixels;
        for (var step = 0; step < 12; step++) {
          await tester.drag(homeList().first, const Offset(0, -250));
          await tester.pumpAndSettle();
          final now = position(tester);
          expect(now.maxScrollExtent, closeTo(length, 1), reason: 'step $step');
          // Every drag moves the list as far as the finger went (less the 20
          // points of touch slop that start it), until the end.
          if (now.pixels < now.maxScrollExtent) {
            expect(
              now.pixels - before,
              inInclusiveRange(228, 251),
              reason: 'step $step',
            );
          }
          before = now.pixels;
        }
        expect(position(tester).pixels, closeTo(length, 1));
        expect(tester.takeException(), isNull);

        // And back up to the top.
        for (var step = 0; step < 12; step++) {
          await tester.drag(homeList().first, const Offset(0, 250));
          await tester.pumpAndSettle();
        }
        expect(position(tester).pixels, 0);
      });
    }

    testWithDatabase('a card low on Home can be reached with a fling', (
      tester,
      db,
    ) async {
      usePhone(tester);
      await seedHome(db);
      await pumpAppWithDatabase(tester, db);

      await tester.fling(homeList().first, const Offset(0, -1500), 3000);
      await tester.pumpAndSettle();

      final p = position(tester);
      expect(p.pixels, closeTo(p.maxScrollExtent, 1));
      expect(find.text('Recent'), findsWidgets);
    });
  });
}
