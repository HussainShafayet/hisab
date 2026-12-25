import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

final _card = find.byKey(
  const ValueKey('balance-history'),
  skipOffstage: false,
);

Future<void> _spend(AppDatabase db, Basics b, DateTime date, int amount) =>
    addTransaction(
      db,
      type: TransactionType.expense,
      amount: amount,
      accountId: b.cash,
      categoryId: b.food,
      date: date,
    );

Future<void> _openReports(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Reports'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWithDatabase('tells how much the total changed over the months', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await _spend(db, b, DateTime(2026, 8, 5), 10000);
    await _spend(db, b, DateTime(2026, 10, 5), 25000);
    await pumpAppWithDatabase(tester, db);
    await _openReports(tester);

    await tester.ensureVisible(_card);
    expect(
      find.descendant(of: _card, matching: find.text('-৳250.00')),
      findsOneWidget,
    );
    expect(find.text('since the end of August 2026'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWithDatabase('covers the change while balances are hidden', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await _spend(db, b, DateTime(2026, 8, 5), 10000);
    await _spend(db, b, DateTime(2026, 10, 5), 25000);
    await pumpAppWithDatabase(tester, db);
    await tester.tap(find.byKey(const ValueKey('toggle-balances')));
    await tester.pumpAndSettle();
    await _openReports(tester);

    await tester.ensureVisible(_card);
    expect(
      find.descendant(of: _card, matching: find.text('৳ ••••')),
      findsOneWidget,
    );
  });

  testWithDatabase('is left out with one month only', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await _spend(db, b, DateTime(2026, 10, 5), 25000);
    await pumpAppWithDatabase(tester, db);
    await _openReports(tester);
    expect(_card, findsNothing);
  });
}
