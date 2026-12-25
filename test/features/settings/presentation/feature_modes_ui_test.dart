import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

/// Home or the More list for a phone in [mode] (`simple`, `medium`,
/// `advanced`; null is a phone that never saved one), with [overrides] chosen
/// by hand.
Future<void> pumpIn(
  WidgetTester tester,
  AppDatabase db,
  String? mode, {
  String? overrides,
}) async {
  useTallScreen(tester);
  if (mode != null) await db.settingsDao.put(PreferenceKeys.featureMode, mode);
  if (overrides != null) {
    await db.settingsDao.put(PreferenceKeys.featureOverrides, overrides);
  }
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

/// Some spending, so that the money-lasts card has something to say
/// (it stays away until an entry was written down).
Future<void> addSpending(AppDatabase db) async {
  final cash = await db.accountsDao.insertAccount(
    AccountsCompanion.insert(
      name: 'Cash',
      type: AccountType.cash,
      openingBalance: const Value(3000000),
    ),
  );
  final basics = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.expense,
    amount: 900000,
    accountId: cash,
    categoryId: basics.food,
    date: DateTime(2026, 10, 1, 9),
  );
}

Finder entry(String title) => listRow(title);

Future<void> openCustomizeHome(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('home-customize')));
  await tester.pumpAndSettle();
}

Finder homeSwitch(String name) => find.byKey(ValueKey('home-section-$name'));

void main() {
  group('the More list', () {
    testWithDatabase('Simple has the basics and not the rest', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);

      for (final title in [
        'Accounts',
        'Categories',
        'Backup & export',
        'Settings',
        'Help & guide',
      ]) {
        expect(entry(title), findsOneWidget, reason: title);
      }
      for (final title in [
        'Loans',
        'Investments',
        'Gold & silver',
        'Savings goals',
        'Recurring',
        'Bazar list',
        'Trips & events',
        'Split a bill',
        'Zakat',
        'Insights & habits',
        'Month wrapped',
        'Challenges',
        'Badges',
        'Entries to check',
      ]) {
        expect(entry(title), findsNothing, reason: title);
      }
      for (final heading in [
        'Plans and shopping',
        'Trips and sharing',
        'Faith',
        'For fun',
      ]) {
        expect(find.text(heading), findsNothing, reason: heading);
      }
    });

    testWithDatabase('Standard adds loans, recurring, goals, bazar and zakat', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'medium');
      await openMoreTab(tester);

      for (final title in [
        'Loans',
        'Recurring',
        'Savings goals',
        'Bazar list',
        'Zakat',
      ]) {
        expect(entry(title), findsOneWidget, reason: title);
      }
      for (final title in [
        'Investments',
        'Gold & silver',
        'Trips & events',
        'Split a bill',
        'Insights & habits',
        'Challenges',
        'Badges',
        'Entries to check',
      ]) {
        expect(entry(title), findsNothing, reason: title);
      }
      expect(find.text('Faith'), findsOneWidget);
      expect(find.text('For fun'), findsNothing);
      expect(find.text('Trips and sharing'), findsNothing);
    });

    testWithDatabase('Full, and a phone that never chose a mode, has all', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, null);
      await openMoreTab(tester);

      for (final title in [
        'Loans',
        'Investments',
        'Gold & silver',
        'Trips & events',
        'Split a bill',
        'Zakat',
        'Insights & habits',
        'Challenges',
        'Badges',
        'Entries to check',
      ]) {
        expect(entry(title), findsOneWidget, reason: title);
      }
    });

    testWithDatabase('Simple keeps what has data', (tester, db) async {
      await addLoan(db);
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);

      expect(entry('Loans'), findsOneWidget);
      expect(entry('Savings goals'), findsNothing);
    });

    testWithDatabase('a choice by hand adds and removes', (tester, db) async {
      await pumpIn(tester, db, 'simple', overrides: '+zakat');
      await openMoreTab(tester);

      expect(entry('Zakat'), findsOneWidget);
      expect(entry('Loans'), findsNothing);
    });

    testWithDatabase(
      'a feature that is off is offered by the search, not listed',
      (tester, db) async {
        await pumpIn(tester, db, 'simple');
        await openMoreTab(tester);

        await tester.enterText(
          find.byKey(const ValueKey('more-search')),
          'zakat',
        );
        await tester.pumpAndSettle();
        // It is not in the list, but it is offered with a Turn on button.
        expect(find.byKey(const ValueKey('more-recent')), findsNothing);
        expect(find.byKey(const ValueKey('more-off-zakat')), findsOneWidget);
        expect(find.byKey(const ValueKey('turn-on-zakat')), findsOneWidget);
        expect(find.textContaining('Nothing matches'), findsNothing);

        await tester.enterText(
          find.byKey(const ValueKey('more-search')),
          'qwertyuiop',
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('Nothing matches'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('more-search')),
          'backup',
        );
        await tester.pumpAndSettle();
        expect(entry('Backup & export'), findsOneWidget);
      },
    );

    testWithDatabase('the search finds it again in Standard', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'medium');
      await openMoreTab(tester);

      await tester.enterText(
        find.byKey(const ValueKey('more-search')),
        'zakat',
      );
      await tester.pumpAndSettle();
      expect(entry('Zakat'), findsOneWidget);
    });

    testWithDatabase('places opened lately leave out a feature that is off', (
      tester,
      db,
    ) async {
      await db.settingsDao.put(
        moreRecentKey,
        '${AppRoutes.zakat},${AppRoutes.accounts}',
      );
      await pumpIn(tester, db, 'simple');
      await openMoreTab(tester);

      expect(
        find.byKey(ValueKey('recent-${AppRoutes.accounts}')),
        findsOneWidget,
      );
      expect(find.byKey(ValueKey('recent-${AppRoutes.zakat}')), findsNothing);
    });
  });

  group('Home', () {
    testWithDatabase('Simple has no quick-button row and no money-lasts card', (
      tester,
      db,
    ) async {
      await addSpending(db);
      await pumpIn(tester, db, 'simple');

      expect(find.byKey(const ValueKey('shortcut-loans')), findsNothing);
      expect(find.byKey(const ValueKey('money-lasts')), findsNothing);
    });

    testWithDatabase(
      'Standard has the row, without a button for split a bill',
      (tester, db) async {
        await addSpending(db);
        await pumpIn(tester, db, 'medium');

        expect(find.byKey(const ValueKey('shortcut-loans')), findsOneWidget);
        expect(find.byKey(const ValueKey('shortcut-bazar')), findsOneWidget);
        expect(find.byKey(const ValueKey('shortcut-goals')), findsOneWidget);
        expect(find.byKey(const ValueKey('shortcut-split')), findsNothing);
        expect(find.byKey(const ValueKey('money-lasts')), findsOneWidget);
      },
    );

    testWithDatabase('Full has every button and the streak', (
      tester,
      db,
    ) async {
      await showHomeExtras(db);
      await pumpIn(tester, db, 'advanced');

      for (final key in ['loans', 'bazar', 'split', 'goals']) {
        expect(
          find.byKey(ValueKey('shortcut-$key')),
          findsOneWidget,
          reason: key,
        );
      }
      expect(find.byKey(const ValueKey('streak-card')), findsOneWidget);
    });

    testWithDatabase('Simple has no streak, Full has', (tester, db) async {
      await showHomeExtras(db);
      await pumpIn(tester, db, 'simple');

      expect(find.byKey(const ValueKey('streak-card')), findsNothing);
    });

    testWithDatabase('a loan puts the loans card on Home in Simple', (
      tester,
      db,
    ) async {
      await addLoan(db);
      await pumpIn(tester, db, 'simple');

      expect(find.byKey(const ValueKey('loans-home-card')), findsOneWidget);
    });

    testWithDatabase('the sheet lists only the sections Simple offers', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'simple');
      await openCustomizeHome(tester);

      for (final name in ['quick', 'safeToSpend', 'recent']) {
        expect(homeSwitch(name), findsOneWidget, reason: name);
      }
      for (final name in [
        'shortcuts',
        'moneyLasts',
        'topSpending',
        'plans',
        'extras',
      ]) {
        expect(homeSwitch(name), findsNothing, reason: name);
      }
    });

    testWithDatabase('the sheet lists plans and quick buttons in Standard', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'medium');
      await openCustomizeHome(tester);

      for (final name in ['shortcuts', 'moneyLasts', 'plans']) {
        expect(homeSwitch(name), findsOneWidget, reason: name);
      }
      expect(homeSwitch('extras'), findsNothing);
    });

    testWithDatabase('the sheet lists all eight in Full', (tester, db) async {
      await pumpIn(tester, db, null);
      await openCustomizeHome(tester);

      for (final name in [
        'shortcuts',
        'quick',
        'safeToSpend',
        'moneyLasts',
        'plans',
        'topSpending',
        'recent',
        'extras',
      ]) {
        expect(homeSwitch(name), findsOneWidget, reason: name);
      }
    });
  });

  group('Settings', () {
    Future<void> openAlerts(WidgetTester tester) async {
      await openFromMore(tester, 'Settings');
      await openSettingsPage(tester, 'alerts');
    }

    Future<void> openEntries(WidgetTester tester) async {
      await openFromMore(tester, 'Settings');
      await openSettingsPage(tester, 'entries');
    }

    Finder key(String name) => find.byKey(ValueKey(name));

    testWithDatabase(
      'Simple leaves out the alerts and the budget row of Standard',
      (tester, db) async {
        await pumpIn(tester, db, 'simple');
        await openAlerts(tester);

        expect(key('fun-sounds'), findsOneWidget);
        expect(key('budget-alerts'), findsOneWidget);
        for (final name in [
          'alert-sounds',
          'habit-alerts',
          'wrapped-alert',
          'count-reminder',
          'daily-reminder',
        ]) {
          expect(key(name), findsNothing, reason: name);
        }
      },
    );

    testWithDatabase('Simple has no carry-over row', (tester, db) async {
      await pumpIn(tester, db, 'simple');
      await openEntries(tester);

      expect(key('default-account'), findsOneWidget);
      expect(key('settings-rollover'), findsNothing);
    });

    testWithDatabase('Standard has sounds, the daily reminder and carry over', (
      tester,
      db,
    ) async {
      await pumpIn(tester, db, 'medium');
      await openAlerts(tester);

      expect(key('alert-sounds'), findsOneWidget);
      expect(key('daily-reminder'), findsOneWidget);
      expect(key('habit-alerts'), findsNothing);
      expect(key('wrapped-alert'), findsNothing);
      expect(key('count-reminder'), findsNothing);
    });

    testWithDatabase('Standard has the carry-over row', (tester, db) async {
      await pumpIn(tester, db, 'medium');
      await openEntries(tester);

      expect(key('settings-rollover'), findsOneWidget);
    });

    testWithDatabase('Full has every alert row', (tester, db) async {
      await pumpIn(tester, db, null);
      await openAlerts(tester);

      for (final name in [
        'alert-sounds',
        'budget-alerts',
        'habit-alerts',
        'wrapped-alert',
        'count-reminder',
        'daily-reminder',
      ]) {
        expect(key(name), findsOneWidget, reason: name);
      }
    });

    testWithDatabase('Simple keeps the daily reminder when it is on', (
      tester,
      db,
    ) async {
      await db.settingsDao.put(PreferenceKeys.dailyReminder, 'true');
      await pumpIn(tester, db, 'simple');
      await openAlerts(tester);

      expect(key('daily-reminder'), findsOneWidget);
      expect(key('daily-reminder-time'), findsOneWidget);
    });
  });
}
