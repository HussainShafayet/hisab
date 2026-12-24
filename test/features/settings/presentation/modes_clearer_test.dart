import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/notifications/reminder_scheduler.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';

import '../../../helpers/fake_reminder_scheduler.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/fonts.dart';
import '../../../helpers/pump_app.dart';

// The Modes page with folded groups, a line for every switch, a message with
// Undo when the mode changes, and the Turned off part of More.

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> pumpIn(
  WidgetTester tester,
  AppDatabase db,
  String mode, {
  String? overrides,
  List<Override> extra = const [],
}) async {
  useTallScreen(tester);
  await db.settingsDao.put(PreferenceKeys.featureMode, mode);
  if (overrides != null) {
    await db.settingsDao.put(PreferenceKeys.featureOverrides, overrides);
  }
  await pumpAppWithDatabase(tester, db, overrides: extra);
}

Future<void> openMoreTab(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('More'),
    ),
  );
  await tester.pumpAndSettle();
}

Finder moreList() => find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

/// Scrolls the More list until [finder] shows: down by default, up with a
/// negative [step].
Future<void> showOnMore(
  WidgetTester tester,
  Finder finder, {
  double step = 200,
}) async {
  await tester.scrollUntilVisible(finder, step, scrollable: moreList());
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> openModes(WidgetTester tester) async {
  await openMoreTab(tester);
  await showOnMore(tester, key('more-change-mode'));
  await tester.tap(key('more-change-mode'));
  await tester.pumpAndSettle();
}

Future<void> openGroup(WidgetTester tester, String group) async {
  final tile = key('group-$group');
  await tester.scrollUntilVisible(
    tile,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(tile);
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

/// The line under a group that says how many of its features are on.
String countOf(WidgetTester tester, String group) =>
    tester.widget<Text>(key('group-count-$group')).data!;

Future<Map<String, String>> saved(AppDatabase db) => db.settingsDao.getAll();

void main() {
  group('the groups of switches', () {
    testWithDatabase('are folded, say how many are on, and open on a tap', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);

      // Money holds Loans and Credit cards (Standard) and Dollars,
      // Investments and Gold and silver (Full): none of them is on in Simple.
      await tester.scrollUntilVisible(
        key('group-money'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(countOf(tester, 'money'), '0 of 5 on');
      expect(key('feature-loans'), findsNothing);

      await openGroup(tester, 'money');

      expect(key('feature-loans'), findsOneWidget);
      expect(
        find.descendant(
          of: key('feature-loans'),
          matching: find.text('Money you lent or borrowed'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('feature-loans'),
          matching: find.text('Starts in Standard mode'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('feature-investments'),
          matching: find.text('Starts in Full mode'),
        ),
        findsOneWidget,
      );
    });

    testWithDatabase('count what is on after a switch', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);
      await openGroup(tester, 'money');

      await tester.tap(key('feature-loans'));
      await tester.pumpAndSettle();

      expect(countOf(tester, 'money'), '1 of 5 on');
    });

    testWithDatabase('every feature with a switch says what it is', (
      tester,
      db,
    ) async {
      for (final feature in AppFeature.values.where((f) => f.switchable)) {
        expect(featureHelp(feature), isNotEmpty, reason: feature.name);
      }
      // The line says more than the name does: it does not start with it.
      for (final feature in AppFeature.values.where((f) => f.switchable)) {
        String plain(String text) =>
            text.toLowerCase().replaceAll(RegExp(r'[^a-z ]'), '').trim();
        expect(
          plain(featureHelp(feature)).startsWith(plain(featureTitle(feature))),
          isFalse,
          reason: '${feature.name}: the help repeats the title',
        );
      }
      for (final feature in AppFeature.values.where((f) => !f.switchable)) {
        expect(featureHelp(feature), isEmpty, reason: feature.name);
      }
    });
  });

  group('changing the mode', () {
    testWithDatabase('says what came, and Undo goes back', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);

      await tester.tap(key('mode-medium'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Standard mode is on. Added: '),
        findsOneWidget,
      );
      expect((await saved(db))[PreferenceKeys.featureMode], 'medium');

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await saved(db))[PreferenceKeys.featureMode], 'simple');
    });

    testWithDatabase('says what was put away when it goes down', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openModes(tester);

      await tester.tap(key('mode-simple'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Simple mode is on. Put away: '),
        findsOneWidget,
      );
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect((await saved(db))[PreferenceKeys.featureMode], 'medium');
    });

    testWithDatabase('says nothing when the mode is the one that is on', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openModes(tester);

      await tester.tap(key('mode-medium'));
      await tester.pumpAndSettle();

      expect(find.textContaining('is on.'), findsNothing);
      expect(find.text('Undo'), findsNothing);
    });

    testWithDatabase('the choices made by hand show on the mode itself', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);
      await openGroup(tester, 'faith');

      await tester.tap(key('feature-zakat'));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: key('mode-simple'),
          matching: find.text('1 feature changed by hand'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('mode-medium'),
          matching: find.byKey(const ValueKey('modes-changed')),
        ),
        findsNothing,
      );
    });
  });

  group('Turned off on More', () {
    testWithDatabase('lists what the mode does not show, with Turn on', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);
      await showOnMore(tester, key('more-turned-off'));

      expect(listRow('Zakat'), findsNothing);
      await tester.tap(key('more-turned-off'));
      await tester.pumpAndSettle();
      await showOnMore(tester, key('turn-on-zakat'));
      expect(key('more-off-zakat'), findsOneWidget);
      expect(key('more-off-loans'), findsOneWidget);

      await tester.tap(key('turn-on-zakat'));
      await tester.pumpAndSettle();

      expect((await saved(db))[PreferenceKeys.featureOverrides], '+zakat');
      expect(find.text('Zakat is on.'), findsOneWidget);
      expect(key('more-off-zakat'), findsNothing);
      // Only that one: the others are still off.
      await showOnMore(tester, key('more-off-loans'), step: -200);
      expect(key('more-off-loans'), findsOneWidget);
      // The Zakat row is higher up the list than the Turned off part.
      await tester.scrollUntilVisible(
        listRow('Zakat'),
        -200,
        scrollable: moreList(),
      );
      expect(listRow('Zakat'), findsOneWidget);
    });

    testWithDatabase('the Open button of the message opens the screen', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);
      await showOnMore(tester, key('more-turned-off'));
      await tester.tap(key('more-turned-off'));
      await tester.pumpAndSettle();
      await showOnMore(tester, key('turn-on-goals'));

      await tester.tap(key('turn-on-goals'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Savings goals'), findsWidgets);
      expect(key('more-turned-off'), findsNothing);
    });

    testWithDatabase('is not there in Full mode', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'advanced');
      await openMoreTab(tester);
      await showOnMore(
        tester,
        key('more-change-mode').evaluate().isEmpty
            ? find.text('Settings')
            : key('more-change-mode'),
      );

      expect(key('more-turned-off'), findsNothing);
    });

    testWithDatabase('lists a feature that was hidden by hand in Full', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'advanced', overrides: '-zakat');
      await openMoreTab(tester);
      await showOnMore(tester, key('more-turned-off'));
      await tester.tap(key('more-turned-off'));
      await tester.pumpAndSettle();

      await showOnMore(tester, key('more-off-zakat'));
      expect(key('more-off-zakat'), findsOneWidget);
      expect(key('more-off-loans'), findsNothing);
    });

    testWithDatabase('the search offers it too', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);

      await tester.enterText(key('more-search'), 'goals');
      await tester.pumpAndSettle();
      expect(key('more-off-goals'), findsOneWidget);

      await tester.tap(key('turn-on-goals'));
      await tester.pumpAndSettle();
      expect((await saved(db))[PreferenceKeys.featureOverrides], '+goals');
    });
  });

  group('hiding a feature that has data', () {
    testWithDatabase('takes Loans off More and keeps the loan', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await db
          .into(db.debts)
          .insert(
            DebtsCompanion.insert(
              person: 'Rahim',
              direction: DebtDirection.lent,
              amount: 5000,
              openedOn: DateTime(2026, 10, 1),
            ),
          );
      await pumpIn(tester, db, 'simple', overrides: '-loans');
      await openMoreTab(tester);

      expect(listRow('Loans'), findsNothing);
      await showOnMore(tester, key('more-turned-off'));
      await tester.tap(key('more-turned-off'));
      await tester.pumpAndSettle();
      await showOnMore(tester, key('more-off-loans'));
      expect(key('more-off-loans'), findsOneWidget);
      expect(await db.select(db.debts).get(), hasLength(1));

      // Turning it on again leaves no choice behind: the data brings it back.
      await tester.tap(key('turn-on-loans'));
      await tester.pumpAndSettle();
      expect((await saved(db))[PreferenceKeys.featureOverrides] ?? '', isEmpty);
    });

    testWithDatabase('stops the loan reminders, and they come back', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await db
          .into(db.debts)
          .insert(
            DebtsCompanion.insert(
              person: 'Rahim',
              direction: DebtDirection.lent,
              amount: 5000,
              openedOn: DateTime(2026, 10, 1),
              dueOn: Value(DateTime(2026, 10, 11)),
            ),
          );
      final scheduler = FakeReminderScheduler();
      await pumpIn(
        tester,
        db,
        'advanced',
        extra: [reminderSchedulerProvider.overrideWithValue(scheduler)],
      );
      expect(
        scheduler.scheduled.map((r) => r.title),
        contains('Loan due today'),
      );

      // Split a bill needs Loans, so it goes with it (what the switch does).
      await db.settingsDao.put(
        PreferenceKeys.featureOverrides,
        '-loans,-splitBill',
      );
      await tester.pumpAndSettle();
      expect(
        scheduler.scheduled.map((r) => r.title),
        isNot(contains('Loan due today')),
      );

      await db.settingsDao.put(PreferenceKeys.featureOverrides, '');
      await tester.pumpAndSettle();
      expect(
        scheduler.scheduled.map((r) => r.title),
        contains('Loan due today'),
      );
    });
  });

  group('on a small phone', () {
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 2.0]) {
        testWithDatabase(
          'More and the Modes page fit ${width.round()} dp, text x$scale',
          (tester, db) async {
            tester.view.physicalSize = Size(width, 700);
            tester.view.devicePixelRatio = 1;
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(() {
              tester.view.reset();
              tester.platformDispatcher.clearAllTestValues();
            });
            await tester.runAsync(loadRealFonts);
            await seedBasics(db);
            await db.settingsDao.put(PreferenceKeys.featureMode, 'simple');
            await db.settingsDao.put(PreferenceKeys.featureOverrides, '+zakat');
            await pumpAppWithDatabase(tester, db);

            await openMoreTab(tester);
            await showOnMore(tester, key('more-turned-off'));
            await tester.tap(key('more-turned-off'));
            await tester.pumpAndSettle();
            await showOnMore(tester, key('turn-on-loans'), step: -200);
            expect(tester.takeException(), isNull);

            await showOnMore(tester, key('more-change-mode'));
            await tester.tap(key('more-change-mode'));
            await tester.pumpAndSettle();
            expect(key('modes-changed'), findsOneWidget);
            expect(key('modes-reset'), findsOneWidget);
            await openGroup(tester, 'money');
            await openGroup(tester, 'faith');
            expect(key('feature-loans'), findsOneWidget);
            expect(key('feature-zakat'), findsOneWidget);
            expect(tester.takeException(), isNull);
            // The button of the changed-by-hand line is whole on the screen.
            final reset = tester.getRect(key('modes-reset'));
            expect(reset.right, lessThanOrEqualTo(width));
          },
        );
      }
    }
  });
}
