import 'dart:convert';
import 'dart:typed_data';

import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/categories/domain/category_tree.dart'
    show maxCategoryDepth;
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/metals/domain/metals.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

part 'backup_json.dart';
part 'backup_records_ledger.dart';
part 'backup_records_loans.dart';
part 'backup_records_savings.dart';
part 'backup_records_shopping.dart';

/// The version of the backup file format. Raise it when the format changes in
/// a way an older app could not read.
///
/// 1: accounts, categories, transactions, budgets.
/// 2: also loans (`debts`) and their payments (`debtPayments`).
/// 3: also recurring items (`recurringRules`).
/// 4: credit card limit and bill day.
/// 5: dollars on credit cards (`usdLimit`, `usdAmount`).
/// 6: savings goals (`goals`, `goalEntries`).
/// 7: trips and events (`tags`, `tagId` on a transaction).
/// 8: the bazar list (`shoppingItems`, `itemPrices`).
/// 9: gold and silver (`metalHoldings`).
/// 10: how an expense felt (`feeling` on a transaction). An older file has
/// none of what came after it, and is read as having none.
/// 11: business investments (`investments`, `investmentEntries`).
/// 12: spending challenges (`challenges`).
/// 13: the settings the person chose (`settings`).
/// 14: late fees and charges on a loan (`debtCharges`), and the transfer
/// charge of a loan payment (`feeTransactionId` on a payment).
/// 15: a share of an investment's profit paid to someone else (`profitShare`
/// lines with `sourceEntryId` and `heldTransactionId`).
/// 16: others' money in an investment (`othersIn` and `othersBack` lines).
/// 17: goal categories (`goalCategories`, `categoryId` on a goal), the
/// account a goal's money is kept in (`accountId` on a goal) and the transfer
/// of an entry (`transactionId` on a goal entry); photos chosen as category
/// icons (`categoryImages`, the PNG in base64).
/// 18: the dollar allowance of a card (`usdReset`, `usdCycleStart` and
/// `usdUsedBefore` on an account). An older file has none, and a credit card
/// with a dollar limit is then read as before.
/// 19: a card's dollars matched with the bank (`usdMatchedDue`,
/// `usdMatchedAt`).
/// 20: photos of receipts (`receiptPhotos`, the JPEG in base64).
const backupFormatVersion = 20;

const _appId = 'hishab';

/// Everything in the app, as it is written to and read from a backup file.
/// Money is whole poisha, dates are UTC, and every row keeps its id, so the
/// links between accounts, categories and transactions survive a restore.
class BackupData {
  const BackupData({
    required this.exportedAt,
    required this.accounts,
    required this.categories,
    required this.transactions,
    required this.budgets,
    this.debts = const [],
    this.debtPayments = const [],
    this.debtCharges = const [],
    this.recurringRules = const [],
    this.categoryImages = const [],
    this.receiptPhotos = const [],
    this.goalCategories = const [],
    this.goals = const [],
    this.goalEntries = const [],
    this.tags = const [],
    this.shoppingItems = const [],
    this.itemPrices = const [],
    this.metalHoldings = const [],
    this.investments = const [],
    this.investmentEntries = const [],
    this.challenges = const [],
    this.settings = const {},
  });

  /// Reads and checks backup text. Throws a [ValidationException] that says
  /// what is wrong when it is not a Taka Gelo Koi backup, was made by a newer app, or
  /// is damaged (a missing field, a transaction that points to an account
  /// that is not in the file, ...). Nothing is changed by reading.
  factory BackupData.decode(String text) {
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      throw ValidationException(tr('This file is not a Taka Gelo Koi backup.'));
    }
    return BackupData.fromJson(json);
  }

  factory BackupData.fromJson(Object? json) {
    if (json is! Map<String, Object?> || json['app'] != _appId) {
      throw ValidationException(tr('This file is not a Taka Gelo Koi backup.'));
    }
    final version = json['formatVersion'];
    if (version is! int || version < 1) {
      _damaged('it has no format version.');
    }
    if (version > backupFormatVersion) {
      throw ValidationException(
        tr(
          'This backup was made by a newer version of Taka Gelo Koi. Update the app '
          'to restore it.',
        ),
      );
    }

    final data = BackupData(
      exportedAt: _date(json, 'exportedAt', 'The backup'),
      accounts: [
        for (final item in _list(json, 'accounts'))
          BackupAccount.fromJson(_object(item, 'An account')),
      ],
      categories: [
        for (final item in _list(json, 'categories'))
          BackupCategory.fromJson(_object(item, 'A category')),
      ],
      transactions: [
        for (final item in _list(json, 'transactions'))
          BackupTransaction.fromJson(_object(item, 'A transaction')),
      ],
      budgets: [
        for (final item in _list(json, 'budgets'))
          BackupBudget.fromJson(_object(item, 'A budget')),
      ],
      debts: [
        for (final item in _optionalList(json, 'debts'))
          BackupDebt.fromJson(_object(item, 'A loan')),
      ],
      debtPayments: [
        for (final item in _optionalList(json, 'debtPayments'))
          BackupDebtPayment.fromJson(_object(item, 'A loan payment')),
      ],
      debtCharges: [
        for (final item in _optionalList(json, 'debtCharges'))
          BackupDebtCharge.fromJson(_object(item, 'A loan charge')),
      ],
      recurringRules: [
        for (final item in _optionalList(json, 'recurringRules'))
          BackupRecurringRule.fromJson(_object(item, 'A recurring item')),
      ],
      categoryImages: [
        for (final item in _optionalList(json, 'categoryImages'))
          BackupCategoryImage.fromJson(_object(item, 'A category photo')),
      ],
      receiptPhotos: [
        for (final item in _optionalList(json, 'receiptPhotos'))
          BackupReceiptPhoto.fromJson(_object(item, 'A receipt photo')),
      ],
      goalCategories: [
        for (final item in _optionalList(json, 'goalCategories'))
          BackupGoalCategory.fromJson(_object(item, 'A goal category')),
      ],
      goals: [
        for (final item in _optionalList(json, 'goals'))
          BackupGoal.fromJson(_object(item, 'A savings goal')),
      ],
      goalEntries: [
        for (final item in _optionalList(json, 'goalEntries'))
          BackupGoalEntry.fromJson(_object(item, 'A savings goal entry')),
      ],
      tags: [
        for (final item in _optionalList(json, 'tags'))
          BackupTag.fromJson(_object(item, 'A tag')),
      ],
      shoppingItems: [
        for (final item in _optionalList(json, 'shoppingItems'))
          BackupShoppingItem.fromJson(_object(item, 'A bazar list item')),
      ],
      itemPrices: [
        for (final item in _optionalList(json, 'itemPrices'))
          BackupItemPrice.fromJson(_object(item, 'A remembered price')),
      ],
      metalHoldings: [
        for (final item in _optionalList(json, 'metalHoldings'))
          BackupMetalHolding.fromJson(_object(item, 'A gold or silver piece')),
      ],
      investments: [
        for (final item in _optionalList(json, 'investments'))
          BackupInvestment.fromJson(_object(item, 'An investment')),
      ],
      investmentEntries: [
        for (final item in _optionalList(json, 'investmentEntries'))
          BackupInvestmentEntry.fromJson(_object(item, 'An investment line')),
      ],
      challenges: [
        for (final item in _optionalList(json, 'challenges'))
          BackupChallenge.fromJson(_object(item, 'A challenge')),
      ],
      settings: _settings(json['settings']),
    );
    data._checkLinks();
    return data;
  }

  final DateTime exportedAt;
  final List<BackupAccount> accounts;
  final List<BackupCategory> categories;
  final List<BackupTransaction> transactions;
  final List<BackupBudget> budgets;
  final List<BackupDebt> debts;
  final List<BackupDebtPayment> debtPayments;
  final List<BackupDebtCharge> debtCharges;
  final List<BackupRecurringRule> recurringRules;
  final List<BackupCategoryImage> categoryImages;
  final List<BackupReceiptPhoto> receiptPhotos;
  final List<BackupGoalCategory> goalCategories;
  final List<BackupGoal> goals;
  final List<BackupGoalEntry> goalEntries;
  final List<BackupTag> tags;
  final List<BackupShoppingItem> shoppingItems;
  final List<BackupItemPrice> itemPrices;
  final List<BackupMetalHolding> metalHoldings;
  final List<BackupInvestment> investments;
  final List<BackupInvestmentEntry> investmentEntries;
  final List<BackupChallenge> challenges;

  /// The settings by name, as saved text. An older file has none.
  final Map<String, String> settings;

  Map<String, Object?> toJson() => {
    'app': _appId,
    'formatVersion': backupFormatVersion,
    'exportedAt': _iso(exportedAt),
    'accounts': [for (final a in accounts) a.toJson()],
    'categories': [for (final c in categories) c.toJson()],
    'transactions': [for (final t in transactions) t.toJson()],
    'budgets': [for (final b in budgets) b.toJson()],
    'debts': [for (final d in debts) d.toJson()],
    'debtPayments': [for (final p in debtPayments) p.toJson()],
    'debtCharges': [for (final c in debtCharges) c.toJson()],
    'recurringRules': [for (final r in recurringRules) r.toJson()],
    'categoryImages': [for (final i in categoryImages) i.toJson()],
    'receiptPhotos': [for (final r in receiptPhotos) r.toJson()],
    'goalCategories': [for (final c in goalCategories) c.toJson()],
    'goals': [for (final g in goals) g.toJson()],
    'goalEntries': [for (final e in goalEntries) e.toJson()],
    'tags': [for (final t in tags) t.toJson()],
    'shoppingItems': [for (final i in shoppingItems) i.toJson()],
    'itemPrices': [for (final p in itemPrices) p.toJson()],
    'metalHoldings': [for (final m in metalHoldings) m.toJson()],
    'investments': [for (final i in investments) i.toJson()],
    'investmentEntries': [for (final e in investmentEntries) e.toJson()],
    'challenges': [for (final c in challenges) c.toJson()],
    'settings': settings,
  };

  /// The categories with every category after the one it is inside, so they
  /// can be saved one by one without a category pointing at one that is not
  /// there yet.
  List<BackupCategory> get categoriesParentsFirst {
    final byId = {for (final c in categories) c.id: c};
    int level(BackupCategory category) {
      var level = 0;
      var current = category;
      while (level <= categories.length) {
        final parent = byId[current.parentId];
        if (parent == null) break;
        level++;
        current = parent;
      }
      return level;
    }

    final withLevel = [for (final c in categories) (level: level(c), c: c)];
    withLevel.sort((a, b) => a.level.compareTo(b.level));
    return [for (final entry in withLevel) entry.c];
  }

  /// The backup as text, ready to be written to a file.
  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Every id is used once and every link points at something in the file.
  void _checkLinks() {
    Set<int> uniqueIds(Iterable<int> ids, String what) {
      final set = <int>{};
      for (final id in ids) {
        if (!set.add(id)) _damaged('two $what have the id $id.');
      }
      return set;
    }

    final accountIds = uniqueIds(accounts.map((a) => a.id), 'accounts');
    final categoryIds = uniqueIds(categories.map((c) => c.id), 'categories');
    uniqueIds(transactions.map((t) => t.id), 'transactions');
    uniqueIds(budgets.map((b) => b.id), 'budgets');
    final debtIds = uniqueIds(debts.map((d) => d.id), 'loans');
    uniqueIds(debtPayments.map((p) => p.id), 'loan payments');
    uniqueIds(debtCharges.map((c) => c.id), 'loan charges');
    final transactionIds = {for (final t in transactions) t.id};
    void checkLoanLinks(String what, int id, int? account, int? transaction) {
      if (account != null && !accountIds.contains(account)) {
        _damaged('$what $id points to an account that is not in the file.');
      }
      if (transaction != null && !transactionIds.contains(transaction)) {
        _damaged('$what $id points to a transaction that is not in the file.');
      }
    }

    uniqueIds(challenges.map((c) => c.id), 'challenges');
    for (final c in challenges) {
      if (!ChallengeKind.values.any((k) => k.name == c.kind)) {
        _damaged('challenge ${c.id} is of "${c.kind}", which is not a kind.');
      }
      if (c.limit < 0 || c.endDate.isBefore(c.startDate)) {
        _damaged('challenge ${c.id} has a limit or days that cannot be.');
      }
      final category = c.categoryId;
      if (category != null && !categoryIds.contains(category)) {
        _damaged(
          'challenge ${c.id} points to a category that is not in the file.',
        );
      }
    }
    uniqueIds(investments.map((i) => i.id), 'investments');
    uniqueIds(investmentEntries.map((e) => e.id), 'investment lines');
    final investmentIds = {for (final i in investments) i.id};
    for (final i in investments) {
      final value = i.currentValue;
      if (value != null && value < 0) {
        _damaged('investment ${i.id} has a value below zero.');
      }
    }
    for (final e in investmentEntries) {
      if (!investmentIds.contains(e.investmentId)) {
        _damaged(
          'investment line ${e.id} points to an investment that is not in '
          'the file.',
        );
      }
      if (!InvestmentEntryKind.values.any((k) => k.name == e.kind)) {
        _damaged(
          'investment line ${e.id} is of "${e.kind}", which is not a kind.',
        );
      }
      if (e.amount <= 0) {
        _damaged('investment line ${e.id} has an amount that cannot be.');
      }
      checkLoanLinks('investment line', e.id, e.accountId, e.transactionId);
      checkLoanLinks('investment line', e.id, null, e.heldTransactionId);
      if (e.kind == InvestmentEntryKind.profitShare.name &&
          !investmentEntries.any(
            (p) =>
                p.id == e.sourceEntryId &&
                p.investmentId == e.investmentId &&
                p.kind == InvestmentEntryKind.profit.name,
          )) {
        _damaged(
          'investment line ${e.id} is a share of a profit that is not in the '
          'file.',
        );
      }
    }
    uniqueIds(metalHoldings.map((m) => m.id), 'gold and silver pieces');
    for (final m in metalHoldings) {
      if (!Metal.values.any((v) => v.name == m.metal)) {
        _damaged('piece ${m.id} is of "${m.metal}", which is not a metal.');
      }
      if (m.milligrams <= 0 || m.purity < 1 || m.purity > 1000) {
        _damaged('piece ${m.id} has a weight or purity that cannot be.');
      }
    }
    uniqueIds(shoppingItems.map((i) => i.id), 'bazar list items');
    uniqueIds(itemPrices.map((p) => p.id), 'remembered prices');
    final priceKeys = <String>{};
    for (final p in itemPrices) {
      if (!priceKeys.add(p.nameKey)) {
        _damaged('the remembered price "${p.nameKey}" is there twice.');
      }
    }
    uniqueIds(tags.map((t) => t.id), 'tags');
    final tagIds = {for (final t in tags) t.id};
    for (final t in transactions) {
      final tag = t.tagId;
      if (tag != null && !tagIds.contains(tag)) {
        _damaged(
          'transaction ${t.id} points to a tag that is not in the file.',
        );
      }
    }
    uniqueIds(categoryImages.map((i) => i.id), 'category photos');
    uniqueIds(receiptPhotos.map((r) => r.transactionId), 'receipt photos');
    final receiptOwners = {for (final t in transactions) t.id};
    for (final r in receiptPhotos) {
      if (!receiptOwners.contains(r.transactionId)) {
        _damaged(
          'a receipt photo points to a transaction that is not in the file.',
        );
      }
    }
    uniqueIds(goalCategories.map((c) => c.id), 'goal categories');
    final goalCategoryIds = {for (final c in goalCategories) c.id};
    for (final g in goals) {
      final category = g.categoryId;
      if (category != null && !goalCategoryIds.contains(category)) {
        _damaged(
          'savings goal ${g.id} points to a category that is not in the file.',
        );
      }
    }
    for (final g in goals) {
      final account = g.accountId;
      if (account != null && !accountIds.contains(account)) {
        _damaged(
          'savings goal ${g.id} points to an account that is not in the file.',
        );
      }
    }
    uniqueIds(goals.map((g) => g.id), 'savings goals');
    uniqueIds(goalEntries.map((e) => e.id), 'savings goal entries');
    final goalIds = {for (final g in goals) g.id};
    for (final e in goalEntries) {
      if (!goalIds.contains(e.goalId)) {
        _damaged(
          'savings goal entry ${e.id} points to a goal that is not in the file.',
        );
      }
      final move = e.transactionId;
      if (move != null && !transactionIds.contains(move)) {
        _damaged(
          'savings goal entry ${e.id} points to a transaction that is not in '
          'the file.',
        );
      }
    }
    uniqueIds(recurringRules.map((r) => r.id), 'recurring items');
    for (final r in recurringRules) {
      if (!accountIds.contains(r.accountId)) {
        _damaged(
          'recurring item ${r.id} points to an account that is not in the file.',
        );
      }
      if (!categoryIds.contains(r.categoryId)) {
        _damaged(
          'recurring item ${r.id} points to a category that is not in the file.',
        );
      }
    }
    for (final d in debts) {
      checkLoanLinks('loan', d.id, d.accountId, d.transactionId);
    }
    for (final p in debtPayments) {
      if (!debtIds.contains(p.debtId)) {
        _damaged(
          'loan payment ${p.id} points to a loan that is not in the file.',
        );
      }
      checkLoanLinks('loan payment', p.id, p.accountId, p.transactionId);
    }
    for (final c in debtCharges) {
      if (!debtIds.contains(c.debtId)) {
        _damaged(
          'loan charge ${c.id} points to a loan that is not in the file.',
        );
      }
      for (final link in [c.transactionId, c.expenseId]) {
        if (link != null && !transactionIds.contains(link)) {
          _damaged(
            'loan charge ${c.id} points to a transaction that is not in the file.',
          );
        }
      }
    }

    final parents = {for (final c in categories) c.id: c.parentId};
    for (final category in categories) {
      final parentId = category.parentId;
      if (parentId == null) continue;
      if (!categoryIds.contains(parentId)) {
        _damaged(
          'category ${category.id} has a parent that is not in the file.',
        );
      }
      // Walk up to the top: a loop, or a tree deeper than the app allows,
      // means the file is not one the app made.
      var level = 1;
      int? up = parentId;
      while (up != null) {
        level++;
        if (up == category.id || level > maxCategoryDepth) {
          _damaged('category ${category.id} is nested in a loop or too deep.');
        }
        up = parents[up];
      }
    }
    for (final t in transactions) {
      if (!accountIds.contains(t.accountId)) {
        _damaged(
          'transaction ${t.id} points to an account that is not in the file.',
        );
      }
      final to = t.toAccountId;
      if (to != null && !accountIds.contains(to)) {
        _damaged(
          'transaction ${t.id} points to an account that is not in the file.',
        );
      }
      final category = t.categoryId;
      if (category != null && !categoryIds.contains(category)) {
        _damaged(
          'transaction ${t.id} points to a category that is not in the file.',
        );
      }
    }
    for (final b in budgets) {
      final category = b.categoryId;
      if (category != null && !categoryIds.contains(category)) {
        _damaged(
          'budget ${b.id} points to a category that is not in the file.',
        );
      }
    }
  }
}
