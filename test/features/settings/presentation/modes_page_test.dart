import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/domain/mode_ask.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> pumpIn(WidgetTester tester, AppDatabase db, String? mode) async {
  useTallScreen(tester);
  if (mode != null) await db.settingsDao.put(PreferenceKeys.featureMode, mode);
  await pumpAppWithDatabase(tester, db);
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

/// The list of the More tab (the search box has a Scrollable of its own).
Finder moreList() => find
    .descendant(of: find.byType(ListView), matching: find.byType(Scrollable))
    .first;

/// More, then the quiet row at its end, which opens Settings > Modes.
Future<void> openModes(WidgetTester tester) async {
  await openMoreTab(tester);
  final row = key('more-change-mode');
  await tester.scrollUntilVisible(row, 200, scrollable: moreList());
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

/// Opens the folded group the feature is in (if it is shut) and scrolls to
/// the feature's switch.
Future<void> scrollToFeature(WidgetTester tester, String name) async {
  if (key('feature-$name').evaluate().isEmpty) {
    final group = key('group-${AppFeature.values.byName(name).group.name}');
    await tester.scrollUntilVisible(
      group,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(group);
    await tester.pumpAndSettle();
  }
  await tester.scrollUntilVisible(
    key('feature-$name'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

Future<void> addLoan(AppDatabase db) => db
    .into(db.debts)
    .insert(
      DebtsCompanion.insert(
        person: 'Rahim',
        direction: DebtDirection.lent,
        amount: 5000,
        openedOn: DateTime(2026, 10, 1),
      ),
    );

/// [count] entries in all: one income and the rest small expenses. The money
/// keeps the account above zero, so Home has no second card to fold into one
/// bar.
Future<void> writeEntries(AppDatabase db, int count) async {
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
      amount: 1000,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, 1 + i % 9, 9),
    );
  }
}

void main() {
  group('the Modes page', () {
    testWithDatabase('opens from More and shows the three modes', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);

      expect(find.text('Simple mode'), findsOneWidget);
      expect(find.text('Standard mode'), findsOneWidget);
      expect(find.text('Full mode'), findsOneWidget);
      expect(find.byIcon(Icons.radio_button_checked), findsOneWidget);
    });

    testWithDatabase('picking a mode changes More at once', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);

      await tester.tap(key('mode-medium'));
      await tester.pumpAndSettle();
      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureMode], 'medium');

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(listRow('Loans'), findsOneWidget);
    });

    testWithDatabase('a switch adds one feature to a mode, and resets', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);
      expect(key('modes-changed'), findsNothing);

      await scrollToFeature(tester, 'zakat');
      await tester.tap(key('feature-zakat'));
      await tester.pumpAndSettle();

      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureOverrides], '+zakat');
      await tester.scrollUntilVisible(
        key('modes-changed'),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('1 feature changed by hand'), findsOneWidget);

      await tester.ensureVisible(key('modes-reset'));
      await tester.pumpAndSettle();
      await tester.tap(key('modes-reset'));
      await tester.pumpAndSettle();
      expect(key('modes-changed'), findsNothing);
      final after = await db.settingsDao.getAll();
      expect(after[PreferenceKeys.featureOverrides] ?? '', isEmpty);
    });

    testWithDatabase('a feature with data is on, and can be hidden by hand', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await addLoan(db);
      await pumpIn(tester, db, 'simple');
      await openModes(tester);

      expect(key('modes-kept'), findsOneWidget);
      expect(find.textContaining('Loans (dhar / baki)'), findsWidgets);
      await scrollToFeature(tester, 'loans');
      final tile = tester.widget<SwitchListTile>(key('feature-loans'));
      expect(tile.value, isTrue);
      expect(tile.onChanged, isNotNull);
      expect(
        find.descendant(
          of: key('feature-loans'),
          matching: find.text('Has your data, so it is on'),
        ),
        findsOneWidget,
      );

      // It asks first, and Cancel leaves everything as it was.
      await tester.tap(key('feature-loans'));
      await tester.pumpAndSettle();
      expect(find.text('Hide Loans (dhar / baki)?'), findsOneWidget);
      expect(find.textContaining('What you saved stays saved'), findsOneWidget);
      expect(find.textContaining('Its reminders stop.'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(key('feature-loans')).value, isTrue);
      expect(
        (await db.settingsDao.getAll())[PreferenceKeys.featureOverrides],
        isNull,
      );

      // Hide: the choice is kept, the loan is not deleted.
      await tester.tap(key('feature-loans'));
      await tester.pumpAndSettle();
      await tester.tap(key('turn-off-confirm'));
      await tester.pumpAndSettle();
      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureOverrides], '-loans');
      expect(
        tester.widget<SwitchListTile>(key('feature-loans')).value,
        isFalse,
      );
      expect(find.text('Hidden. Your data is saved.'), findsOneWidget);
      expect(key('modes-kept'), findsNothing);
      expect(await db.select(db.debts).get(), hasLength(1));

      // On again: back to what the mode and the data give, no choice left.
      await tester.tap(key('feature-loans'));
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(key('feature-loans')).value, isTrue);
      final after = await db.settingsDao.getAll();
      expect(after[PreferenceKeys.featureOverrides] ?? '', isEmpty);
    });

    testWithDatabase('switching Loans off says Split a bill goes too', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'medium');
      await openModes(tester);
      await scrollToFeature(tester, 'splitBill');
      await tester.tap(key('feature-splitBill'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<SwitchListTile>(key('feature-splitBill')).value,
        isTrue,
      );
      await scrollToFeature(tester, 'loans');
      await tester.tap(key('feature-loans'));
      await tester.pumpAndSettle();

      expect(find.text('Turn off Loans (dhar / baki)?'), findsOneWidget);
      expect(find.textContaining('Split a bill'), findsWidgets);
      await tester.tap(key('turn-off-confirm'));
      await tester.pumpAndSettle();

      // Split a bill was only on by hand, which is the mode's own answer once
      // it is off, so the choice left is just the one for Loans.
      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureOverrides], '-loans');
      expect(
        tester.widget<SwitchListTile>(key('feature-loans')).value,
        isFalse,
      );
      expect(
        tester.widget<SwitchListTile>(key('feature-splitBill')).value,
        isFalse,
      );
    });
  });

  group('the way in', () {
    testWithDatabase('the row is on More in Simple and Standard, not Full', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      for (final mode in ['simple', 'medium']) {
        await pumpIn(tester, db, mode);
        await openMoreTab(tester);
        await tester.scrollUntilVisible(
          key('more-change-mode'),
          200,
          scrollable: moreList(),
        );
        expect(key('more-change-mode'), findsOneWidget, reason: mode);
        await tester.pumpWidget(const SizedBox.shrink());
      }

      await pumpIn(tester, db, 'advanced');
      await openMoreTab(tester);
      await tester.dragUntilVisible(
        find.text('Backup & export'),
        find.byType(ListView).first,
        const Offset(0, -300),
      );
      expect(find.text('More features: change mode'), findsNothing);
    });

    testWithDatabase('Choose what Home shows has it too', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await tester.tap(key('home-customize'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(key('home-change-mode'));
      await tester.tap(key('home-change-mode'));
      await tester.pumpAndSettle();

      expect(find.text('Simple mode'), findsOneWidget);
      expect(key('mode-simple'), findsOneWidget);
    });
  });

  group('Home asks once if you want more', () {
    testWithDatabase('after twenty entries in Simple', (tester, db) async {
      await writeEntries(db, modeAskEntries);
      await pumpIn(tester, db, 'simple');
      await openAttention(tester);

      expect(key('mode-ask-card'), findsOneWidget);
    });

    testWithDatabase('not before, not in Standard, not after a choice', (
      tester,
      db,
    ) async {
      await writeEntries(db, modeAskEntries - 1);
      await pumpIn(tester, db, 'simple');
      await openAttention(tester);
      expect(key('mode-ask-card'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 1000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 2, 9),
      );
      await db.settingsDao.put(PreferenceKeys.featureOverrides, '+zakat');
      await pumpIn(tester, db, 'simple');
      await openAttention(tester);
      expect(key('mode-ask-card'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await db.settingsDao.put(PreferenceKeys.featureOverrides, null);
      await pumpIn(tester, db, 'medium');
      await openAttention(tester);
      expect(key('mode-ask-card'), findsNothing);
    });

    testWithDatabase('Not now puts it away for good', (tester, db) async {
      await writeEntries(db, modeAskEntries);
      await pumpIn(tester, db, 'simple');
      await openAttention(tester);

      await tester.tap(key('mode-ask-no'));
      await tester.pumpAndSettle();
      expect(key('mode-ask-card'), findsNothing);
      final saved = await db.settingsDao.getAll();
      expect(saved[modeAskedKey], 'true');

      await tester.pumpWidget(const SizedBox.shrink());
      await pumpIn(tester, db, null);
      await openAttention(tester);
      expect(key('mode-ask-card'), findsNothing);
    });

    testWithDatabase('Take a look opens the Modes page', (tester, db) async {
      await writeEntries(db, modeAskEntries);
      await pumpIn(tester, db, 'simple');
      await openAttention(tester);

      await tester.tap(key('mode-ask-yes'));
      await tester.pumpAndSettle();
      expect(key('mode-medium'), findsOneWidget);
      final saved = await db.settingsDao.getAll();
      expect(saved[modeAskedKey], 'true');
    });
  });

  group('a new install', () {
    test('starts in Simple', () async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final db = AppDatabase.withExecutor(
        NativeDatabase.memory(),
        startInLight: true,
      );
      addTearDown(db.close);
      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureMode], 'simple');
    });

    test(
      'a database made without it has no saved mode (that is Full)',
      () async {
        final db = createTestDatabase();
        addTearDown(db.close);
        final saved = await db.settingsDao.getAll();
        expect(saved.containsKey(PreferenceKeys.featureMode), isFalse);
        expect(
          featureModeFromSaved(saved[PreferenceKeys.featureMode]),
          FeatureMode.advanced,
        );
      },
    );

    test('Delete all data starts over in Simple', () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      await db.settingsDao.put(PreferenceKeys.featureMode, 'advanced');

      await BackupRepository(db).eraseEverything();

      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureMode], 'simple');
    });
  });

  group('the guide', () {
    Future<void> openGuide(WidgetTester tester) async {
      await openMoreTab(tester);
      await tester.tap(key('more-help'));
      await tester.pumpAndSettle();
    }

    testWithDatabase('a chip says where a topic starts', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openGuide(tester);
      await tester.scrollUntilVisible(
        key('help-topic-loans'),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(key('help-chip-loans'), findsOneWidget);
      expect(
        find.descendant(
          of: key('help-chip-loans'),
          matching: find.text('Standard mode'),
        ),
        findsOneWidget,
      );
      expect(key('help-chip-accounts'), findsNothing);
    });

    testWithDatabase('Turn on switches the feature on', (tester, db) async {
      await seedBasics(db);
      await pumpIn(tester, db, 'simple');
      await openGuide(tester);
      await tester.scrollUntilVisible(
        key('help-topic-zakat'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(key('help-topic-zakat'));
      await tester.pumpAndSettle();
      expect(key('guide-off'), findsOneWidget);
      expect(key('guide-open'), findsNothing);

      await tester.tap(key('guide-turn-on'));
      await tester.pumpAndSettle();

      expect(key('guide-off'), findsNothing);
      expect(key('guide-open'), findsOneWidget);
      final saved = await db.settingsDao.getAll();
      expect(saved[PreferenceKeys.featureOverrides], '+zakat');
    });
  });
}
