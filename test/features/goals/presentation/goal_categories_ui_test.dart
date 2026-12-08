import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

void main() {
  group('goal categories', () {
    testWithDatabase('are made from a pick, and deleted with Undo', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Savings goals');
      await tapKey(tester, 'goal-categories');

      expect(find.text('No goal categories yet'), findsOneWidget);

      await tapKey(tester, 'new-goal-category');
      await tapKey(tester, 'goal-category-pick-Emergency fund');
      await tapKey(tester, 'goal-category-save');

      final made = await db.goalsDao.getAllCategories();
      expect(made.single.name, 'Emergency fund');
      expect(made.single.icon, 'emergency');
      expect(find.text('Emergency fund'), findsOneWidget);

      await tapKey(tester, 'delete-goal-category-${made.single.id}');
      expect(await db.goalsDao.getAllCategories(), isEmpty);
      expect(find.text('"Emergency fund" deleted'), findsOneWidget);

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await db.goalsDao.getAllCategories(), hasLength(1));
    });

    testWithDatabase('are renamed by tapping them', (tester, db) async {
      useTallScreen(tester);
      final id = await GoalsRepository(db).createCategory(name: 'Bike');
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Savings goals');
      await tapKey(tester, 'goal-categories');

      await tapKey(tester, 'goal-category-$id');
      await tester.enterText(
        find.byKey(const ValueKey('goal-category-name')),
        'Vehicle',
      );
      await tapKey(tester, 'goal-category-icon-car');
      await tapKey(tester, 'goal-category-save');

      final row = (await db.goalsDao.getAllCategories()).single;
      expect(row.name, 'Vehicle');
      expect(row.icon, 'car');
    });

    testWithDatabase('are chosen on a goal, which is then grouped', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final repo = GoalsRepository(db);
      final hajj = await repo.createCategory(name: 'Hajj', icon: 'travel');
      await repo.createGoal(name: 'Phone', target: 100);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Savings goals');

      await tester.tap(find.byType(FloatingActionButton));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('goal-name')), 'Umrah');
      await tester.enterText(
        find.byKey(const ValueKey('goal-target')),
        '300000',
      );
      await tapKey(tester, 'goal-category-chip-$hajj');
      await tapKey(tester, 'goal-save');

      final goal = (await db.goalsDao.getAllGoals()).last;
      expect(goal.categoryId, hajj);
      // A goal on the plain icon takes the category's.
      expect(goal.icon, 'travel');
      expect(find.byKey(ValueKey('goal-group-$hajj')), findsOneWidget);
      expect(find.byKey(const ValueKey('goal-group-none')), findsOneWidget);
    });
  });

  group('putting money in', () {
    testWithDatabase('from Wallet into Matir bank moves it', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final wallet = await insertTestAccount(db, name: 'Wallet');
      final matir = await insertTestAccount(db, name: 'Matir bank');
      final goal = await GoalsRepository(db)
          .createGoal(name: 'Umrah', target: 100000);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Savings goals');
      await tapKey(tester, 'goal-$goal');

      await tapKey(tester, 'put-in');
      await tester.enterText(
        find.byKey(const ValueKey('goal-money-amount')),
        '10',
      );
      await tapKey(tester, 'goal-money-from-false');
      await tester.tap(find.text('Wallet').last);
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('goal-money-place-$wallet')), findsOneWidget);
      await tapKey(tester, 'goal-money-save');

      final move = (await db.transactionsDao.getAll()).single;
      expect(move.type, TransactionType.transfer);
      expect(move.accountId, wallet);
      expect(move.toAccountId, matir);
      expect(move.amount, 1000);
      expect(find.byKey(const ValueKey('goal-where')), findsOneWidget);
      expect(find.byKey(ValueKey('goal-where-$matir')), findsOneWidget);
      expect(find.textContaining('Wallet → Matir bank'), findsOneWidget);
    });

    testWithDatabase('only recorded keeps the accounts as they were', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await insertTestAccount(db, name: 'Wallet');
      await insertTestAccount(db, name: 'Matir bank');
      final goal = await GoalsRepository(db)
          .createGoal(name: 'Umrah', target: 100000);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Savings goals');
      await tapKey(tester, 'goal-$goal');

      await tapKey(tester, 'put-in');
      await tester.enterText(
        find.byKey(const ValueKey('goal-money-amount')),
        '10',
      );
      await tapKey(tester, 'goal-money-save');

      expect(await db.transactionsDao.getAll(), isEmpty);
      expect(find.byKey(const ValueKey('goal-where')), findsNothing);
    });
  });
}
