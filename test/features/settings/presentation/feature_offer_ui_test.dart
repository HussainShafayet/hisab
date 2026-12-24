import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/domain/feature_offer.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

// Home offers one feature when the entries show the person may want it.

Finder key(String name) => find.byKey(ValueKey(name));

/// One income and [count] - 1 small expenses (the first ones with the [notes]),
/// in the ten days before the test clock (11 October 2026). The income keeps
/// the account above zero, so Home has no warning that would fold the cards
/// into one bar.
Future<Basics> writeEntries(
  AppDatabase db,
  int count, {
  List<String> notes = const [],
}) async {
  final b = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.income,
    amount: 10000000,
    accountId: b.cash,
    categoryId: b.salary,
    date: DateTime(2026, 10, 1, 8),
  );
  for (var i = 1; i < count; i++) {
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: 1000 + i,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, 1 + i % 9, 9),
      note: i <= notes.length ? notes[i - 1] : '',
    );
  }
  return b;
}

Future<void> pumpHome(
  WidgetTester tester,
  AppDatabase db, {
  String mode = 'simple',
}) async {
  useTallScreen(tester);
  await db.settingsDao.put(PreferenceKeys.featureMode, mode);
  await pumpAppWithDatabase(tester, db);
  // With a second thing to look at (a backup is due) the cards share a bar.
  await openAttention(tester);
}

void main() {
  group('Home offers a feature', () {
    testWithDatabase('Loans, when two entries mention dhar', (
      tester,
      db,
    ) async {
      await writeEntries(db, 14, notes: ['Dhar to Rahim', 'baki dilam']);
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsOneWidget);
      expect(find.text('Keeping track of dhar?'), findsOneWidget);
      expect(key('mode-ask-card'), findsNothing);
    });

    testWithDatabase('before the general question, when both are due', (
      tester,
      db,
    ) async {
      // Twenty entries make the general question due too.
      await writeEntries(db, 24, notes: ['dhar', 'dhar']);
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsOneWidget);
      expect(key('mode-ask-card'), findsNothing);
    });

    testWithDatabase('Recurring, for the same bill three months running', (
      tester,
      db,
    ) async {
      final b = await writeEntries(db, 12);
      for (final month in [7, 8, 9]) {
        await addTransaction(
          db,
          type: TransactionType.expense,
          amount: 150000,
          accountId: b.cash,
          categoryId: b.food,
          date: DateTime(2026, month, 5, 9),
        );
      }
      await pumpHome(tester, db);

      expect(key('feature-offer-recurring'), findsOneWidget);
    });

    testWithDatabase('not before ten entries', (tester, db) async {
      await writeEntries(db, 6, notes: ['dhar', 'dhar']);
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsNothing);
    });

    testWithDatabase('not what the mode already shows', (tester, db) async {
      await writeEntries(db, 14, notes: ['dhar', 'dhar']);
      await pumpHome(tester, db, mode: 'medium');

      expect(key('feature-offer-loans'), findsNothing);
    });

    testWithDatabase('not what the person hid by hand', (tester, db) async {
      await writeEntries(db, 14, notes: ['dhar', 'dhar']);
      await db.settingsDao.put(PreferenceKeys.featureOverrides, '-loans');
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsNothing);
    });
  });

  group('the card', () {
    testWithDatabase('Turn on switches on just that feature and opens it', (
      tester,
      db,
    ) async {
      await writeEntries(db, 14, notes: ['dhar', 'dhar']);
      await pumpHome(tester, db);

      await tester.tap(key('offer-yes'));
      await tester.pumpAndSettle();

      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureOverrides], '+loans');
      expect(saved[PreferenceKeys.featureMode], 'simple');
      expect(find.text('Loans'), findsWidgets);
      expect(key('add-loan'), findsNothing);
      expect(find.byType(FloatingActionButton), findsOneWidget);
    });

    testWithDatabase('Not now puts it away, and the general question waits', (
      tester,
      db,
    ) async {
      await writeEntries(db, 24, notes: ['dhar', 'dhar']);
      await pumpHome(tester, db);

      await tester.tap(key('offer-no'));
      await tester.pumpAndSettle();

      expect(key('feature-offer-loans'), findsNothing);
      expect(key('mode-ask-card'), findsNothing);
      final saved = await db.settingsDao.getAll();
      expect(saved[featureOffersKey], 'loans=2026-10-11/1');
    });

    testWithDatabase('a Not now of a month ago lets it come once more', (
      tester,
      db,
    ) async {
      await writeEntries(db, 14, notes: ['dhar', 'dhar']);
      await db.settingsDao.put(featureOffersKey, 'loans=2026-09-10/1');
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsOneWidget);
    });

    testWithDatabase('a second Not now is for good', (tester, db) async {
      await writeEntries(db, 14, notes: ['dhar', 'dhar']);
      await db.settingsDao.put(featureOffersKey, 'loans=2026-07-10/2');
      await pumpHome(tester, db);

      expect(key('feature-offer-loans'), findsNothing);
    });
  });
}
