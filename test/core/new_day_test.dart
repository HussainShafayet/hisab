import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';
import '../helpers/form_actions.dart';
import '../helpers/pump_app.dart';

Future<void> openTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}

/// Brings the app back to the front, as after a while in the background.
Future<void> comeBack(WidgetTester tester) async {
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await tester.pumpAndSettle();
}

// "Now" in widget tests is Sunday 11 October 2026.
final november = DateTime(2026, 11, 1, 9);

void main() {
  group('a new month', () {
    for (final tab in ['Transactions', 'Budget', 'Reports']) {
      testWithDatabase('shows on $tab when the app comes back', (
        tester,
        db,
      ) async {
        useTallScreen(tester);
        var now = testNow;
        await pumpAppWithDatabase(tester, db, clock: () => now);
        await openTab(tester, tab);
        expect(find.text('October 2026'), findsOneWidget);

        now = november;
        await comeBack(tester);

        expect(find.text('November 2026'), findsOneWidget);
      });
    }

    testWithDatabase('leaves a month chosen by hand', (tester, db) async {
      useTallScreen(tester);
      var now = testNow;
      await pumpAppWithDatabase(tester, db, clock: () => now);
      await openTab(tester, 'Transactions');
      await tester.tap(find.byTooltip('Previous month'));
      await tester.pumpAndSettle();

      now = november;
      await comeBack(tester);

      expect(find.text('September 2026'), findsOneWidget);
    });

    testWithDatabase('shows just after midnight in an app left open', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      var now = DateTime(2026, 10, 31, 23, 59);
      await pumpAppWithDatabase(tester, db, clock: () => now);
      await openTab(tester, 'Transactions');
      expect(find.text('October 2026'), findsOneWidget);

      now = DateTime(2026, 11, 1, 0, 0, 30);
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();

      expect(find.text('November 2026'), findsOneWidget);
    });
  });

  group('a new entry left open', () {
    testWithDatabase('takes the new day while nothing is written', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final basics = await seedBasics(db);
      var now = testNow;
      await pumpAppWithDatabase(tester, db, clock: () => now);
      await openAddForm(tester);

      now = DateTime(2026, 10, 12, 9);
      await comeBack(tester);
      await typeAmount(tester, '50');
      await chooseCategory(tester, basics.food);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final rows = await db.transactionsDao.getBetween(
        DateTime(2000),
        DateTime(2100),
      );
      expect(rows.single.date.toLocal().day, 12);
    });

    testWithDatabase('keeps its day once something is written', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final basics = await seedBasics(db);
      var now = testNow;
      await pumpAppWithDatabase(tester, db, clock: () => now);
      await openAddForm(tester);
      await typeAmount(tester, '50');

      now = DateTime(2026, 10, 12, 9);
      await comeBack(tester);
      await chooseCategory(tester, basics.food);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final rows = await db.transactionsDao.getBetween(
        DateTime(2000),
        DateTime(2100),
      );
      expect(rows.single.date.toLocal().day, 11);
    });
  });

  test(
    'nothing watches the clock itself, which never says it is a new day',
    () {
      final watched = RegExp(r'(?<!clock: )ref\.watch\(clockProvider\)');
      final found = [
        for (final file in Directory('lib').listSync(recursive: true))
          if (file is File &&
              file.path.endsWith('.dart') &&
              watched.hasMatch(file.readAsStringSync()))
            file.path,
      ];

      expect(found, isEmpty, reason: 'Use ref.watchNow() instead.');
    },
  );
}
