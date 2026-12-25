import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/router/app_router.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';

import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/fonts.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';

Finder key(String name) => find.byKey(ValueKey(name));

Future<void> tapKey(WidgetTester tester, String name) async {
  await tester.ensureVisible(key(name));
  await tester.pumpAndSettle();
  await tester.tap(key(name));
  await tester.pumpAndSettle();
}

Future<List<TransactionRow>> rows(AppDatabase db) =>
    db.select(db.transactions).get();

Future<void> choosePart(WidgetTester tester, int index, int id) async {
  await tapKey(tester, 'split-category-$index');
  await tapKey(tester, 'category-option-$id');
}

/// What each category will hold, from the top down.
List<String> shifts(WidgetTester tester, {String name = 'standing-after'}) => [
  for (final text in tester.widgetList<Text>(key(name))) text.data!,
];

void main() {
  testWithDatabase('the parts say how their category and budget stand', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    final fish = await db.categoriesDao.insertCategory(
      CategoriesCompanion.insert(
        name: 'Fish',
        type: CategoryType.expense,
        parentId: Value(b.food),
        icon: const Value('restaurant'),
        color: const Value(0xFFEF5350),
      ),
    );
    await db.budgetsDao.insertBudget(
      BudgetsCompanion.insert(
        month: '2026-10',
        categoryId: Value(b.food),
        amount: 100000,
      ),
    );
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: 20000,
      accountId: b.cash,
      categoryId: fish,
      date: DateTime(2026, 10, 3, 12),
    );
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    await tapKey(tester, 'split-open');
    await choosePart(tester, 0, b.food);
    await tapKey(tester, 'split-category-1');
    await tapKey(tester, 'category-expand-${b.food}');
    await tapKey(tester, 'category-option-$fish');
    // Before anything is typed, only how they stand now.
    expect(shifts(tester, name: 'standing-now'), ['৳200.00', '৳200.00']);
    expect(shifts(tester), isEmpty);

    await tester.enterText(key('split-amount-0'), '100');
    await tester.enterText(key('split-amount-1'), '50');
    await tester.pumpAndSettle();
    // Fish is inside Food, so Food gets both; the budget is the same one.
    expect(shifts(tester), ['৳350.00', '৳250.00']);
    const budget = 'Budget for Food: ৳800.00 left, ৳650.00 after this';
    expect(shifts(tester, name: 'standing-budget'), [budget, budget]);

    await tapKey(tester, 'split-done');
    expect(shifts(tester), ['৳350.00', '৳250.00']);
  });

  testWithDatabase('one expense is shared over two categories', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    await typeAmount(tester, '1000');
    await tapKey(tester, 'split-open');

    await choosePart(tester, 0, b.food);
    await tester.enterText(key('split-amount-0'), '650');
    await tester.pump();
    expect(find.text('৳350.00 left to give'), findsOneWidget);
    expect(tester.widget<FilledButton>(key('split-done')).onPressed, isNull);

    await choosePart(tester, 1, b.transport);
    await tapKey(tester, 'split-rest-1');
    expect(find.text('It adds up.'), findsOneWidget);
    await tapKey(tester, 'split-done');

    expect(key('split-summary'), findsOneWidget);
    // Each part says how its own category stands, with its own amount.
    expect(shifts(tester), ['৳650.00', '৳350.00']);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final saved = await rows(db);
    expect([for (final r in saved) r.amount], [65000, 35000]);
    expect([for (final r in saved) r.categoryId], [b.food, b.transport]);
    expect(saved.first.date, saved.last.date);
  });

  testWithDatabase('an amount changed after the split is not saved', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    // Without an amount the parts make it.
    await tapKey(tester, 'split-open');
    await choosePart(tester, 0, b.food);
    await tester.enterText(key('split-amount-0'), '60');
    await choosePart(tester, 1, b.transport);
    await tester.enterText(key('split-amount-1'), '40');
    await tester.pump();
    await tapKey(tester, 'split-done');
    expect(find.text('100'), findsWidgets);

    await typeAmount(tester, '90');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.textContaining('The parts add up to'), findsOneWidget);
    expect(await rows(db), isEmpty);

    // Back to one category, it saves as one.
    await tapKey(tester, 'split-clear');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect((await rows(db)).single.amount, 9000);
  });

  testWithDatabase('leaving the page with parts written asks first', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    await tapKey(tester, 'split-open');
    await tester.enterText(key('split-amount-0'), '60');
    await tester.pump();

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tapKey(tester, 'discard-keep');
    expect(key('split-done'), findsOneWidget);

    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tapKey(tester, 'discard-leave');
    expect(key('split-done'), findsNothing);
    expect(key('split-summary'), findsNothing);
  });

  testWithDatabase('a balance fix cannot be split', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    final before = {for (final r in await rows(db)) r.id};
    final accounts = AccountsRepository(db);
    // Below what is there, so the fix is an expense.
    await accounts.adjustBalance(b.cash, targetBalance: -5000);
    final fix = (await rows(db)).firstWhere((r) => !before.contains(r.id));
    expect(fix.isAdjustment, isTrue);
    await pumpAppWithDatabase(tester, db);
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
        .read(routerProvider)
        .go(AppRoutes.editTransaction(fix.id));
    await tester.pumpAndSettle();

    expect(find.text('Edit transaction'), findsOneWidget);
    expect(key('split-open'), findsNothing);
  });

  testWithDatabase('an income has no split', (tester, db) async {
    useTallScreen(tester);
    await seedBasics(db);
    await pumpAppWithDatabase(tester, db);
    await openAddForm(tester);
    expect(key('split-open'), findsOneWidget);

    await tester.tap(find.text('Income').last);
    await tester.pumpAndSettle();
    expect(key('split-open'), findsNothing);
  });

  testWithDatabase('the page and the form fit a small phone, big letters', (
    tester,
    db,
  ) async {
    await tester.runAsync(loadRealFonts);
    final b = await seedBasics(db);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpAppWithDatabase(tester, db);
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
        .read(routerProvider)
        .go(AppRoutes.addTransaction);
    await tester.pumpAndSettle();

    await tapKey(tester, 'split-open');
    await choosePart(tester, 0, b.food);
    await tester.enterText(key('split-amount-0'), '99999999999.50');
    await tester.pumpAndSettle();
    // The second part is below, not built yet.
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await choosePart(tester, 1, b.transport);
    await tester.enterText(key('split-amount-1'), '40');
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tapKey(tester, 'split-done');

    expect(key('split-summary'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
