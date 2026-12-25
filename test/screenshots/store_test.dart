// Draws the phone screenshots of the Play Store listing, with made-up data,
// to docs/play-store/assets/screenshots/<en or bn>/ (1080 x 2160):
//
//   SCREENSHOTS=1 flutter test test/screenshots/store_test.dart
//
// Skipped in a normal `flutter test`. The first ones are in Simple mode, as a
// new install is; the others show Full.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_router.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../helpers/fixtures.dart';
import '../helpers/fonts.dart';
import '../helpers/form_actions.dart';
import '../helpers/pump_app.dart';
import '../helpers/test_database.dart';

final _enabled = Platform.environment['SCREENSHOTS'] == '1';

const _size = Size(360, 720);

Future<void> _snap(WidgetTester tester, String folder, String name) async {
  await tester.pumpAndSettle();
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & (_size * 3));
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File('docs/play-store/assets/screenshots/$folder/$name.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<void> _seed(AppDatabase db, {required bool bangla}) async {
  String say(String en, String bn) => bangla ? bn : en;
  // The account a new install has.
  final first = (await db.select(db.accounts).get()).first;
  await db.accountsDao.updateAccount(
    first.copyWith(name: say('Cash', 'নগদ টাকা')),
  );
  final cash = first.id;
  final bkash = await insertTestAccount(
    db,
    name: say('bKash', 'বিকাশ'),
    type: AccountType.mobileBanking,
  );
  final bank = await insertTestAccount(
    db,
    name: say('Bank', 'ব্যাংক'),
    type: AccountType.bank,
  );
  final categories = await db.select(db.categories).get();
  int category(String name) =>
      categories.firstWhere((c) => c.name == name && !c.isArchived).id;

  Future<void> spend(
    int taka,
    int account,
    String name,
    DateTime date, [
    String note = '',
  ]) => addTransaction(
    db,
    type: TransactionType.expense,
    amount: taka * 100,
    accountId: account,
    categoryId: category(name),
    date: date,
    note: note,
  );

  for (var month = 5; month <= 10; month++) {
    await addTransaction(
      db,
      type: TransactionType.income,
      amount: 5200000,
      accountId: bank,
      categoryId: category('Salary'),
      date: DateTime(2026, month, 1, 10),
    );
    await spend(15000, bank, 'Rent', DateTime(2026, month, 3, 9));
    if (month == 10) continue;
    await spend(
      6200 + month * 310,
      bkash,
      'Groceries',
      DateTime(2026, month, 12, 9),
    );
    await spend(
      3400 - month * 120,
      cash,
      'Restaurants',
      DateTime(2026, month, 15, 9),
    );
    await spend(
      1900 + month * 90,
      cash,
      'Rickshaw',
      DateTime(2026, month, 18, 9),
    );
    await addTransaction(
      db,
      type: TransactionType.transfer,
      amount: 1400000,
      accountId: bank,
      toAccountId: bkash,
      date: DateTime(2026, month, 5, 9),
    );
    await addTransaction(
      db,
      type: TransactionType.transfer,
      amount: 700000,
      accountId: bank,
      toAccountId: cash,
      date: DateTime(2026, month, 5, 10),
    );
  }
  await spend(
    4800,
    bank,
    'Groceries',
    DateTime(2026, 10, 4, 12),
    say('Weekly bazar', 'সপ্তাহের বাজার'),
  );
  await spend(1450, bkash, 'Electricity', DateTime(2026, 10, 5, 18));
  await spend(
    2800,
    bkash,
    'Clothing',
    DateTime(2026, 10, 6, 18),
    say('Panjabi', 'পাঞ্জাবি'),
  );
  await spend(299, bkash, 'Mobile recharge', DateTime(2026, 10, 8, 12));
  await spend(
    1240,
    bkash,
    'Groceries',
    DateTime(2026, 10, 10, 19),
    say('Rice and eggs', 'চাল আর ডিম'),
  );
  await spend(60, cash, 'Rickshaw', DateTime(2026, 10, 10, 9));
  await spend(80, cash, 'Rickshaw', DateTime(2026, 10, 11, 8, 20));
  await spend(
    350,
    cash,
    'Restaurants',
    DateTime(2026, 10, 11, 13),
    say('Lunch with friends', 'বন্ধুদের সঙ্গে দুপুরের খাবার'),
  );

  Future<void> budget(int taka, [String? name]) => db.budgetsDao.insertBudget(
    BudgetsCompanion.insert(
      month: '2026-10',
      amount: taka * 100,
      categoryId: Value(name == null ? null : category(name)),
    ),
  );
  await budget(40000);
  await budget(9000, 'Food');
  await budget(2000, 'Transport');
  await budget(15000, 'Rent');
  await budget(3500, 'Shopping');

  final lent = await db
      .into(db.debts)
      .insert(
        DebtsCompanion.insert(
          person: say('Rahim', 'রহিম'),
          direction: DebtDirection.lent,
          amount: 500000,
          openedOn: DateTime(2026, 9, 10),
        ),
      );
  await db
      .into(db.debtPayments)
      .insert(
        DebtPaymentsCompanion.insert(
          debtId: lent,
          amount: 200000,
          paidOn: DateTime(2026, 10, 2),
        ),
      );
  await db
      .into(db.debts)
      .insert(
        DebtsCompanion.insert(
          person: say('Karim', 'করিম'),
          direction: DebtDirection.values.last,
          amount: 300000,
          openedOn: DateTime(2026, 9, 20),
        ),
      );
  for (final (name, target, saved) in [
    (say('Laptop', 'ল্যাপটপ'), 80000, 32000),
    (say('Eid', 'ঈদ'), 25000, 18500),
    (say("Cox's Bazar", 'কক্সবাজার'), 20000, 4000),
  ]) {
    final goal = await db
        .into(db.savingsGoals)
        .insert(SavingsGoalsCompanion.insert(name: name, target: target * 100));
    await db
        .into(db.goalEntries)
        .insert(
          GoalEntriesCompanion.insert(
            goalId: goal,
            amount: saved * 100,
            date: DateTime(2026, 10, 3),
          ),
        );
  }
}

void main() {
  for (final bangla in [false, true]) {
    final folder = bangla ? 'bn' : 'en';

    Future<void Function(String route)> start(
      WidgetTester tester,
      AppDatabase db,
      String mode,
    ) async {
      await tester.runAsync(loadRealFonts);
      tester.view.physicalSize = _size * 3;
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await _seed(db, bangla: bangla);
      await db.settingsDao.put('feature_mode', mode);
      await db.settingsDao.put('language', bangla ? 'bangla' : 'english');
      // As main() does it: the language is known before the first frame.
      final preferences = await SettingsRepository(db).load();
      setAppLanguage(preferences.language);
      addTearDown(() => setAppLanguage(AppLanguage.english));
      // Tests draw a shadow as a black line; these pictures need the shadow.
      debugDisableShadows = false;
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [initialPreferencesProvider.overrideWithValue(preferences)],
      );
      final router = ProviderScope.containerOf(
        tester.element(find.byType(Navigator).first),
      ).read(routerProvider);
      return router.go;
    }

    testWithDatabase(
      'the store pictures in Simple, $folder',
      skip: !_enabled,
      seedDefaults: true,
      (tester, db) async {
        final go = await start(tester, db, 'simple');
        await _snap(tester, folder, '1-home');

        go(AppRoutes.addTransaction);
        await tester.pumpAndSettle();
        await typeAmount(tester, '450');
        await _snap(tester, folder, '2-add');

        go(AppRoutes.transactions);
        await _snap(tester, folder, '3-transactions');
        go(AppRoutes.budget);
        await _snap(tester, folder, '4-budget');
        debugDisableShadows = true;
      },
    );

    testWithDatabase(
      'the store pictures in Full, $folder',
      skip: !_enabled,
      seedDefaults: true,
      (tester, db) async {
        final go = await start(tester, db, 'advanced');
        go(AppRoutes.reports);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(Scrollable).last, const Offset(0, -330));
        await _snap(tester, folder, '5-reports');
        go(AppRoutes.debts);
        await _snap(tester, folder, '6-loans');
        go(AppRoutes.goals);
        await _snap(tester, folder, '7-goals');
        go('/more');
        await _snap(tester, folder, '8-more');
        debugDisableShadows = true;
      },
    );
  }
}
