import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:hishab/core/notifications/alert_kind.dart';
import 'package:hishab/features/accounts/data/accounts_dao.dart';
import 'package:hishab/features/accounts/data/accounts_table.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/bazar/data/bazar_dao.dart';
import 'package:hishab/features/bazar/data/bazar_table.dart';
import 'package:hishab/features/backup/data/import_batches_table.dart';
import 'package:hishab/features/budget/data/budgets_dao.dart';
import 'package:hishab/features/budget/data/budgets_table.dart';
import 'package:hishab/features/categories/data/category_images_dao.dart';
import 'package:hishab/features/categories/data/category_images_table.dart';
import 'package:hishab/features/categories/data/categories_dao.dart';
import 'package:hishab/features/categories/data/categories_table.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/challenges/data/challenges_dao.dart';
import 'package:hishab/features/challenges/data/challenges_table.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/data/debts_dao.dart';
import 'package:hishab/features/debts/data/debts_table.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/goals/data/goals_dao.dart';
import 'package:hishab/features/goals/data/goals_table.dart';
import 'package:hishab/features/investments/data/investments_dao.dart';
import 'package:hishab/features/investments/data/investments_table.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/metals/data/metals_dao.dart';
import 'package:hishab/features/metals/data/metals_table.dart';
import 'package:hishab/features/metals/domain/metals.dart';
import 'package:hishab/features/notifications/data/notification_log_dao.dart';
import 'package:hishab/features/notifications/data/notification_log_table.dart';
import 'package:hishab/features/recurring/data/recurring_dao.dart';
import 'package:hishab/features/recurring/data/recurring_table.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/reports/data/reports_dao.dart';
import 'package:hishab/features/settings/data/app_settings_table.dart';
import 'package:hishab/features/settings/data/settings_dao.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/tags/data/tags_dao.dart';
import 'package:hishab/features/tags/data/tags_table.dart';
import 'package:hishab/features/transactions/data/receipt_photos_dao.dart';
import 'package:hishab/features/transactions/data/receipt_photos_table.dart';
import 'package:hishab/features/transactions/data/transactions_dao.dart';
import 'package:hishab/features/transactions/data/transactions_table.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import 'package:hishab/core/database/category_fixes.dart';

part 'app_database.g.dart';

/// One overall budget (null category) and one budget per category, per month.
/// SQLite treats NULLs as distinct in a plain UNIQUE constraint, so the null
/// category is mapped to 0 (ids start at 1) to make it unique too.
final _budgetsMonthCategoryUnique = Index(
  'idx_budgets_month_category',
  'CREATE UNIQUE INDEX idx_budgets_month_category '
      'ON budgets (month, IFNULL(category_id, 0))',
);

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Transactions,
    Budgets,
    AppSettings,
    Debts,
    DebtPayments,
    DebtCharges,
    RecurringRules,
    GoalCategories,
    SavingsGoals,
    CategoryImages,
    ReceiptPhotos,
    GoalEntries,
    Tags,
    ShoppingItems,
    ItemPrices,
    MetalHoldings,
    Investments,
    InvestmentEntries,
    NotificationLog,
    Challenges,
    ImportBatches,
  ],
  daos: [
    AccountsDao,
    CategoriesDao,
    TransactionsDao,
    BudgetsDao,
    ReportsDao,
    SettingsDao,
    DebtsDao,
    RecurringDao,
    GoalsDao,
    CategoryImagesDao,
    ReceiptPhotosDao,
    TagsDao,
    BazarDao,
    MetalsDao,
    InvestmentsDao,
    NotificationLogDao,
    ChallengesDao,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// The real database file on the phone. A new install starts in Simple mode
  /// (a phone that had the app before modes has no saved mode, and that means
  /// Full, so it keeps everything).
  AppDatabase()
    : this.withExecutor(driftDatabase(name: 'hishab'), startInLight: true);

  /// Used by tests with `NativeDatabase.memory()`. Pass `seedDefaults: false`
  /// to start with empty tables, and `startInLight: true` to save Simple mode
  /// when the database is created, as a new install does.
  AppDatabase.withExecutor(
    super.executor, {
    this.seedDefaults = true,
    this.startInLight = false,
  });

  final bool seedDefaults;

  /// Whether creating the database also saves Simple mode.
  final bool startInLight;

  /// 1: first version.
  /// 2: `transactions.is_adjustment`.
  /// 3: the `app_settings` table (Settings).
  /// 4: the `debts` and `debt_payments` tables (dhar / baki).
  /// 5: the `recurring_rules` table.
  /// 6: `accounts.credit_limit` and `accounts.bill_due_day` (credit cards).
  /// 27: the `receipt_photos` table.
  /// 26: `accounts.usd_matched_due` and `usd_matched_at` (a card's dollars
  /// matched with the bank).
  /// 25: `accounts.usd_reset`, `usd_cycle_start` and `usd_used_before` (the
  /// dollar allowance of a debit or credit card).
  /// 24: the `goal_categories` and `category_images` tables, and the account
  /// and transfer of a goal.
  /// 23: no new columns; Health got a group for each person (see
  /// `CategoryTidy.healthByPerson`), and the categories were tidied again.
  /// 22:`investment_entries.source_entry_id` and `held_transaction_id` (a
  /// share of an investment's profit paid to someone else).
  /// 21: the `debt_charges` table (late fees and charges on a loan I took),
  /// `debt_payments.fee_transaction_id` (a transfer charge paid with a payment);
  /// the categories were tidied again (see `CategoryTidy.personRepeats`).
  /// 19: no new columns; the default categories were split and de-duplicated
  /// (see `refreshDefaultCategories`).
  /// 18: no new columns; moves the default "Kids pocket money" category
  /// into "Children" (see `moveKidsPocketMoney`).
  /// 17: the `import_batches` table and `transactions.import_batch_id` (undo a
  /// CSV import).
  /// 16: `notification_log.seen` (the bell's unseen count),
  /// `budgets.no_carry` and `challenges.repeats`.
  /// 15: the `challenges` table (spending challenges).
  /// 14: the `notification_log` table (the notification bell).
  /// 13: the `investments` and `investment_entries` tables (business
  /// investments).
  /// 12: `transactions.feeling` (needed, wanted, regret).
  /// 11: the `metal_holdings` table (gold and silver).
  /// 10: the `shopping_items` and `item_prices` tables (bazar list).
  /// 9: the `tags` table and `transactions.tag_id` (trips and events).
  /// 8: the `savings_goals` and `goal_entries` tables.
  /// 7: `transactions.usd_amount` and `accounts.usd_limit` (dollar spending
  /// on credit cards).
  @override
  int get schemaVersion => 27;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await migrator.createIndex(_budgetsMonthCategoryUnique);
      if (seedDefaults) {
        await accountsDao.insertDefaults();
        await categoriesDao.insertDefaults();
      }
      if (startInLight) {
        await settingsDao.put(
          PreferenceKeys.featureMode,
          FeatureMode.simple.name,
        );
      }
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(transactions, transactions.isAdjustment);
        // Mark the corrections that were saved before the column existed:
        // everything in the "Balance adjustment" categories.
        await customStatement(
          'UPDATE transactions SET is_adjustment = 1 '
          'WHERE category_id IN (SELECT id FROM categories '
          "WHERE name = '$balanceAdjustmentCategoryName' "
          'AND parent_id IS NULL)',
        );
      }
      if (from < 3) {
        await migrator.createTable(appSettings);
      }
      if (from < 4) {
        await migrator.createTable(debts);
        await migrator.createTable(debtPayments);
      }
      if (from < 5) {
        await migrator.createTable(recurringRules);
      }
      if (from < 6) {
        await migrator.addColumn(accounts, accounts.creditLimit);
        await migrator.addColumn(accounts, accounts.billDueDay);
      }
      if (from < 7) {
        await migrator.addColumn(transactions, transactions.usdAmount);
        await migrator.addColumn(accounts, accounts.usdLimit);
      }
      if (from < 8) {
        await migrator.createTable(savingsGoals);
        await migrator.createTable(goalEntries);
      }
      if (from < 9) {
        await migrator.createTable(tags);
        await migrator.addColumn(transactions, transactions.tagId);
      }
      if (from < 10) {
        await migrator.createTable(shoppingItems);
        await migrator.createTable(itemPrices);
      }
      if (from < 11) {
        await migrator.createTable(metalHoldings);
      }
      if (from < 12) {
        await migrator.addColumn(transactions, transactions.feeling);
      }
      if (from < 13) {
        await migrator.createTable(investments);
        await migrator.createTable(investmentEntries);
        await migrator.createIndex(idxInvestmentEntriesInvestmentId);
      }
      if (from < 14) {
        await migrator.createTable(notificationLog);
        await migrator.createIndex(idxNotificationLogAt);
      }
      if (from < 15) {
        await migrator.createTable(challenges);
      }
      if (from < 16) {
        await migrator.addColumn(budgets, budgets.noCarry);
      }
      // Tables made above (from before version 14 and 15) already have their
      // columns.
      if (from >= 15 && from < 16) {
        await migrator.addColumn(challenges, challenges.repeats);
      }
      if (from >= 14 && from < 16) {
        await migrator.addColumn(notificationLog, notificationLog.seen);
        // What was already in the history before the bell is old news.
        await customStatement('UPDATE notification_log SET seen = 1');
      }
      if (from < 17) {
        await migrator.createTable(importBatches);
        await migrator.addColumn(transactions, transactions.importBatchId);
      }
      if (from < 18) {
        await moveKidsPocketMoney(this);
      }
      if (from < 19) {
        await refreshDefaultCategories(this);
      }
      if (from < 20) {
        await tidyCategories(this);
      }
      // A payments table made above (before version 4) has the column.
      if (from >= 4 && from < 21) {
        await migrator.addColumn(debtPayments, debtPayments.feeTransactionId);
      }
      if (from < 21) {
        await migrator.createTable(debtCharges);
        // The same thing in different layers is one category now.
        await tidyCategories(this);
      }
      // The lines table made above (before version 13) has the columns.
      if (from >= 13 && from < 22) {
        await migrator.addColumn(
          investmentEntries,
          investmentEntries.sourceEntryId,
        );
        await migrator.addColumn(
          investmentEntries,
          investmentEntries.heldTransactionId,
        );
      }
      // Category icons can be photos (`category_images`). Savings goals can
      // have a category and an account their money is kept
      // in, and an entry the transfer that moved it. The goal tables made
      // above (before version 8) have the columns.
      if (from < 24) {
        await migrator.createTable(goalCategories);
        await migrator.createTable(categoryImages);
      }
      if (from >= 8 && from < 24) {
        await migrator.addColumn(savingsGoals, savingsGoals.categoryId);
        await migrator.addColumn(savingsGoals, savingsGoals.accountId);
        await migrator.addColumn(goalEntries, goalEntries.transactionId);
      }
      // A card can have a dollar allowance that starts again.
      if (from < 25) {
        await migrator.addColumn(accounts, accounts.usdReset);
        await migrator.addColumn(accounts, accounts.usdCycleStart);
        await migrator.addColumn(accounts, accounts.usdUsedBefore);
      }
      // A card's dollars can be matched with what the bank shows.
      if (from < 26) {
        await migrator.addColumn(accounts, accounts.usdMatchedDue);
        await migrator.addColumn(accounts, accounts.usdMatchedAt);
      }
      if (from < 27) {
        await migrator.createTable(receiptPhotos);
      }
      // After the new tables: saving a category may tidy the photos.
      // Health got a group for each person: the old Health things move in,
      // and an install made with the defaults gets the rest of the groups
      // (with Hospital in each person) and the Social tree.
      if (from < 24) {
        await tidyCategories(this);
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is switched on for every
      // connection. It is what stops an account or category that still has
      // transactions from being deleted.
      await customStatement('PRAGMA foreign_keys = ON');
      // Photos of entries that were deleted, now past Undo.
      await customStatement(
        'DELETE FROM receipt_photos '
        'WHERE transaction_id NOT IN (SELECT id FROM transactions)',
      );
    },
  );
}
