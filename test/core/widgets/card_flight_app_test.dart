// Every card that should fly to its page does so in the real app. A page that
// loads its own data first has no card in its first frame, and then nothing
// flies.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/debts/domain/debt.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

void main() {
  void motionOn(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();
  }

  Future<void> wait(WidgetTester tester) async {
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Taps [card] and says whether [tag] was seen on its way, there and back.
  Future<void> expectFlight(
    WidgetTester tester,
    Finder card,
    String tag,
  ) async {
    motionOn(tester);
    await wait(tester);
    final flying = find.byKey(ValueKey('flying-$tag'));

    Future<bool> seen() async {
      var saw = false;
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 30));
        saw = saw || flying.evaluate().isNotEmpty;
      }
      return saw;
    }

    await tester.tap(card);
    expect(await seen(), isTrue, reason: '$tag flies to the page');
    await wait(tester);
    expect(flying, findsNothing);
    await tester.binding.handlePopRoute();
    expect(await seen(), isTrue, reason: '$tag flies back');
    await wait(tester);
    expect(tester.takeException(), isNull);
  }

  testWithDatabase('an account, from Accounts', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openFromMore(tester, 'Accounts');
    await expectFlight(
      tester,
      find.byKey(ValueKey('account-card-${b.cash}')),
      'account-${b.cash}',
    );
  });

  testWithDatabase('an account, from the wallets on Home', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await expectFlight(
      tester,
      find.byWidgetPredicate((w) => w is Hero && w.tag == 'account-${b.cash}'),
      'account-${b.cash}',
    );
  });

  testWithDatabase('a wallet on Home opens the account, not its form', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await tester.tap(
      find.byWidgetPredicate((w) => w is Hero && w.tag == 'account-${b.cash}'),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('detail-card')), findsOneWidget);
  });

  testWithDatabase('a loan', (tester, db) async {
    useTallScreen(tester);
    await seedBasics(db);
    final id = await db
        .into(db.debts)
        .insert(
          DebtsCompanion.insert(
            person: 'Rahim',
            direction: DebtDirection.lent,
            amount: 500000,
            openedOn: DateTime(2026, 9, 10),
          ),
        );
    await pumpAppWithDatabase(tester, db);
    await openFromMore(tester, 'Loans');
    await expectFlight(tester, find.byKey(ValueKey('debt-$id')), 'loan-$id');
  });

  testWithDatabase('a goal', (tester, db) async {
    useTallScreen(tester);
    await seedBasics(db);
    final id = await db
        .into(db.savingsGoals)
        .insert(SavingsGoalsCompanion.insert(name: 'Laptop', target: 8000000));
    await pumpAppWithDatabase(tester, db);
    await openFromMore(tester, 'Savings goals');
    await expectFlight(tester, find.byKey(ValueKey('goal-$id')), 'goal-$id');
  });
}
