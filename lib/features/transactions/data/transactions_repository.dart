import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/account_mapper.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/categories/data/category_mapper.dart';
import 'package:hishab/features/categories/domain/category.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/domain/category_tree.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/transactions/data/transactions_dao.dart';
import 'package:hishab/features/transactions/domain/add_transaction_options.dart';
import 'package:hishab/features/transactions/domain/category_usage.dart';
import 'package:hishab/features/transactions/domain/expense_split.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_item.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Everything the UI needs to know about transactions: reading them with the
/// names to show, and adding, changing, deleting and restoring them with the
/// rules checked in one place.
class TransactionsRepository {
  TransactionsRepository(this._db);

  final AppDatabase _db;

  static const maxNoteLength = 500;

  /// Chips are ordered by how much a category was used in this many days.
  static const _usageWindow = Duration(days: 90);

  /// Transactions with `start <= date < end`, newest first.
  Stream<List<TransactionItem>> watchBetween(DateTime start, DateTime end) {
    return _db.transactionsDao
        .watchBetweenWithDetails(start, end)
        .map((rows) => rows.map(toTransactionItem).toList());
  }

  /// Transactions with `start <= date < end`, newest first, once.
  Future<List<TransactionItem>> getBetween(DateTime start, DateTime end) async {
    final rows = await _db.transactionsDao.getBetweenWithDetails(start, end);
    return rows.map(toTransactionItem).toList();
  }

  /// Every transaction with tag [tagId], newest first.
  Stream<List<TransactionItem>> watchByTag(int tagId) => _db.transactionsDao
      .watchByTagWithDetails(tagId)
      .map((rows) => rows.map(toTransactionItem).toList());

  Future<TransactionItem?> getTransaction(int id) async {
    final row = await _db.transactionsDao.getWithDetails(id);
    return row == null ? null : toTransactionItem(row);
  }

  /// Saves a new transaction and returns its id.
  ///
  /// For a transfer, a [fee] above zero is saved as a separate expense on the
  /// account the money leaves, in the "Fees & charges" category. Both rows
  /// are saved together or not at all.
  Future<int> addTransaction(TransactionInput input, {int fee = 0}) {
    return _db.transaction(() async {
      if (fee < 0) {
        throw ValidationException(tr('The fee cannot be negative.'));
      }
      if (fee > 0 && input.type != TransactionType.transfer) {
        throw ValidationException(tr('Only a transfer can have a fee.'));
      }
      await _validate(input);
      final id = await _db.transactionsDao.insertTransaction(
        _toCompanion(input),
      );
      await _saveReceipt(id, input);
      if (fee > 0) {
        final feeCategoryId = await _db.categoriesDao.findOrCreateTopLevel(
          transferFeeCategoryName,
          CategoryType.expense,
          icon: 'account_balance',
          color: 0xFF78909C,
        );
        await _db.transactionsDao.insertTransaction(
          _toCompanion(
            TransactionInput(
              type: TransactionType.expense,
              amount: fee,
              accountId: input.accountId,
              categoryId: feeCategoryId,
              date: input.date,
              note: transferFeeNote,
            ),
          ),
        );
      }
      return id;
    });
  }

  /// Saves [whole] as one expense for each of [parts], all or none. With
  /// [editId], that entry becomes the first part and the others are added.
  Future<void> saveSplit(
    TransactionInput whole,
    List<SplitPart> parts, {
    int? editId,
  }) {
    return _db.transaction(() async {
      final inputs = splitInputs(whole, parts);
      if (editId == null) {
        await addTransaction(inputs.first);
      } else {
        await updateTransaction(editId, inputs.first);
      }
      for (final input in inputs.skip(1)) {
        await addTransaction(input);
      }
    });
  }

  /// Saves each of [inputs] on its own, in order (the "Add several" screen).
  /// A row that fails does not stop the others, and does not undo the ones
  /// saved before it. The result has one entry for each input: null when it
  /// was saved, otherwise the words to show the person for that row.
  Future<List<String?>> addTransactions(List<TransactionInput> inputs) async {
    final results = <String?>[];
    for (final input in inputs) {
      try {
        await addTransaction(input);
        results.add(null);
      } on Object catch (e) {
        results.add(describeError(e));
      }
    }
    return results;
  }

  /// Replaces what was saved for transaction [id]. The type may change, for
  /// example from expense to transfer. The account and category it already
  /// uses may be archived; any other account or category must not be.
  Future<void> updateTransaction(int id, TransactionInput input) {
    return _db.transaction(() async {
      final existing = await _db.transactionsDao.getById(id);
      if (existing == null) {
        throw ValidationException(tr('Transaction not found.'));
      }
      await _validate(input, existing: existing);
      await _db.transactionsDao.updateTransaction(
        existing.copyWith(
          type: input.type,
          amount: input.amount,
          accountId: input.accountId,
          toAccountId: Value(input.toAccountId),
          categoryId: Value(input.categoryId),
          date: input.date,
          note: input.note.trim(),
          usdAmount: Value(input.usdAmount),
          tagId: Value(input.tagId),
          feeling: Value(_feelingOf(input)),
        ),
      );
      await _saveReceipt(id, input);
    });
  }

  /// Deletes transaction [id] and returns what was deleted, so it can be
  /// passed to [restoreTransaction] for "Undo". Null if it did not exist.
  Future<TransactionItem?> deleteTransaction(int id) async {
    final item = await getTransaction(id);
    if (item == null) return null;
    await _db.transactionsDao.deleteTransaction(id);
    return item;
  }

  /// Puts a deleted transaction back with the same id and creation time.
  Future<void> restoreTransaction(TransactionItem item) async {
    await _db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        id: Value(item.id),
        type: item.type,
        amount: item.amount,
        accountId: item.accountId,
        toAccountId: Value(item.toAccountId),
        categoryId: Value(item.categoryId),
        date: item.date,
        note: Value(item.note),
        createdAt: Value(item.createdAt),
        isAdjustment: Value(item.isAdjustment),
        usdAmount: Value(item.usdAmount),
        tagId: Value(item.tagId),
        feeling: Value(item.feeling),
      ),
    );
  }

  /// Deletes the transactions [ids] together and returns what was deleted,
  /// for [restoreTransactions]. One that is not there is skipped.
  Future<List<TransactionItem>> deleteTransactions(Iterable<int> ids) {
    return _db.transaction(() async {
      final deleted = <TransactionItem>[];
      for (final id in ids) {
        final item = await deleteTransaction(id);
        if (item != null) deleted.add(item);
      }
      return deleted;
    });
  }

  /// Puts back what [deleteTransactions] took away.
  Future<void> restoreTransactions(Iterable<TransactionItem> items) {
    return _db.transaction(() async {
      for (final item in items) {
        await restoreTransaction(item);
      }
    });
  }

  /// Puts the transactions [ids] in category [categoryId]. Each must be of the
  /// type the category is (income or expense), and none a transfer or a balance
  /// fix, which have no category to change. All or nothing. Returns the
  /// category each one had, by id, for [restoreCategories].
  Future<Map<int, int?>> changeCategories(Iterable<int> ids, int categoryId) {
    return _db.transaction(() async {
      final category = await _db.categoriesDao.getById(categoryId);
      if (category == null) {
        throw ValidationException(tr('Category not found.'));
      }
      if (category.isArchived) {
        throw ValidationException(
          tr('The category "{name}" is archived.', {
            'name': categoryLabel(category.name),
          }),
        );
      }
      final before = <int, int?>{};
      for (final id in ids) {
        final existing = await _db.transactionsDao.getById(id);
        if (existing == null) {
          throw ValidationException(tr('Transaction not found.'));
        }
        if (existing.type == TransactionType.transfer ||
            existing.isAdjustment) {
          throw ValidationException(
            tr('A transfer or a balance fix has no category to change.'),
          );
        }
        if (category.type != existing.type.categoryType) {
          final args = {'name': categoryLabel(category.name)};
          throw ValidationException(
            existing.type == TransactionType.income
                ? tr('The category "{name}" is not an income category.', args)
                : tr('The category "{name}" is not an expense category.', args),
          );
        }
        before[id] = existing.categoryId;
        await _db.transactionsDao.updateTransaction(
          existing.copyWith(categoryId: Value(categoryId)),
        );
      }
      return before;
    });
  }

  /// Gives each transaction the category it had ([changeCategories]'s answer).
  Future<void> restoreCategories(Map<int, int?> before) {
    return _db.transaction(() async {
      for (final entry in before.entries) {
        final existing = await _db.transactionsDao.getById(entry.key);
        if (existing == null) continue;
        await _db.transactionsDao.updateTransaction(
          existing.copyWith(categoryId: Value(entry.value)),
        );
      }
    });
  }

  /// Moves the transactions [ids] to account [accountId]. None may be a
  /// transfer (it has two accounts) or a balance fix. All or nothing. Returns
  /// the account each one had, by id, for [restoreAccounts].
  Future<Map<int, int>> changeAccounts(Iterable<int> ids, int accountId) {
    return _db.transaction(() async {
      await _requireUsableAccount(accountId);
      final before = <int, int>{};
      for (final id in ids) {
        final existing = await _db.transactionsDao.getById(id);
        if (existing == null) {
          throw ValidationException(tr('Transaction not found.'));
        }
        if (existing.type == TransactionType.transfer ||
            existing.isAdjustment) {
          throw ValidationException(
            tr('A transfer or a balance fix cannot be moved here.'),
          );
        }
        before[id] = existing.accountId;
        await _db.transactionsDao.updateTransaction(
          existing.copyWith(accountId: accountId),
        );
      }
      return before;
    });
  }

  /// Gives each transaction the account it had ([changeAccounts]'s answer).
  Future<void> restoreAccounts(Map<int, int> before) {
    return _db.transaction(() async {
      for (final entry in before.entries) {
        final existing = await _db.transactionsDao.getById(entry.key);
        if (existing == null) continue;
        await _db.transactionsDao.updateTransaction(
          existing.copyWith(accountId: entry.value),
        );
      }
    });
  }

  /// What the add/edit form can choose from. When [editing] is given, its
  /// account and category are included even if they have been archived.
  /// [preferredAccountId] is the account chosen in Settings for new
  /// transactions.
  Future<AddTransactionOptions> loadAddOptions({
    required DateTime now,
    TransactionItem? editing,
    int? preferredAccountId,
  }) async {
    final accountRows = await _db.accountsDao.getAll();
    final accounts = [for (final row in accountRows) row.toDomain()];
    for (final id in [editing?.accountId, editing?.toAccountId]) {
      if (id != null && !accounts.any((a) => a.id == id)) {
        final row = await _db.accountsDao.getById(id);
        if (row != null) accounts.add(row.toDomain());
      }
    }

    final categoryRows = await _db.categoriesDao.getAll();
    final categories = [for (final row in categoryRows) row.toDomain()];
    final editedCategoryId = editing?.categoryId;
    if (editedCategoryId != null &&
        !categories.any((c) => c.id == editedCategoryId)) {
      final row = await _db.categoriesDao.getById(editedCategoryId);
      if (row != null) categories.add(row.toDomain());
    }

    // The picker shows the categories as a tree, and the ones used most in a
    // row of their own.
    final since = now.subtract(_usageWindow);
    Future<({List<Category> tree, List<int> frequent})> categoriesFor(
      TransactionType type,
    ) async {
      final ofType = categories.where((c) => c.type == type.categoryType);
      final tree = flattenCategoryTree(buildCategoryTree(ofType));
      final usage = await _db.transactionsDao.categoryUsage(type, since: since);
      final frequent = [
        for (final category in sortCategoriesByUsage(tree, usage))
          if (usage.containsKey(category.id) &&
              !notPickedByHand.contains(category.name))
            category.id,
      ].take(maxFrequentCategories).toList();
      return (tree: tree, frequent: frequent);
    }

    // The account chosen in Settings, else the one used last, else the first.
    // An account that is gone or archived is skipped.
    final lastUsed = await _db.transactionsDao.lastUsedAccountId();
    bool usable(int? id) =>
        id != null && accounts.any((a) => a.id == id && !a.isArchived);
    final defaultAccountId = usable(preferredAccountId)
        ? preferredAccountId
        : usable(lastUsed)
        ? lastUsed
        : accounts.where((a) => !a.isArchived).firstOrNull?.id;

    final expense = await categoriesFor(TransactionType.expense);
    final income = await categoriesFor(TransactionType.income);
    return AddTransactionOptions(
      accounts: accounts,
      defaultAccountId: defaultAccountId,
      expenseCategories: expense.tree,
      incomeCategories: income.tree,
      frequentExpenseIds: expense.frequent,
      frequentIncomeIds: income.frequent,
    );
  }

  Future<void> _validate(
    TransactionInput input, {
    TransactionRow? existing,
  }) async {
    if (input.amount <= 0) {
      throw ValidationException(tr('The amount must be above zero.'));
    }
    if (input.note.trim().length > maxNoteLength) {
      throw ValidationException(
        tr('The note must be {max} characters or fewer.', {
          'max': maxNoteLength,
        }),
      );
    }

    await _requireUsableAccount(
      input.accountId,
      unchanged: existing?.accountId,
    );
    await _validateDollars(input);
    await _validateTag(input);

    if (input.type == TransactionType.transfer) {
      final toId = input.toAccountId;
      if (toId == null) {
        throw ValidationException(tr('Choose the account the money goes to.'));
      }
      if (toId == input.accountId) {
        throw ValidationException(tr('Choose two different accounts.'));
      }
      if (input.categoryId != null) {
        throw ValidationException(tr('A transfer has no category.'));
      }
      await _requireUsableAccount(toId, unchanged: existing?.toAccountId);
      return;
    }

    if (input.toAccountId != null) {
      throw ValidationException(tr('Only a transfer has a second account.'));
    }
    final categoryId = input.categoryId;
    if (categoryId == null) {
      throw ValidationException(tr('Choose a category.'));
    }
    final category = await _db.categoriesDao.getById(categoryId);
    if (category == null) {
      throw ValidationException(tr('Category not found.'));
    }
    if (category.type != input.type.categoryType) {
      final args = {'name': categoryLabel(category.name)};
      throw ValidationException(
        input.type == TransactionType.income
            ? tr('The category "{name}" is not an income category.', args)
            : tr('The category "{name}" is not an expense category.', args),
      );
    }
    if (category.isArchived && category.id != existing?.categoryId) {
      throw ValidationException(
        tr('The category "{name}" is archived.', {
          'name': categoryLabel(category.name),
        }),
      );
    }
  }

  /// A tag has to exist, and only an income or an expense can have one.
  Future<void> _validateTag(TransactionInput input) async {
    final tagId = input.tagId;
    if (tagId == null) return;
    if (input.type == TransactionType.transfer) {
      throw ValidationException(tr('A transfer cannot have a tag.'));
    }
    if (await _db.tagsDao.getById(tagId) == null) {
      throw ValidationException(tr('Tag not found.'));
    }
  }

  /// Dollars are written beside the taka of an expense on any account, and of
  /// a refund to it. A transfer takes them only into a credit card whose
  /// dollars a payment clears: a dollar allowance is not refilled by paying.
  Future<void> _validateDollars(TransactionInput input) async {
    final usd = input.usdAmount;
    if (usd == null) return;
    if (usd <= 0) {
      throw ValidationException(tr('The dollar amount must be above zero.'));
    }
    if (input.type != TransactionType.transfer) return;
    final toId = input.toAccountId;
    final card = toId == null ? null : await _db.accountsDao.getById(toId);
    final clearsDollars =
        card != null &&
        card.type == AccountType.creditCard &&
        (card.usdLimit == null ||
            card.usdReset == null ||
            card.usdReset == DollarReset.bill);
    if (!clearsDollars) {
      throw ValidationException(
        tr(
          'A payment can clear dollars only on a credit card whose dollars '
          'come back when the bill is paid.',
        ),
      );
    }
  }

  /// [unchanged] is the account the transaction already uses: an archived
  /// account is fine if it is still that one.
  Future<void> _requireUsableAccount(int id, {int? unchanged}) async {
    final account = await _db.accountsDao.getById(id);
    if (account == null) throw ValidationException(tr('Account not found.'));
    if (account.isArchived && id != unchanged) {
      throw ValidationException(
        tr('The account "{name}" is archived.', {'name': account.name}),
      );
    }
  }

  TransactionsCompanion _toCompanion(TransactionInput input) =>
      TransactionsCompanion.insert(
        type: input.type,
        amount: input.amount,
        accountId: input.accountId,
        toAccountId: Value(input.toAccountId),
        categoryId: Value(input.categoryId),
        date: input.date,
        note: Value(input.note.trim()),
        usdAmount: Value(input.usdAmount),
        tagId: Value(input.tagId),
        feeling: Value(_feelingOf(input)),
      );

  Future<void> _saveReceipt(int id, TransactionInput input) async {
    final change = input.receipt;
    if (change != null) await _db.receiptPhotosDao.put(id, change.bytes);
  }

  /// The photo of the receipt of transaction [id], if there is one.
  Future<Uint8List?> receiptOf(int id) => _db.receiptPhotosDao.getBytes(id);

  /// Only an expense keeps how it felt.
  Feeling? _feelingOf(TransactionInput input) =>
      input.type == TransactionType.expense ? input.feeling : null;
}

/// Turns a joined database row into a [TransactionItem].
TransactionItem toTransactionItem(TransactionWithDetails row) {
  final transaction = row.transaction;
  final category = row.category;
  return TransactionItem(
    id: transaction.id,
    type: transaction.type,
    amount: transaction.amount,
    accountId: transaction.accountId,
    accountName: row.account.name,
    toAccountId: transaction.toAccountId,
    toAccountName: row.toAccount?.name,
    categoryId: transaction.categoryId,
    categoryName: category?.name,
    categoryIcon: category?.icon,
    categoryColor: category?.color,
    categoryParentId: category?.parentId,
    date: transaction.date.toLocal(),
    note: transaction.note,
    createdAt: transaction.createdAt.toLocal(),
    isAdjustment: transaction.isAdjustment,
    usdAmount: transaction.usdAmount,
    tagId: transaction.tagId,
    tagName: row.tag?.name,
    feeling: transaction.feeling,
    hasReceipt: row.hasReceipt,
  );
}
