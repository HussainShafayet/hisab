import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/test_database.dart';

final now = DateTime(2026, 12, 8, 10);
final day = DateTime(2026, 12, 1);

void main() {
  late AppDatabase db;
  late GoalsRepository repo;

  setUp(() {
    db = createTestDatabase();
    repo = GoalsRepository(db);
  });
  tearDown(() => db.close());

  Future<int> makeGoal({String name = 'Umrah', int? categoryId}) =>
      repo.createGoal(name: name, target: 30000000, categoryId: categoryId);

  Future<Map<String, int>> balances() async => {
    for (final a in await AccountsRepository(db).watchAccounts().first)
      a.account.name: a.balance,
  };

  Future<List<GoalEntry>> entriesOf(int goal) => repo.watchEntries(goal).first;

  group('goal categories', () {
    test('are made, listed by name, renamed and given an icon', () async {
      final bike = await repo.createCategory(name: ' Bike ', icon: 'bike');
      await repo.createCategory(name: 'Emergency fund', icon: 'emergency');

      await repo.updateCategory(bike, name: 'Vehicle', icon: 'car');

      final all = await repo.watchCategories().first;
      expect([for (final c in all) c.name], ['Emergency fund', 'Vehicle']);
      expect(all.last.icon, 'car');
    });

    test('refuse an empty name, or one that is already there', () async {
      await repo.createCategory(name: 'Wedding');
      expect(repo.createCategory(name: '  '), throwsValidation());
      expect(
        repo.createCategory(name: 'wedding'),
        throwsValidation('already exists'),
      );
      final other = await repo.createCategory(name: 'Home');
      expect(
        repo.updateCategory(other, name: 'WEDDING', icon: 'home'),
        throwsValidation('already exists'),
      );
      // Its own name, in other capitals, is fine.
      await repo.updateCategory(other, name: 'HOME', icon: 'home');
    });

    test('an unknown icon becomes the plain one', () async {
      final id = await repo.createCategory(name: 'Gadget', icon: 'rocket');
      final made = (await repo.watchCategories().first).single;
      expect(made.id, id);
      expect(made.icon, defaultGoalIcon);
    });

    test('a goal keeps its category, and a missing one is refused', () async {
      final category = await repo.createCategory(name: 'Hajj & Umrah');
      final goal = await makeGoal(categoryId: category);
      expect((await repo.getGoal(goal))!.goal.categoryId, category);

      await repo.updateGoal(goal, name: 'Umrah', target: 100, categoryId: null);
      expect((await repo.getGoal(goal))!.goal.categoryId, isNull);

      expect(makeGoal(categoryId: 999), throwsValidation());
    });

    test(
      'deleting one leaves its goals without it; Undo puts them back',
      () async {
        final category = await repo.createCategory(name: 'Travel');
        final a = await makeGoal(name: 'Cox', categoryId: category);
        final b = await makeGoal(name: 'Sylhet', categoryId: category);
        final other = await makeGoal(name: 'Phone');

        final deleted = await repo.deleteCategory(category);

        expect(await repo.watchCategories().first, isEmpty);
        for (final id in [a, b]) {
          expect((await repo.getGoal(id))!.goal.categoryId, isNull);
        }
        // A goal moved to no category meanwhile stays out after Undo only if it
        // was not in it; the two that were come back.
        final back = await repo.restoreCategory(deleted!);
        expect(back, category);
        for (final id in [a, b]) {
          expect((await repo.getGoal(id))!.goal.categoryId, category);
        }
        expect((await repo.getGoal(other))!.goal.categoryId, isNull);
      },
    );

    test('Undo gives a new id when the old one was taken', () async {
      final category = await repo.createCategory(name: 'Travel');
      final goal = await makeGoal(categoryId: category);
      final deleted = await repo.deleteCategory(category);
      // A backup restored meanwhile can bring back a category with that id.
      await db.goalsDao.insertCategory(
        GoalCategoriesCompanion.insert(id: Value(category), name: 'Other'),
      );

      final back = await repo.restoreCategory(deleted!);

      expect(back, isNot(category));
      expect((await repo.getGoal(goal))!.goal.categoryId, back);
    });

    test('deleting one that is not there returns null', () async {
      expect(await repo.deleteCategory(42), isNull);
    });
  });

  group('moving the money', () {
    late int wallet;
    late int matir;
    late int bkash;

    setUp(() async {
      wallet = await insertTestAccount(db, name: 'Wallet');
      matir = await insertTestAccount(db, name: 'Matir bank');
      bkash = await insertTestAccount(
        db,
        name: 'bKash',
        type: AccountType.mobileBanking,
      );
    });

    test('putting in from Wallet to Matir bank is a transfer', () async {
      final goal = await makeGoal();

      await repo.addEntry(
        goal,
        amount: 1000,
        date: day,
        note: 'coins',
        accountId: wallet,
        placeId: matir,
      );

      expect(await balances(), {
        'Wallet': -1000,
        'Matir bank': 1000,
        'bKash': 0,
      });
      final entry = (await entriesOf(goal)).single;
      expect(entry.fromAccountId, wallet);
      expect(entry.toAccountId, matir);
      expect(entry.placeId, matir);
      final move = (await db.transactionsDao.getAll()).single;
      expect(move.type, TransactionType.transfer);
      expect(move.note, 'Umrah: coins');
      // The place is remembered for next time.
      expect((await repo.getGoal(goal))!.goal.accountId, matir);
    });

    test('only recorded changes no account', () async {
      final goal = await makeGoal();
      await repo.addEntry(goal, amount: 1000, date: day);

      expect(await balances(), {'Wallet': 0, 'Matir bank': 0, 'bKash': 0});
      expect(await db.transactionsDao.getAll(), isEmpty);
      expect((await entriesOf(goal)).single.moved, isFalse);
    });

    test('taking out moves it back, from the place to the account', () async {
      final goal = await makeGoal();
      await repo.addEntry(
        goal,
        amount: 1000,
        date: day,
        accountId: wallet,
        placeId: matir,
      );

      await repo.addEntry(
        goal,
        amount: -400,
        date: day,
        accountId: bkash,
        placeId: matir,
      );

      expect(await balances(), {
        'Wallet': -1000,
        'Matir bank': 600,
        'bKash': 400,
      });
      expect(await repo.heldByPlaceOf(goal), {matir: 600});
    });

    test('taking more out of a place than it holds is refused', () async {
      final goal = await makeGoal();
      await repo.addEntry(goal, amount: 5000, date: day);
      await repo.addEntry(
        goal,
        amount: 1000,
        date: day,
        accountId: wallet,
        placeId: matir,
      );

      expect(
        repo.addEntry(
          goal,
          amount: -2000,
          date: day,
          accountId: wallet,
          placeId: matir,
        ),
        throwsValidation('Only'),
      );
    });

    test(
      'the same account on both sides, or a missing place, is refused',
      () async {
        final goal = await makeGoal();
        expect(
          repo.addEntry(
            goal,
            amount: 100,
            date: day,
            accountId: wallet,
            placeId: wallet,
          ),
          throwsValidation(),
        );
        expect(
          repo.addEntry(goal, amount: 100, date: day, accountId: wallet),
          throwsValidation(),
        );
        // Nothing was saved by the refused ones.
        expect(await entriesOf(goal), isEmpty);
        expect(await db.transactionsDao.getAll(), isEmpty);
      },
    );

    test('a credit card cannot hold or give the money', () async {
      final card = await insertTestAccount(
        db,
        name: 'Card',
        type: AccountType.creditCard,
      );
      final goal = await makeGoal();
      expect(
        repo.addEntry(
          goal,
          amount: 100,
          date: day,
          accountId: card,
          placeId: matir,
        ),
        throwsValidation('credit card'),
      );
    });

    test('removing a moved entry removes its transfer', () async {
      final goal = await makeGoal();
      await repo.addEntry(
        goal,
        amount: 1000,
        date: day,
        accountId: wallet,
        placeId: matir,
      );

      await repo.deleteEntry((await entriesOf(goal)).single.id);

      expect(await db.transactionsDao.getAll(), isEmpty);
      expect(await balances(), {'Wallet': 0, 'Matir bank': 0, 'bKash': 0});
    });

    test(
      'a transfer deleted on its own leaves the entry only recorded',
      () async {
        final goal = await makeGoal();
        await repo.addEntry(
          goal,
          amount: 1000,
          date: day,
          accountId: wallet,
          placeId: matir,
        );
        final move = (await db.transactionsDao.getAll()).single;

        await db.transactionsDao.deleteTransaction(move.id);

        final entry = (await entriesOf(goal)).single;
        expect(entry.amount, 1000);
        expect(entry.moved, isFalse);
      },
    );

    test(
      'deleting a goal keeps its transfers; Undo links them again',
      () async {
        final goal = await makeGoal();
        await repo.addEntry(
          goal,
          amount: 1000,
          date: day,
          accountId: wallet,
          placeId: matir,
        );
        final deleted = await repo.deleteGoal(goal);

        expect(await balances(), {
          'Wallet': -1000,
          'Matir bank': 1000,
          'bKash': 0,
        });

        final back = await repo.restoreGoal(deleted!);
        expect((await entriesOf(back)).single.toAccountId, matir);
        expect((await repo.getGoal(back))!.goal.accountId, matir);
      },
    );
  });

  group('backup', () {
    test('keeps the categories, the place and the transfers', () async {
      final wallet = await insertTestAccount(db, name: 'Wallet');
      final matir = await insertTestAccount(db, name: 'Matir bank');
      final category = await repo.createCategory(name: 'Hajj & Umrah');
      final goal = await makeGoal(categoryId: category);
      await repo.addEntry(
        goal,
        amount: 1000,
        date: day,
        accountId: wallet,
        placeId: matir,
      );
      final backup = await BackupRepository(db).buildBackup(now);
      final other = createTestDatabase();
      addTearDown(other.close);

      await BackupRepository(other).restore(BackupData.decode(backup.encode()));

      final restored = GoalsRepository(other);
      expect(
        (await restored.watchCategories().first).single.name,
        'Hajj & Umrah',
      );
      final item = (await restored.watchGoals().first).single;
      expect(item.goal.categoryId, category);
      expect(item.goal.accountId, matir);
      final entry = (await restored.watchEntries(goal).first).single;
      expect(entry.fromAccountId, wallet);
      expect(entry.toAccountId, matir);
    });

    test('an older file without goal categories still reads', () async {
      await makeGoal();
      final backup = await BackupRepository(db).buildBackup(now);
      final json = jsonDecode(backup.encode()) as Map<String, Object?>;
      json['formatVersion'] = 16;
      json.remove('goalCategories');

      final read = BackupData.fromJson(json);

      expect(read.goalCategories, isEmpty);
      expect(read.goals.single.categoryId, isNull);
    });

    test('refuses a goal whose category is not in the file', () async {
      final category = await repo.createCategory(name: 'Bike');
      await makeGoal(categoryId: category);
      final backup = await BackupRepository(db).buildBackup(now);
      final json = jsonDecode(backup.encode()) as Map<String, Object?>;
      json['goalCategories'] = <Object?>[];

      expect(() => BackupData.fromJson(json), throwsValidation('category'));
    });
  });

  group('the goal money in each place', () {
    GoalEntry entry(int amount, {int? from, int? to}) => GoalEntry(
      id: 1,
      goalId: 1,
      amount: amount,
      date: day,
      note: '',
      fromAccountId: from,
      toAccountId: to,
    );

    test('adds what went in and takes off what came out', () {
      expect(
        heldByPlace([
          entry(1000, from: 1, to: 2),
          entry(500, from: 1, to: 3),
          entry(-300, from: 2, to: 1),
          entry(700),
          entry(-500, from: 3, to: 1),
        ]),
        {2: 700},
      );
    });
  });

  group('grouping the goals', () {
    GoalWithSaved goal(int id, {int? category}) => GoalWithSaved(
      goal: SavingsGoal(
        id: id,
        name: 'G$id',
        target: 100,
        icon: defaultGoalIcon,
        createdAt: day,
        categoryId: category,
      ),
      saved: 0,
    );
    const bike = GoalCategory(id: 1, name: 'Bike', icon: 'bike');
    const home = GoalCategory(id: 2, name: 'Home', icon: 'home');

    test('in the order of the categories, with no category last', () {
      final groups = groupGoals(
        [
          goal(1),
          goal(2, category: 2),
          goal(3, category: 1),
          goal(4, category: 9),
        ],
        [bike, home],
      );
      expect(
        [for (final g in groups) g.category?.name],
        ['Bike', 'Home', null],
      );
      expect([for (final g in groups.last.goals) g.goal.id], [1, 4]);
    });

    test('leaves out a category with no goals', () {
      final groups = groupGoals([goal(1, category: 2)], [bike, home]);
      expect([for (final g in groups) g.category], [home]);
    });
  });
}
