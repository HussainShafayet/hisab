// Draws every main screen and every screen of the More tab, with sample data,
// to PNG files in build/screenshots/review/<variant>/, in light, dark and
// Bangla, so a person can go through them without a phone:
//
//   SCREENSHOTS=1 flutter test test/screenshots/visual_review_test.dart
//
// Skipped in a normal `flutter test`. A screen that cannot be reached is
// printed (REVIEW skipped ...) and left out, the others are still drawn.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_router.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/bazar/data/bazar_repository.dart';
import 'package:hishab/features/challenges/data/challenges_repository.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/data/debts_repository.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/investments/data/investments_repository.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/metals/data/metals_repository.dart';
import 'package:hishab/features/metals/domain/metals.dart';
import 'package:hishab/features/recurring/data/recurring_repository.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/tags/data/tags_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../helpers/fake_file_gateway.dart';
import '../helpers/fixtures.dart';
import '../helpers/fonts.dart';
import '../helpers/pump_app.dart';

final _enabled = Platform.environment['SCREENSHOTS'] == '1';

class _ShotApp extends ConsumerWidget {
  const _ShotApp();

  ThemeData _withFallback(ThemeData theme) {
    const fallback = ['NotoSansBengali'];
    return theme.copyWith(
      textTheme: theme.textTheme.apply(fontFamilyFallback: fallback),
      primaryTextTheme: theme.primaryTextTheme.apply(
        fontFamilyFallback: fallback,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      theme: _withFallback(AppTheme.light()),
      darkTheme: _withFallback(AppTheme.dark()),
      routerConfig: ref.watch(routerProvider),
    );
  }
}

/// Sample data in every part of the app, so no screen is empty.
Future<void> _seed(AppDatabase db) async {
  final accounts = {
    for (final a in await db.accountsDao.getAll()) a.name: a.id,
  };
  final categories = await db.categoriesDao.getAll();
  int category(String name, {bool income = false}) {
    final named = categories.where((c) => c.name == name).firstOrNull;
    if (named != null) return named.id;
    return categories.firstWhere((c) => (c.type.name == 'income') == income).id;
  }

  Future<void> setOpening(String name, int poisha) =>
      (db.update(db.accounts)..where((a) => a.id.equals(accounts[name]!)))
          .write(AccountsCompanion(openingBalance: Value(poisha)));
  await setOpening('Cash', 150000);
  await setOpening('bKash', 80000);
  await setOpening('Bank', 2500000);

  Future<int> add(
    TransactionType type,
    int amount,
    String account,
    int day,
    String categoryName, {
    String note = '',
    int? tagId,
    bool income = false,
  }) async {
    final id = await addTransaction(
      db,
      type: type,
      amount: amount,
      accountId: accounts[account]!,
      categoryId: category(categoryName, income: income),
      date: DateTime(2026, 10, day, 12),
      note: note,
    );
    if (tagId != null) {
      await (db.update(db.transactions)..where((t) => t.id.equals(id))).write(
        TransactionsCompanion(tagId: Value(tagId)),
      );
    }
    return id;
  }

  final trip = await TagsRepository(db).createTag("Cox's Bazar trip");
  const expense = TransactionType.expense;
  await add(TransactionType.income, 4500000, 'Bank', 1, 'Salary', income: true);
  await add(expense, 480000, 'Bank', 4, 'Groceries', note: 'Bazar');
  await add(expense, 90000, 'Cash', 6, 'Ride sharing');
  await add(expense, 1200000, 'Bank', 9, 'Rent', note: 'October rent');
  await add(expense, 280000, 'Nagad', 5, 'Shopping');
  await add(expense, 29900, 'bKash', 10, 'Mobile recharge');
  await add(
    expense,
    124050,
    'bKash',
    10,
    'Groceries',
    note: 'Weekly bazar for the whole family and the guests',
  );
  await add(expense, 6000, 'Cash', 11, 'Bus & rickshaw', note: 'Rickshaw');
  // Written again and again, so Home offers them with one tap.
  for (var day = 5; day <= 7; day++) {
    await add(expense, 3000, 'Cash', day, 'Bus & rickshaw', note: 'Rickshaw');
    await add(expense, 2000, 'Cash', day, 'Groceries', note: 'Tea');
    await add(expense, 12000, 'bKash', day, 'Restaurants', note: 'Lunch');
  }
  await add(
    expense,
    35000,
    'Cash',
    11,
    'Restaurants',
    note: 'Lunch with Rahim',
    tagId: trip,
  );
  await add(expense, 450000, 'Bank', 8, 'Hotel', tagId: trip);

  Future<void> budget(int amount, {String? categoryName}) async =>
      db.budgetsDao.insertBudget(
        BudgetsCompanion.insert(
          month: '2026-10',
          amount: amount,
          categoryId: Value(
            categoryName == null ? null : category(categoryName),
          ),
        ),
      );
  await budget(4000000);
  await budget(800000, categoryName: 'Food');
  await budget(1200000, categoryName: 'Rent');
  await budget(300000, categoryName: 'Shopping');

  final debts = DebtsRepository(db);
  final taken = await debts.createDebt(
    person: 'Rahim',
    direction: DebtDirection.borrowed,
    amount: 1000000,
    openedOn: DateTime(2026, 10, 1, 10),
    dueOn: DateTime(2026, 10, 9),
    note: 'for the deposit',
    accountId: accounts['Bank'],
  );
  await debts.addCharge(
    taken,
    amount: 50000,
    chargedOn: DateTime(2026, 10, 10, 9),
    kind: DebtChargeKind.lateFee,
    accountId: accounts['Bank'],
  );
  final given = await debts.createDebt(
    person: 'Karim',
    direction: DebtDirection.lent,
    amount: 300000,
    openedOn: DateTime(2026, 10, 3, 10),
    accountId: accounts['Cash'],
  );
  await debts.addPayment(
    given,
    amount: 100000,
    paidOn: DateTime(2026, 10, 8, 10),
  );

  final goals = GoalsRepository(db);
  final eid = await goals.createGoal(name: 'Eid fund', target: 2000000);
  await goals.addEntry(eid, amount: 800000, date: DateTime(2026, 10, 5));
  await goals.createGoal(
    name: 'A new laptop for work',
    target: 8000000,
    targetDate: DateTime(2027, 3, 1),
  );

  await RecurringRepository(db).createRule(
    title: 'House rent',
    type: expense,
    amount: 1200000,
    accountId: accounts['Bank']!,
    categoryId: category('Rent'),
    frequency: RecurrenceFrequency.monthly,
    startDate: DateTime(2026, 9, 9),
  );

  final bazar = BazarRepository(db);
  await bazar.addItem('Rice (5 kg)', price: 38000);
  await bazar.addItem('Cooking oil', quantity: 2, price: 17500);
  await bazar.addItem('Eggs');

  await MetalsRepository(db).add(
    metal: Metal.gold,
    name: 'Wedding ring',
    milligrams: 23328,
    purity: 916,
  );

  final challenges = ChallengesRepository(db);
  await challenges.create(
    title: 'No rickshaw week',
    kind: ChallengeKind.noSpend,
    startDate: DateTime(2026, 10, 8),
    endDate: DateTime(2026, 10, 14),
  );
  await challenges.create(
    title: 'Under 5,000 on eating out',
    kind: ChallengeKind.limit,
    startDate: DateTime(2026, 10, 1),
    endDate: DateTime(2026, 10, 31),
    limit: 500000,
  );

  final investments = InvestmentsRepository(db);
  final shop = await investments.createInvestment(
    name: 'Cloth shop with Jamal',
    startedOn: DateTime(2026, 6, 1),
  );
  await investments.addEntry(
    shop,
    kind: InvestmentEntryKind.putIn,
    amount: 5000000,
    date: DateTime(2026, 6, 1),
  );
  await investments.addEntry(
    shop,
    kind: InvestmentEntryKind.profit,
    amount: 650000,
    date: DateTime(2026, 9, 30),
  );
}

class _Review {
  _Review(this.tester, this.key, this.dir);

  final WidgetTester tester;
  final GlobalKey key;
  final String dir;
  var _n = 0;

  Future<void> shot(String name) async {
    await tester.pumpAndSettle();
    _n++;
    final file = '$dir/${_n.toString().padLeft(2, '0')}_$name.png';
    await tester.runAsync(() async {
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 1);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File(file)
        ..createSync(recursive: true)
        ..writeAsBytesSync(data!.buffer.asUint8List());
    });
  }

  /// Runs [body]; a screen that cannot be reached is reported and skipped.
  Future<void> attempt(String name, Future<void> Function() body) async {
    try {
      await body();
    } on Object catch (error) {
      // ignore: avoid_print
      print('REVIEW skipped $name: ${error.toString().split('\n').first}');
    }
    await toTabs();
  }

  /// Back to the screen with the bottom bar.
  Future<void> toTabs() async {
    for (var i = 0; i < 6; i++) {
      if (find.byType(NavigationBar).evaluate().isNotEmpty) return;
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
    }
  }

  Future<void> tab(String label) async {
    await toTabs();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(tr(label)),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> more(String title) async {
    await tab('More');
    if (title == 'Help & guide') {
      await tester.tap(find.byKey(const ValueKey('more-help')));
      await tester.pumpAndSettle();
    } else {
      await tapMoreRow(tester, tr(title));
    }
  }

  Future<void> scroll(double dy) async {
    await tester.drag(find.byType(Scrollable).first, Offset(0, dy));
    await tester.pumpAndSettle();
  }
}

Future<void> _variant(
  WidgetTester tester,
  AppDatabase db,
  String name, {
  bool dark = false,
  bool bangla = false,
}) async {
  await tester.runAsync(loadRealFonts);
  await initializeDateFormatting('en');
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  if (dark) {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearAllTestValues);
  }
  await _seed(db);
  if (bangla) setAppLanguage(AppLanguage.bangla);

  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(() => testNow),
        fileGatewayProvider.overrideWithValue(FakeFileGateway()),
      ],
      child: RepaintBoundary(key: key, child: const _ShotApp()),
    ),
  );
  await tester.pumpAndSettle();
  final review = _Review(tester, key, 'build/screenshots/review/$name');
  final dir = Directory(review.dir);
  if (dir.existsSync()) dir.deleteSync(recursive: true);

  await review.attempt('home', () async {
    await review.shot('home');
    await review.scroll(-700);
    await review.shot('home_scrolled');
  });
  await review.attempt('transactions', () async {
    await review.tab('Transactions');
    await review.shot('transactions');
  });
  await review.attempt('add form', () async {
    await review.tab('Transactions');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await review.shot('add_form');
  });
  await review.attempt('budget', () async {
    await review.tab('Budget');
    await review.shot('budget');
    await review.scroll(-600);
    await review.shot('budget_scrolled');
  });
  await review.attempt('reports', () async {
    await review.tab('Reports');
    await review.shot('reports');
    await review.scroll(-700);
    await review.shot('reports_charts');
  });
  await review.attempt('more list', () async {
    await review.tab('More');
    await review.shot('more');
  });

  Future<void> screen(String title, String shotName) =>
      review.attempt(title, () async {
        await review.more(title);
        await review.shot(shotName);
      });

  await screen('Help & guide', 'help');
  await review.attempt('accounts', () async {
    await review.more('Accounts');
    await review.shot('accounts');
    await tester.tap(
      find.byWidgetPredicate(
        (w) => w is AccountCard && w.account.name == 'Cash',
      ),
    );
    await tester.pumpAndSettle();
    await review.shot('account_page');
    await tester.tap(find.byKey(const ValueKey('detail-audit')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byKey(const ValueKey('audit-amount')),
        matching: find.byType(TextField),
      ),
      '246',
    );
    await tester.pumpAndSettle();
    await review.shot('balance_audit');
  });
  await review.attempt('loans', () async {
    await review.more('Loans');
    await review.shot('loans_get');
    await tester.tap(find.byKey(const ValueKey('tab-give')));
    await tester.pumpAndSettle();
    await review.shot('loans_give');
    await tester.tap(find.byKey(const ValueKey('tab-people')));
    await tester.pumpAndSettle();
    await review.shot('loans_people');
    await tester.tap(find.byKey(const ValueKey('tab-give')));
    await tester.pumpAndSettle();
    final rows = find.byWidgetPredicate(
      (w) =>
          w.key is ValueKey<String> &&
          (w.key! as ValueKey<String>).value.startsWith('debt-') &&
          RegExp(r'^debt-\d+$').hasMatch((w.key! as ValueKey<String>).value),
    );
    await tester.tap(rows.first);
    await tester.pumpAndSettle();
    await review.shot('loan_detail');
    await review.scroll(-500);
    await review.shot('loan_detail_scrolled');
  });
  await screen('Investments', 'investments');
  await screen('Gold & silver', 'metals');
  await review.attempt('goals', () async {
    await review.more('Savings goals');
    await review.shot('goals');
    await tester.tap(find.byKey(const ValueKey('goal-1')));
    await tester.pumpAndSettle();
    await review.shot('goal_detail');
  });
  await screen('Recurring', 'recurring');
  await screen('Bazar list', 'bazar');
  await review.attempt('tags', () async {
    await review.more('Trips & events');
    await review.shot('tags');
    await tester.tap(find.byKey(const ValueKey('tag-row-1')));
    await tester.pumpAndSettle();
    await review.shot('tag_detail');
  });
  await screen('Split a bill', 'split_bill');
  await screen('Zakat', 'zakat');
  await screen('Insights & habits', 'insights');
  await screen('Month wrapped', 'wrapped');
  await screen('Challenges', 'challenges');
  await screen('Badges', 'badges');
  await review.attempt('categories', () async {
    await review.more('Categories');
    await review.shot('categories');
    await review.scroll(-900);
    await review.shot('categories_scrolled');
  });
  await screen('Entries to check', 'data_check');
  await review.attempt('backup', () async {
    await review.more('Backup & export');
    await review.shot('backup');
    await review.scroll(-600);
    await review.shot('backup_scrolled');
  });
  await review.attempt('settings', () async {
    await review.more('Settings');
    await review.shot('settings');
    await openSettingsPage(review.tester, 'privacy');
    await review.shot('settings_privacy');
    await review.tester.binding.handlePopRoute();
    await review.tester.pumpAndSettle();
    await openSettingsPage(review.tester, 'data');
    await review.shot('settings_data');
  });
}

void main() {
  testWithDatabase(
    'review screens, light',
    skip: !_enabled,
    seedDefaults: true,
    (tester, db) => _variant(tester, db, 'light'),
  );
  testWithDatabase(
    'review screens, dark',
    skip: !_enabled,
    seedDefaults: true,
    (tester, db) => _variant(tester, db, 'dark', dark: true),
  );
  testWithDatabase(
    'review screens, Bangla',
    skip: !_enabled,
    seedDefaults: true,
    (tester, db) => _variant(tester, db, 'bangla', bangla: true),
  );
}
