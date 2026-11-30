import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWithDatabase(
    'one tap writes a repeated expense, and Undo takes it back',
    (tester, db) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      for (var day = 1; day <= 3; day++) {
        await addTransaction(
          db,
          type: TransactionType.expense,
          amount: 3000,
          accountId: b.cash,
          categoryId: b.food,
          date: DateTime(2026, 10, day, 9),
          note: 'Rickshaw',
        );
      }
      await pumpAppWithDatabase(tester, db);

      await tester.tap(find.byKey(const ValueKey('quick-entry-0')));
      await tester.pumpAndSettle();

      expect(await db.transactionsDao.getAll(), hasLength(4));
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await db.transactionsDao.getAll(), hasLength(3));
    },
  );
}
