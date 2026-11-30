import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

void main() {
  testWithDatabase('Get started asks what the wallets hold', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final cash = await insertTestAccount(db, name: 'Cash');
    await pumpAppWithDatabase(tester, db);

    await tester.tap(find.byKey(const ValueKey('setup-wallets')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(ValueKey('opening-$cash')), '246');
    await tester.tap(find.byKey(const ValueKey('opening-save')));
    await tester.pumpAndSettle();

    expect((await db.accountsDao.getById(cash))!.openingBalance, 24600);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('setup-count'))).data,
      'Get started: 1 of 5',
    );
  });
}
