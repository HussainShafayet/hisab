import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';

void main() {
  testWithDatabase('Add several starts with what the form held', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    await typeAmount(tester, '75');
    await chooseCategory(tester, b.food);

    await tester.tap(find.byKey(const ValueKey('add-several')));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '75'), findsOneWidget);

    // Nothing new here, so going back asks nothing and the form still holds it.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('discard-dialog')), findsNothing);
    expect(find.widgetWithText(TextField, '75'), findsOneWidget);
  });

  testWithDatabase('hidden balances stay hidden on the add form', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await db.settingsDao.put(PreferenceKeys.hideBalances, 'true');
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    await typeAmount(tester, '75');

    expect(balanceNow(tester, b.cash), '\u09f3 \u2022\u2022\u2022\u2022');
    expect(balanceAfter(tester, b.cash), '\u09f3 \u2022\u2022\u2022\u2022');
  });
}
