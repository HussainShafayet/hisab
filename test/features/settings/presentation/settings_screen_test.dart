import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/notifications/reminder_scheduler.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/settings/presentation/screens/settings_screen.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/transactions/presentation/widgets/amount_keypad.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/fake_reminder_scheduler.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';

Finder appBarTitle(String title) =>
    find.descendant(of: find.byType(AppBar), matching: find.text(title));

/// Settings, and the given page of it.
Future<void> openSettings(WidgetTester tester, [String? page]) async {
  await openFromMore(tester, 'Settings');
  if (page != null) await openSettingsPage(tester, page);
}

/// One page back.
Future<void> back(WidgetTester tester) async {
  await tester.tap(find.byType(BackButton));
  await tester.pumpAndSettle();
}

Future<void> tapChip(WidgetTester tester, String key) async {
  final chip = find.byKey(ValueKey(key));
  await tester.ensureVisible(chip);
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<AppPreferences> saved(AppDatabase db) => SettingsRepository(db).load();

MaterialApp materialApp(WidgetTester tester) =>
    tester.widget<MaterialApp>(find.byType(MaterialApp));

/// Starts the app the way `main()` does when [preferences] were saved: they
/// are in the database and are also what the first frame uses.
Future<void> pumpWithPreferences(
  WidgetTester tester,
  AppDatabase db,
  AppPreferences preferences,
) async {
  await SettingsRepository(db).save(preferences);
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [initialPreferencesProvider.overrideWithValue(preferences)],
  );
}

void main() {
  group('the screen', () {
    testWithDatabase('opens from More as a menu of pages', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester);

      expect(appBarTitle('Settings'), findsOneWidget);
      for (final page in SettingsPage.values) {
        expect(find.byKey(ValueKey('settings-${page.name}')), findsOneWidget);
      }

      await openSettingsPage(tester, 'entries');

      expect(appBarTitle('Entries and budget'), findsOneWidget);
      expect(find.text('New transactions'), findsOneWidget);
      expect(find.text('Calendar'), findsOneWidget);
      expect(find.text('Appearance'), findsNothing);
    });

    testWithDatabase('starts on the defaults', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');

      bool selected(String key) =>
          tester.widget<ChoiceChip>(find.byKey(ValueKey(key))).selected;
      expect(selected('language-english'), isTrue);
      expect(selected('theme-system'), isTrue);
      await back(tester);
      await openSettingsPage(tester, 'entries');
      expect(selected('amount-entry-calculator'), isTrue);
      expect(selected('week-start-sunday'), isTrue);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('default-account-value')))
            .data,
        'The account used last',
      );
    });

    testWithDatabase('says which version of the app it is', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'about');
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('app-version')),
        200,
        scrollable: find.byType(Scrollable).first,
      );

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('app-version'))).data,
        'Version $appVersion',
      );
      expect(find.textContaining('works without the internet'), findsOneWidget);
    });
  });

  group('theme', () {
    testWithDatabase('follows the phone to start with', (tester, db) async {
      await pumpAppWithDatabase(tester, db);

      expect(materialApp(tester).themeMode, ThemeMode.system);
    });

    testWithDatabase('can be dark, then light, and is saved', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');

      await tapChip(tester, 'theme-dark');
      expect(materialApp(tester).themeMode, ThemeMode.dark);
      expect((await saved(db)).theme, ThemePreference.dark);

      await tapChip(tester, 'theme-light');
      expect(materialApp(tester).themeMode, ThemeMode.light);
      expect((await saved(db)).theme, ThemePreference.light);
    });

    testWithDatabase('starts as it was saved', (tester, db) async {
      await pumpWithPreferences(
        tester,
        db,
        const AppPreferences(theme: ThemePreference.dark),
      );

      expect(materialApp(tester).themeMode, ThemeMode.dark);
    });
  });

  group('language', () {
    Future<void> loadBangla(WidgetTester tester) =>
        tester.runAsync(() => initializeDateFormatting('bn'));

    testWithDatabase('switches the whole app to Bangla and back', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await loadBangla(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');

      await tapChip(tester, 'language-bangla');

      // The screen itself, and then the tabs behind it.
      expect(appBarTitle('চেহারা'), findsOneWidget);
      expect(appBarTitle('Appearance'), findsNothing);
      expect(isBangla, isTrue);
      expect(materialApp(tester).locale, const Locale('bn'));

      await tapChip(tester, 'language-english');

      expect(appBarTitle('Appearance'), findsOneWidget);
      expect(isBangla, isFalse);
      expect(materialApp(tester).locale, const Locale('en'));
    });

    testWithDatabase('the ? of a screen that stays open follows the language', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await loadBangla(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');
      expect(find.byTooltip('How this works'), findsOneWidget);

      await tapChip(tester, 'language-bangla');

      // The Appearance screen was open when the language changed, and so was
      // Settings behind it: both keep their ? and must say it in Bangla.
      expect(find.byTooltip('এটা কীভাবে কাজ করে'), findsOneWidget);
      expect(find.byTooltip('How this works'), findsNothing);
      await back(tester);
      expect(find.byTooltip('এটা কীভাবে কাজ করে'), findsOneWidget);
      expect(find.byTooltip('How this works'), findsNothing);

      // And back to English, again with both screens open.
      await openSettingsPage(tester, 'appearance');
      await tapChip(tester, 'language-english');
      expect(find.byTooltip('How this works'), findsOneWidget);
      expect(find.byTooltip('এটা কীভাবে কাজ করে'), findsNothing);
      await back(tester);
      expect(find.byTooltip('How this works'), findsOneWidget);
      expect(find.byTooltip('এটা কীভাবে কাজ করে'), findsNothing);
    });

    testWithDatabase('is saved', (tester, db) async {
      useTallScreen(tester);
      await loadBangla(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');

      await tapChip(tester, 'language-bangla');

      expect((await saved(db)).language, AppLanguage.bangla);
    });

    testWithDatabase('offers each language in its own script', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'appearance');

      expect(find.text('English'), findsOneWidget);
      expect(find.text('বাংলা'), findsOneWidget);
    });

    testWithDatabase('the first frame is already in Bangla when it was saved', (
      tester,
      db,
    ) async {
      await loadBangla(tester);
      await pumpWithPreferences(
        tester,
        db,
        const AppPreferences(language: AppLanguage.bangla),
      );

      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('হোম'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Home'),
        ),
        findsNothing,
      );
    });

    testWithDatabase('writes the main screens in Bangla', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await loadBangla(tester);
      await pumpWithPreferences(
        tester,
        db,
        const AppPreferences(language: AppLanguage.bangla),
      );

      Finder tab(String label) => find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );
      for (final (english, bangla) in [
        ('Transactions', 'লেনদেন'),
        ('Budget', 'বাজেট'),
        ('Reports', 'রিপোর্ট'),
        ('More', 'আরও'),
      ]) {
        expect(tab(bangla), findsOneWidget, reason: english);
      }

      await tester.tap(tab('আরও'));
      await tester.pumpAndSettle();
      await tester.tap(listRow('অ্যাকাউন্ট'));
      await tester.pumpAndSettle();
      expect(appBarTitle('অ্যাকাউন্ট'), findsOneWidget);
      // The total is written with Bengali digits.
      expect(find.byKey(const ValueKey('total-balance')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('total-balance'))).data,
        matches(RegExp(r'^৳[০-৯,.]+$')),
      );
    });

    testWithDatabase('error messages are in Bangla too', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await loadBangla(tester);
      await pumpWithPreferences(
        tester,
        db,
        const AppPreferences(language: AppLanguage.bangla),
      );
      await openAddForm(tester);

      await tester.tap(find.byKey(const ValueKey('entry-next')));
      await tester.pumpAndSettle();

      expect(find.text('টাকার অঙ্ক দিন।'), findsOneWidget);
    });
  });

  group('the account to start with', () {
    testWithDatabase('is the one used last until one is chosen', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 100,
        accountId: b.bkash,
        categoryId: b.food,
        date: DateTime(2026, 10, 5),
      );
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      expect(
        find.descendant(
          of: find.byKey(const ValueKey('account-field')),
          matching: find.text('bKash'),
        ),
        findsOneWidget,
      );
    });

    testWithDatabase('can be chosen, and new transactions start with it', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 100,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 5),
      );
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'entries');

      await tester.tap(find.byKey(const ValueKey('default-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ValueKey('default-account-${b.bkash}')));
      await tester.pumpAndSettle();

      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('default-account-value')))
            .data,
        'bKash',
      );
      expect((await saved(db)).defaultAccountId, b.bkash);

      // Back to Home, and a new transaction: bKash, not the last used Cash.
      await back(tester);
      await back(tester);
      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('account-field')),
          matching: find.text('bKash'),
        ),
        findsOneWidget,
      );
    });

    testWithDatabase('can go back to the one used last', (tester, db) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await SettingsRepository(db)
          .save(AppPreferences(defaultAccountId: b.bkash));
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'entries');

      await tester.tap(find.byKey(const ValueKey('default-account')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('default-account-last-used')));
      await tester.pumpAndSettle();

      expect((await saved(db)).defaultAccountId, isNull);
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('default-account-value')))
            .data,
        'The account used last',
      );
    });

    testWithDatabase('lists active accounts only, with the choice marked', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await db.accountsDao.setArchived(b.bkash, archived: true);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'entries');

      await tester.tap(find.byKey(const ValueKey('default-account')));
      await tester.pumpAndSettle();

      expect(find.byKey(ValueKey('default-account-${b.cash}')), findsOneWidget);
      expect(find.byKey(ValueKey('default-account-${b.bkash}')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('default-account-last-used')),
          matching: find.byIcon(Icons.check_circle),
        ),
        findsOneWidget,
      );
    });
  });

  group('typing the amount', () {
    testWithDatabase('can start with the keyboard', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'entries');
      await tapChip(tester, 'amount-entry-keyboard');
      expect((await saved(db)).amountEntry, AmountEntry.keyboard);

      await back(tester);
      await back(tester);
      await openAddForm(tester);

      expect(find.byType(AmountKeypad), findsNothing);
      expect(tester.widget<TextField>(amountField).focusNode!.hasFocus, isTrue);
    });

    testWithDatabase('starts with the calculator by default', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      expect(find.byType(AmountKeypad), findsOneWidget);
      // No system keyboard is asked for.
      expect(
        tester.widget<TextField>(amountField).focusNode!.hasFocus,
        isFalse,
      );
    });

    testWithDatabase('can still switch to the keyboard from the calculator', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await SettingsRepository(db)
          .save(const AppPreferences(amountEntry: AmountEntry.calculator));
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);
      expect(find.byType(AmountKeypad), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('calculator-toggle')));
      await tester.pumpAndSettle();

      expect(find.byType(AmountKeypad), findsNothing);
    });
  });

  group('Fun mode', () {
    testWithDatabase('is on, and can be turned off and on again', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'alerts');
      Finder fun() => find.byKey(const ValueKey('fun-mode'));

      expect(tester.widget<SwitchListTile>(fun()).value, isTrue);

      await tester.ensureVisible(fun());
      await tester.tap(fun());
      await tester.pumpAndSettle();
      expect((await saved(db)).funMode, isFalse);
      expect(tester.widget<SwitchListTile>(fun()).value, isFalse);

      await tester.tap(fun());
      await tester.pumpAndSettle();
      expect((await saved(db)).funMode, isTrue);
    });
  });

  group('Alerts', () {
    Finder tile(String key) => find.byKey(ValueKey(key));
    bool on(WidgetTester tester, String key) =>
        tester.widget<SwitchListTile>(tile(key)).value;

    testWithDatabase('are on to start with, but the daily reminder', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'alerts');
      await tester.ensureVisible(tile('fun-sounds'));

      for (final key in [
        'fun-sounds',
        'budget-alerts',
        'habit-alerts',
        'wrapped-alert',
      ]) {
        expect(on(tester, key), isTrue, reason: key);
      }
      expect(on(tester, 'daily-reminder'), isFalse);
      expect(tile('daily-reminder-time'), findsNothing);
    });

    testWithDatabase('each can be turned off, and is saved', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'alerts');

      for (final key in [
        'fun-sounds',
        'budget-alerts',
        'habit-alerts',
        'wrapped-alert',
      ]) {
        await tester.ensureVisible(tile(key));
        await tester.tap(tile(key));
        await tester.pumpAndSettle();
        expect(on(tester, key), isFalse, reason: key);
      }

      final p = await saved(db);
      expect(p.funSounds, isFalse);
      expect(p.budgetAlerts, isFalse);
      expect(p.habitAlerts, isFalse);
      expect(p.wrappedAlert, isFalse);
    });

    testWithDatabase('the daily reminder asks to allow notifications', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final scheduler = FakeReminderScheduler();
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [reminderSchedulerProvider.overrideWithValue(scheduler)],
      );
      await openSettings(tester, 'alerts');

      await tester.ensureVisible(tile('daily-reminder'));
      await tester.tap(tile('daily-reminder'));
      await tester.pumpAndSettle();

      expect(scheduler.permissionRequests, 1);
      expect((await saved(db)).dailyReminder, isTrue);
      expect(tile('daily-reminder-time'), findsOneWidget);
      expect(find.text('9:00 PM'), findsOneWidget);

      // Turning it off asks for nothing.
      await tester.tap(tile('daily-reminder'));
      await tester.pumpAndSettle();
      expect(scheduler.permissionRequests, 1);
      expect((await saved(db)).dailyReminder, isFalse);
      expect(tile('daily-reminder-time'), findsNothing);
    });

    testWithDatabase('turning one on asks to allow notifications too', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await db.settingsDao.put(PreferenceKeys.budgetAlerts, 'false');
      final scheduler = FakeReminderScheduler();
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [reminderSchedulerProvider.overrideWithValue(scheduler)],
      );
      await openSettings(tester, 'alerts');

      await tester.ensureVisible(tile('budget-alerts'));
      await tester.tap(tile('budget-alerts'));
      await tester.pumpAndSettle();

      expect(scheduler.permissionRequests, 1);
      expect((await saved(db)).budgetAlerts, isTrue);
    });

    testWithDatabase('the reminder time can be chosen', (tester, db) async {
      useTallScreen(tester);
      await db.settingsDao.put(PreferenceKeys.dailyReminder, 'true');
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'alerts');

      await tester.ensureVisible(tile('daily-reminder-time'));
      await tester.tap(tile('daily-reminder-time'));
      await tester.pumpAndSettle();
      // The dial opens on the saved time; accept it as it is.
      expect(find.text('Select time'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect((await saved(db)).dailyReminderMinutes, 21 * 60);
    });
  });

  group('the week', () {
    testWithDatabase('can start on Saturday or Monday, and is saved', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openSettings(tester, 'entries');

      await tapChip(tester, 'week-start-monday');
      expect((await saved(db)).weekStart, WeekStart.monday);

      await tapChip(tester, 'week-start-saturday');
      expect((await saved(db)).weekStart, WeekStart.saturday);
    });

    testWithDatabase('changes what "this week" shows on Home', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      // Sunday 11 October is "now". Monday 12 is not in the week that has
      // Sunday as its first day, but 9 and 10 October are in a Monday week.
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 10000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 9, 12),
      );
      await pumpAppWithDatabase(tester, db);

      Finder weekTile() => find.byKey(const ValueKey('spent-week'));
      expect(
        find.descendant(of: weekTile(), matching: find.text('৳0.00')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('More'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(listRow('Settings'));
      await tester.pumpAndSettle();
      await openSettingsPage(tester, 'entries');
      await tapChip(tester, 'week-start-monday');
      await back(tester);
      await back(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Home'),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(of: weekTile(), matching: find.text('৳100.00')),
        findsOneWidget,
      );
    });
  });
}
