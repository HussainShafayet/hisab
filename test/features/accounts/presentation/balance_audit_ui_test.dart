import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/data/balance_audit_repository.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

Future<void> openAudit(WidgetTester tester) async {
  await openFromMore(tester, 'Accounts');
  await tester.tap(find.text('Cash').last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const ValueKey('detail-audit')));
  await tester.pumpAndSettle();
}

String difference(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('audit-difference'))).data!;

Future<void> count(WidgetTester tester, String amount) async {
  await tester.enterText(
    find.descendant(
      of: find.byKey(const ValueKey('audit-amount')),
      matching: find.byType(TextField),
    ),
    amount,
  );
  await tester.pumpAndSettle();
}

Future<int> checks(AppDatabase db, int id) async =>
    (await BalanceAuditRepository(db).getAll(id)).length;

void main() {
  testWithDatabase('a matching count is saved and shown on the account', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final cash = await insertTestAccount(db, name: 'Cash');
    await pumpAppWithDatabase(tester, db);
    await openAudit(tester);

    await count(tester, '0');
    expect(difference(tester), 'It matches');
    await tester.tap(find.byKey(const ValueKey('audit-save')));
    await tester.pumpAndSettle();

    expect(await checks(db, cash), 1);
    expect(find.text('Checked today, it matched.'), findsOneWidget);
  });

  testWithDatabase('counting notes shows the difference, and Adjust fixes it', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final cash = await insertTestAccount(db, name: 'Cash');
    await pumpAppWithDatabase(tester, db);
    await openAudit(tester);

    await tester.tap(find.byKey(const ValueKey('audit-notes')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('note-100')), '2');
    await tester.enterText(find.byKey(const ValueKey('note-1')), '46');
    await tester.pumpAndSettle();

    expect(difference(tester), '৳246.00 more than written');
    await tester.ensureVisible(find.byKey(const ValueKey('audit-adjust')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('audit-adjust')));
    await tester.pumpAndSettle();

    expect(await checks(db, cash), 1);
    expect(find.text('Checked today, then corrected.'), findsOneWidget);
  });

  testWithDatabase('missing money opens the add form with the amount', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final cash = await insertTestAccount(db, name: 'Cash');
    await BalanceAuditRepository(db)
        .check(cash, counted: 50000, at: DateTime(2026, 10, 6), adjust: true);
    await pumpAppWithDatabase(tester, db);
    await openAudit(tester);

    await count(tester, '300');
    expect(difference(tester), '৳200.00 is missing');
    await tester.tap(find.byKey(const ValueKey('audit-add')));
    await tester.pumpAndSettle();

    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });
}
