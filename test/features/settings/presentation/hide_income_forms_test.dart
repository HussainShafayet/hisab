import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

final _masked = find.byKey(const ValueKey('masked-amount'));

void main() {
  testWithDatabase('an income opened to change stays covered until the eye', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await addTransaction(
      db,
      type: TransactionType.income,
      amount: 5000000,
      accountId: b.cash,
      categoryId: b.salary,
      date: DateTime(2026, 10, 10),
    );
    await db.settingsDao.put(PreferenceKeys.hideIncome, 'true');
    await pumpAppWithDatabase(tester, db);
    await tester.tap(find.text('Salary').first);
    await tester.pumpAndSettle();

    expect(_masked, findsOneWidget);
    // No amount field to read it from. (The wallet's balance is a matter of
    // Hide balances.)
    expect(find.byKey(const ValueKey('amount-field')), findsNothing);

    // Saving without showing it keeps the amount.
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    final saved = (await db.transactionsDao.getAll()).single;
    expect(saved.amount, 5000000);

    await tester.tap(find.text('Salary').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('show-amount')));
    await tester.pumpAndSettle();
    expect(_masked, findsNothing);
    expect(find.byKey(const ValueKey('amount-field')), findsOneWidget);
  });
}
