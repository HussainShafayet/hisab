import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/notifications/alert_kind.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/metals/domain/metals.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// A test database is made at the current version. This takes the columns that
/// were added after [version] back out, so the file looks as that version left
/// it and the upgrade can add them again.
Future<void> dropColumnsAfter(AppDatabase db, int version) async {
  if (version < 27) {
    await db.customStatement('DROP TABLE IF EXISTS receipt_photos');
  }
  if (version < 26) {
    await db.customStatement(
      'ALTER TABLE accounts DROP COLUMN usd_matched_due',
    );
    await db.customStatement('ALTER TABLE accounts DROP COLUMN usd_matched_at');
  }
  if (version < 25) {
    await db.customStatement('ALTER TABLE accounts DROP COLUMN usd_reset');
    await db.customStatement(
      'ALTER TABLE accounts DROP COLUMN usd_cycle_start',
    );
    await db.customStatement(
      'ALTER TABLE accounts DROP COLUMN usd_used_before',
    );
  }
  if (version < 24) {
    // The goal columns have foreign keys, which SQLite cannot drop one by
    // one: the goal tables are made again without them.
    final rows = await db
        .customSelect(
          'SELECT name, sql FROM sqlite_master WHERE name IN '
          "('savings_goals', 'goal_entries', 'idx_goal_entries_goal_id')",
        )
        .get();
    final sqlOf = {
      for (final row in rows) row.read<String>('name'): row.read<String>('sql'),
    };
    String without(String sql, List<String> columns) {
      for (final column in columns) {
        sql = sql.replaceAll(RegExp(',\\s*"$column"[^,]*(?=,|\\))'), '');
      }
      return sql;
    }

    final goals = sqlOf['savings_goals'];
    final entries = sqlOf['goal_entries'];
    if (goals != null && entries != null) {
      await db.customStatement('DROP TABLE goal_entries');
      await db.customStatement('DROP TABLE savings_goals');
      await db.customStatement(without(goals, ['category_id', 'account_id']));
      await db.customStatement(without(entries, ['transaction_id']));
      await db.customStatement(sqlOf['idx_goal_entries_goal_id']!);
    }
    await db.customStatement('DROP TABLE IF EXISTS goal_categories');
    await db.customStatement('DROP TABLE IF EXISTS category_images');
  }
  if (version < 22) {
    // A test of an old version may have dropped the table already.
    final lines = await db
        .customSelect(
          "SELECT 1 FROM sqlite_master WHERE type = 'table' "
          "AND name = 'investment_entries'",
        )
        .get();
    if (lines.isNotEmpty) {
      await db.customStatement(
        'ALTER TABLE investment_entries DROP COLUMN source_entry_id',
      );
      await db.customStatement(
        'ALTER TABLE investment_entries DROP COLUMN held_transaction_id',
      );
    }
  }
  if (version < 21) {
    await db.customStatement('DROP TABLE debt_charges');
    // A test of an old version may have dropped the table already.
    final payments = await db
        .customSelect(
          "SELECT 1 FROM sqlite_master WHERE type = 'table' "
          "AND name = 'debt_payments'",
        )
        .get();
    if (payments.isNotEmpty) {
      await db.customStatement(
        'ALTER TABLE debt_payments DROP COLUMN fee_transaction_id',
      );
    }
  }
  if (version < 17) {
    await db.customStatement('DROP TABLE import_batches');
    await db.customStatement(
      'ALTER TABLE transactions DROP COLUMN import_batch_id',
    );
  }
  // Before the table itself is dropped, for the older versions.
  if (version < 16) {
    await db.customStatement('ALTER TABLE notification_log DROP COLUMN seen');
    await db.customStatement('ALTER TABLE budgets DROP COLUMN no_carry');
    await db.customStatement('ALTER TABLE challenges DROP COLUMN repeats');
  }
  if (version < 6) {
    await db.customStatement('ALTER TABLE accounts DROP COLUMN credit_limit');
    await db.customStatement('ALTER TABLE accounts DROP COLUMN bill_due_day');
  }
  if (version < 7) {
    await db.customStatement('ALTER TABLE accounts DROP COLUMN usd_limit');
    await db.customStatement('ALTER TABLE transactions DROP COLUMN usd_amount');
  }
  if (version < 9) {
    await db.customStatement('ALTER TABLE transactions DROP COLUMN tag_id');
    await db.customStatement('DROP TABLE tags');
  }
  if (version < 10) {
    await db.customStatement('DROP TABLE shopping_items');
    await db.customStatement('DROP TABLE item_prices');
  }
  if (version < 11) {
    await db.customStatement('DROP TABLE metal_holdings');
  }
  if (version < 12) {
    await db.customStatement('ALTER TABLE transactions DROP COLUMN feeling');
  }
  if (version < 13) {
    await db.customStatement('DROP TABLE investment_entries');
    await db.customStatement('DROP TABLE investments');
  }
  if (version < 14) {
    await db.customStatement('DROP TABLE notification_log');
  }
  if (version < 15) {
    await db.customStatement('DROP TABLE challenges');
  }
}

void main() {
  test(
    'upgrading from version 1 adds is_adjustment and marks old corrections',
    () async {
      final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');

      // Build a database as the first version of the app left it: no
      // is_adjustment column, user_version 1, with a correction in it.
      var db = AppDatabase.withExecutor(
        NativeDatabase(file),
        seedDefaults: false,
      );
      final account = await db.accountsDao.insertAccount(
        AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
      );
      final food = await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(name: 'Food', type: CategoryType.expense),
      );
      final correction = await db.categoriesDao.insertCategory(
        CategoriesCompanion.insert(
          name: balanceAdjustmentCategoryName,
          type: CategoryType.income,
        ),
      );
      Future<int> add(int category, int amount, TransactionType type) =>
          db.transactionsDao.insertTransaction(
            TransactionsCompanion.insert(
              type: type,
              amount: amount,
              accountId: account,
              categoryId: Value(category),
              date: DateTime(2026, 10, 5),
            ),
          );
      final adjustmentId = await add(correction, 20000, TransactionType.income);
      final normalId = await add(food, 5000, TransactionType.expense);
      await db.customStatement(
        'ALTER TABLE transactions DROP COLUMN is_adjustment',
      );
      await dropColumnsAfter(db, 1);
      await db.customStatement('PRAGMA user_version = 1');
      await db.close();

      // Opening it with the current app runs the upgrade.
      db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
      addTearDown(db.close);

      final adjustment = (await db.transactionsDao.getById(adjustmentId))!;
      final normal = (await db.transactionsDao.getById(normalId))!;
      expect(adjustment.isAdjustment, isTrue);
      expect(normal.isAdjustment, isFalse);
      // Nothing else was touched.
      expect(adjustment.amount, 20000);
      expect(normal.amount, 5000);
      expect(adjustment.categoryId, correction);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      // Every upgrade step ran, up to the current version.
      expect(version.read<int>('user_version'), 27);
    },
  );

  test('upgrading from version 2 adds the settings table', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    // A database as version 2 left it: no app_settings table.
    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final account = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
    );
    await db.customStatement('DROP TABLE app_settings');
    await dropColumnsAfter(db, 2);
    await db.customStatement('PRAGMA user_version = 2');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // The table exists and works, and what was there is untouched.
    await db.settingsDao.put('language', 'bangla');
    expect(await db.settingsDao.getAll(), {'language': 'bangla'});
    expect((await db.accountsDao.getById(account))!.name, 'Cash');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 3 adds the loan tables', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final account = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
    );
    await db.customStatement('DROP TABLE debt_payments');
    await db.customStatement('DROP TABLE debts');
    await dropColumnsAfter(db, 3);
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // Both tables exist and work, and what was there is untouched.
    final debt = await db.debtsDao.insertDebt(
      DebtsCompanion.insert(
        person: 'Rahim',
        direction: DebtDirection.lent,
        amount: 1000,
        openedOn: DateTime(2026, 10, 5),
      ),
    );
    await db.debtsDao.insertPayment(
      DebtPaymentsCompanion.insert(
        debtId: debt,
        amount: 400,
        paidOn: DateTime(2026, 10, 6),
      ),
    );
    expect((await db.debtsDao.getWithPaid(debt))!.paid, 400);
    expect((await db.accountsDao.getById(account))!.name, 'Cash');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 5 adds the credit card columns', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final account = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
    );
    await dropColumnsAfter(db, 5);
    await db.customStatement('PRAGMA user_version = 5');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // The account that was there has no limit and no bill day.
    final old = (await db.accountsDao.getById(account))!;
    expect(old.name, 'Cash');
    expect(old.creditLimit, isNull);
    expect(old.billDueDay, isNull);
    // And a credit card can use both.
    final card = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'Visa',
        type: AccountType.creditCard,
        creditLimit: const Value(5000000),
        billDueDay: const Value(15),
      ),
    );
    final saved = (await db.accountsDao.getById(card))!;
    expect(saved.creditLimit, 5000000);
    expect(saved.billDueDay, 15);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 26 adds the receipt photos', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
    );
    await dropColumnsAfter(db, 26);
    await db.customStatement('PRAGMA user_version = 26');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    expect(await db.select(db.accounts).get(), hasLength(1));
    expect(await db.receiptPhotosDao.getAll(), isEmpty);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 25 adds the matched dollars', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final line = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'EBL',
        type: AccountType.creditCard,
        usdLimit: const Value(7400),
      ),
    );
    await dropColumnsAfter(db, 25);
    await db.customStatement('PRAGMA user_version = 25');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final card = (await db.accountsDao.getById(line))!;
    expect(card.usdLimit, 7400);
    expect(card.usdMatchedDue, isNull);
    expect(card.usdMatchedAt, isNull);
    await db.accountsDao.updateAccount(
      card.copyWith(
        usdMatchedDue: const Value(900),
        usdMatchedAt: Value(DateTime(2026, 10, 10)),
      ),
    );
    expect((await db.accountsDao.getById(line))!.usdMatchedDue, 900);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 24 adds the dollar allowance columns', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final line = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: 'EBL',
        type: AccountType.creditCard,
        usdLimit: const Value(7400),
      ),
    );
    final debit = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Debit', type: AccountType.card),
    );
    await dropColumnsAfter(db, 24);
    await db.customStatement('PRAGMA user_version = 24');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // A credit card with a dollar limit keeps it, and means what it did: the
    // new columns are empty.
    final old = (await db.accountsDao.getById(line))!;
    expect(old.usdLimit, 7400);
    expect(old.usdReset, isNull);
    expect(old.usdCycleStart, isNull);
    expect(old.usdUsedBefore, isNull);
    // And a card can hold an allowance now.
    await db.accountsDao.updateAccount(
      (await db.accountsDao.getById(debit))!.copyWith(
        usdLimit: const Value(30000),
        usdReset: const Value(DollarReset.yearly),
        usdCycleStart: Value(DateTime(2026, 3, 1)),
        usdUsedBefore: const Value(5000),
      ),
    );
    final after = (await db.accountsDao.getById(debit))!;
    expect(after.usdReset, DollarReset.yearly);
    expect(after.usdCycleStart, DateTime(2026, 3, 1));
    expect(after.usdUsedBefore, 5000);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 6 adds the dollar columns', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final card = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'EBL', type: AccountType.creditCard),
    );
    final shopping = await db.categoriesDao.insertCategory(
      CategoriesCompanion.insert(name: 'Shopping', type: CategoryType.expense),
    );
    final before = await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense,
        amount: 1000,
        accountId: card,
        categoryId: Value(shopping),
        date: DateTime(2026, 10, 1),
      ),
    );
    await dropColumnsAfter(db, 6);
    await db.customStatement('PRAGMA user_version = 6');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // What was there has no dollars.
    expect((await db.accountsDao.getById(card))!.usdLimit, isNull);
    expect((await db.transactionsDao.getById(before))!.usdAmount, isNull);
    // And both can hold them now.
    await db.accountsDao.updateAccount(
      (await db.accountsDao.getById(card))!
          .copyWith(usdLimit: const Value(25000)),
    );
    final after = await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense,
        amount: 305000,
        accountId: card,
        categoryId: Value(shopping),
        date: DateTime(2026, 10, 2),
        usdAmount: const Value(2500),
      ),
    );
    expect((await db.accountsDao.getById(card))!.usdLimit, 25000);
    expect((await db.transactionsDao.getById(after))!.usdAmount, 2500);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 7 adds the savings goal tables', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await db.customStatement('DROP TABLE goal_entries');
    await db.customStatement('DROP TABLE savings_goals');
    await dropColumnsAfter(db, 7);
    await db.customStatement('PRAGMA user_version = 7');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final goal = await db.goalsDao.insertGoal(
      SavingsGoalsCompanion.insert(name: 'Laptop', target: 8000000),
    );
    await db.goalsDao.insertEntry(
      GoalEntriesCompanion.insert(
        goalId: goal,
        amount: 1500,
        date: DateTime(2026, 10, 1),
      ),
    );
    expect((await db.goalsDao.getWithSaved(goal))!.saved, 1500);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 8 adds tags', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final cash = await db.accountsDao.insertAccount(
      AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
    );
    final food = await db.categoriesDao.insertCategory(
      CategoriesCompanion.insert(name: 'Food', type: CategoryType.expense),
    );
    final before = await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense,
        amount: 1000,
        accountId: cash,
        categoryId: Value(food),
        date: DateTime(2026, 10, 1),
      ),
    );
    await dropColumnsAfter(db, 8);
    await db.customStatement('PRAGMA user_version = 8');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // What was there has no tag.
    expect((await db.transactionsDao.getById(before))!.tagId, isNull);
    // And a transaction can have one now.
    final trip = await db.tagsDao.insertTag(
      TagsCompanion.insert(name: 'Cox\'s Bazar'),
    );
    final after = await db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: TransactionType.expense,
        amount: 2000,
        accountId: cash,
        categoryId: Value(food),
        date: DateTime(2026, 10, 2),
        tagId: Value(trip),
      ),
    );
    expect((await db.transactionsDao.getById(after))!.tagId, trip);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 9 adds the bazar list tables', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 9);
    await db.customStatement('PRAGMA user_version = 9');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final id = await db.bazarDao.insertItem(
      ShoppingItemsCompanion.insert(name: 'Rice'),
    );
    await db.bazarDao.rememberPrice(
      key: 'rice',
      name: 'Rice',
      price: 12000,
      at: DateTime(2026, 10, 1),
    );
    expect((await db.bazarDao.getItem(id))!.quantity, 1);
    expect((await db.bazarDao.priceFor('rice'))!.price, 12000);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test(
    'a new database starts at the current version with the column',
    () async {
      final db = AppDatabase.withExecutor(
        NativeDatabase.memory(),
        seedDefaults: false,
      );
      addTearDown(db.close);

      final columns = await db
          .customSelect('PRAGMA table_info(transactions)')
          .get();
      expect(
        columns.map((c) => c.read<String>('name')),
        contains('is_adjustment'),
      );
      final tables = await db
          .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
          .get();
      expect(
        tables.map((t) => t.read<String>('name')),
        contains('app_settings'),
      );
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 27);
      expect(
        tables.map((t) => t.read<String>('name')),
        containsAll(['debts', 'debt_payments', 'recurring_rules']),
      );
    },
  );

  test('upgrading from version 10 adds the gold and silver table', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 10);
    await db.customStatement('PRAGMA user_version = 10');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final id = await db.metalsDao.insertHolding(
      MetalHoldingsCompanion.insert(
        metal: Metal.gold,
        name: 'Necklace',
        milligrams: 23328,
        purity: 917,
      ),
    );
    expect((await db.metalsDao.getById(id))!.name, 'Necklace');
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 12 adds the investment tables', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 12);
    await db.customStatement('PRAGMA user_version = 12');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final id = await db.investmentsDao.insertInvestment(
      InvestmentsCompanion.insert(
        name: 'Poultry farm',
        startedOn: DateTime(2026, 10, 1),
      ),
    );
    await db.investmentsDao.insertEntry(
      InvestmentEntriesCompanion.insert(
        investmentId: id,
        kind: InvestmentEntryKind.putIn,
        amount: 500000,
        date: DateTime(2026, 10, 1),
      ),
    );
    final item = (await db.investmentsDao.getWithSums(id))!;
    expect(item.putIn, 500000);
    // The index came with the table.
    final indexes = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' "
          "AND name = 'idx_investment_entries_investment_id'",
        )
        .get();
    expect(indexes, hasLength(1));
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 13 adds the notification history', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 13);
    await db.customStatement('PRAGMA user_version = 13');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    await db.notificationLogDao.add(
      NotificationLogCompanion.insert(
        notifId: 1,
        kind: AlertKind.bill,
        title: 'Bill',
        body: 'Due',
        at: DateTime(2026, 10, 12, 9),
      ),
    );
    final rows = await db.notificationLogDao.getAll();
    expect(rows.single.title, 'Bill');
    expect(rows.single.seen, isFalse);
    final version = await db.customSelect('PRAGMA user_version').getSingle();
    expect(version.read<int>('user_version'), 27);
  });

  test('upgrading from version 14 adds the challenges table', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 14);
    await db.customStatement('PRAGMA user_version = 14');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    final id = await db.challengesDao.insertChallenge(
      ChallengesCompanion.insert(
        title: 'No snacks',
        kind: ChallengeKind.noSpend,
        limitAmount: 0,
        startDate: DateTime(2026, 10, 11),
        endDate: DateTime(2026, 10, 17),
      ),
    );
    expect((await db.challengesDao.getById(id))!.title, 'No snacks');
  });

  test(
    'upgrading from version 15 marks what was in the history as seen',
    () async {
      final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');

      var db = AppDatabase.withExecutor(
        NativeDatabase(file),
        seedDefaults: false,
      );
      await dropColumnsAfter(db, 15);
      await db.customStatement(
        'INSERT INTO notification_log '
        '(notif_id, kind, title, body, at, immediate) '
        "VALUES (1, 'bill', 'Old', 'Body', 1760000000, 0)",
      );
      await db.customStatement('PRAGMA user_version = 15');
      await db.close();

      db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
      addTearDown(db.close);

      // The old one is old news; a new one is not seen.
      await db.notificationLogDao.add(
        NotificationLogCompanion.insert(
          notifId: 2,
          kind: AlertKind.bill,
          title: 'New',
          body: 'Body',
          at: DateTime(2026, 10, 20),
        ),
      );
      final byTitle = {
        for (final r in await db.notificationLogDao.getAll()) r.title: r.seen,
      };
      expect(byTitle, {'Old': true, 'New': false});
    },
  );

  test('upgrading from version 20 adds the loan charges table', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');

    // A loan as version 20 left it: there was no table for charges.
    var db = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    await dropColumnsAfter(db, 20);
    final debtId = await db.debtsDao.insertDebt(
      DebtsCompanion.insert(
        person: 'Rahim',
        direction: DebtDirection.borrowed,
        amount: 100000,
        openedOn: DateTime(2026, 10, 1),
      ),
    );
    await db.customStatement('PRAGMA user_version = 20');
    await db.close();

    db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
    addTearDown(db.close);

    // The loan is as it was, with nothing charged; a charge can be added.
    final before = (await db.debtsDao.getWithPaid(debtId))!;
    expect(before.debt.amount, 100000);
    expect(before.charged, 0);
    await db.debtsDao.insertCharge(
      DebtChargesCompanion.insert(
        debtId: debtId,
        amount: 5000,
        chargedOn: DateTime(2026, 10, 20),
        kind: DebtChargeKind.lateFee,
      ),
    );
    expect((await db.debtsDao.getWithPaid(debtId))!.charged, 5000);
    // And a payment can say which entry is its transfer charge.
    await db.debtsDao.insertPayment(
      DebtPaymentsCompanion.insert(
        debtId: debtId,
        amount: 1000,
        paidOn: DateTime(2026, 10, 21),
        feeTransactionId: const Value(7),
      ),
    );
    expect((await db.debtsDao.getAllPayments()).single.feeTransactionId, 7);
  });

  test(
    'upgrading from version 20 puts a person\'s medicine in their Health',
    () async {
      final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');

      // An install from before: Medicine kept again inside Wife.
      var db = AppDatabase.withExecutor(
        NativeDatabase(file),
        seedDefaults: false,
      );
      await dropColumnsAfter(db, 20);
      Future<int> category(String name, {int? parent}) =>
          db.categoriesDao.insertCategory(
            CategoriesCompanion.insert(
              name: name,
              type: CategoryType.expense,
              parentId: Value(parent),
            ),
          );
      final health = await category('Health');
      final medicine = await category('Medicine', parent: health);
      final family = await category('Family & gifts');
      final wife = await category('Wife', parent: family);
      final wifeMedicine = await category('Medicine', parent: wife);
      final wifePocket = await category('Pocket money', parent: wife);
      final cash = await db.accountsDao.insertAccount(
        AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
      );
      final entry = await db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          type: TransactionType.expense,
          amount: 25000,
          accountId: cash,
          categoryId: Value(wifeMedicine),
          date: DateTime(2026, 10, 5, 12),
        ),
      );
      await db.customStatement('PRAGMA user_version = 20');
      await db.close();

      db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
      addTearDown(db.close);

      // Health got a group for each person: the wife's Medicine moved into
      // Health > Wife with its entry, the old one for everyone into Myself.
      expect(
        (await db.transactionsDao.getById(entry))!.categoryId,
        wifeMedicine,
      );
      final all = await db.categoriesDao.getAll(includeArchived: true);
      CategoryRow byId(int id) => all.firstWhere((c) => c.id == id);
      final healthWife = all.firstWhere(
        (c) => c.parentId == health && c.name == 'Wife',
      );
      final myself = all.firstWhere(
        (c) => c.parentId == health && c.name == 'Myself',
      );
      expect(byId(wifeMedicine).parentId, healthWife.id);
      expect(byId(wifeMedicine).isArchived, isFalse);
      expect(byId(medicine).parentId, myself.id);
      // Pocket money stays inside the person in the family.
      expect(byId(wifePocket).parentId, wife);
      expect(byId(wifePocket).isArchived, isFalse);
    },
  );

  test(
    'upgrading from version 23 lets goals have a category and a place',
    () async {
      final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');

      var db = AppDatabase.withExecutor(
        NativeDatabase(file),
        seedDefaults: false,
      );
      await dropColumnsAfter(db, 23);
      await db.customStatement(
        "INSERT INTO savings_goals (name, target) VALUES ('Umrah', 100)",
      );
      await db.customStatement('PRAGMA user_version = 23');
      await db.close();

      db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
      addTearDown(db.close);

      final goal = (await db.goalsDao.getAllGoals()).single;
      expect(goal.name, 'Umrah');
      expect(goal.categoryId, isNull);
      expect(goal.accountId, isNull);
      final category = await db.goalsDao.insertCategory(
        GoalCategoriesCompanion.insert(name: 'Hajj'),
      );
      await db.goalsDao.updateGoal(goal.copyWith(categoryId: Value(category)));
      expect((await db.goalsDao.getAllGoals()).single.categoryId, category);
      final columns = await db
          .customSelect("SELECT name FROM pragma_table_info('goal_entries')")
          .get();
      expect([
        for (final c in columns) c.read<String>('name'),
      ], contains('transaction_id'));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 27);
    },
  );

  test(
    'upgrading from version 22 gives Health a group for each person',
    () async {
      final dir = Directory.systemTemp.createTempSync('hishab_migration_test_');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/test.sqlite');

      // An install from before, made with the defaults of then.
      var db = AppDatabase.withExecutor(
        NativeDatabase(file),
        seedDefaults: false,
      );
      Future<int> category(String name, {int? parent}) =>
          db.categoriesDao.insertCategory(
            CategoriesCompanion.insert(
              name: name,
              type: CategoryType.expense,
              parentId: Value(parent),
            ),
          );
      final food = await category('Food');
      await category('Kacha bazar', parent: food);
      final health = await category('Health');
      final medicine = await category('Medicine', parent: health);
      final tests = await category('Doctor & tests', parent: health);
      final visit = await category('Doctor visit', parent: tests);
      final lab = await category('Lab tests', parent: tests);
      final hospital = await category('Hospital', parent: health);
      final surgery = await category('Surgery', parent: health);
      final family = await category('Family & gifts');
      final wife = await category('Wife', parent: family);
      final checkup = await category('Pregnancy checkup', parent: wife);
      final kids = await category('Children', parent: family);
      final vaccine = await category('Vaccine', parent: kids);
      final cash = await db.accountsDao.insertAccount(
        AccountsCompanion.insert(name: 'Cash', type: AccountType.cash),
      );
      Future<int> spend(int category) => db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          type: TransactionType.expense,
          amount: 50000,
          accountId: cash,
          categoryId: Value(category),
          date: DateTime(2026, 11, 5, 12),
        ),
      );
      final entries = {
        for (final id in [medicine, visit, lab, hospital, checkup, vaccine])
          id: await spend(id),
      };
      final operation = await spend(surgery);
      await dropColumnsAfter(db, 22);
      await db.customStatement('PRAGMA user_version = 22');
      await db.close();

      db = AppDatabase.withExecutor(NativeDatabase(file), seedDefaults: false);
      addTearDown(db.close);

      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.read<int>('user_version'), 27);
      // Every entry is still in its own category.
      for (final MapEntry(key: category, value: tx) in entries.entries) {
        expect((await db.transactionsDao.getById(tx))!.categoryId, category);
      }
      final all = await db.categoriesDao.getAll(includeArchived: true);
      String pathOf(int id) {
        final names = <String>[];
        for (int? at = id; at != null;) {
          final c = all.firstWhere((c) => c.id == at);
          names.insert(0, c.name);
          at = c.parentId;
        }
        return names.join(' > ');
      }

      expect(pathOf(medicine), 'Health > Myself > Medicine');
      expect(pathOf(visit), 'Health > Myself > Doctor');
      expect(pathOf(lab), 'Health > Myself > Tests');
      expect(pathOf(hospital), 'Health > Myself > Hospital');
      // Surgery is part of Hospital now.
      expect(
        (await db.transactionsDao.getById(operation))!.categoryId,
        hospital,
      );
      expect(all.firstWhere((c) => c.id == surgery).isArchived, isTrue);
      expect(pathOf(checkup), 'Health > Wife > Pregnancy checkup');
      expect(pathOf(vaccine), 'Health > Children > Vaccine');
      expect(all.firstWhere((c) => c.id == tests).isArchived, isTrue);
      // Made with the defaults, so the rest of the groups are added.
      final active = {
        for (final c in all)
          if (!c.isArchived) pathOf(c.id),
      };
      for (final person in [
        'Myself',
        'Wife',
        'Husband',
        'Children',
        'Parents',
      ]) {
        for (final part in ['Medicine', 'Doctor', 'Tests', 'Hospital']) {
          expect(active, contains('Health > $person > $part'));
        }
      }
      // Each place has one of each: nothing was added twice.
      final places = [
        for (final c in all)
          if (!c.isArchived) '${c.type.name}/${c.parentId}/${c.name}',
      ];
      expect(places.toSet(), hasLength(places.length));
    },
  );
}
