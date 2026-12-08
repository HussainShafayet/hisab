import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/goals/data/goals_dao.dart';
import 'package:hishab/features/goals/domain/goal.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Everything the UI needs for savings goals: reading them with what has been
/// put aside, and making, changing and deleting them and their entries with
/// the rules checked in one place.
class GoalsRepository {
  GoalsRepository(this._db);

  final AppDatabase _db;

  static const maxNoteLength = 200;
  static const maxCategoryName = 40;

  /// Every goal, oldest first, with what has been put aside for it.
  Stream<List<GoalWithSaved>> watchGoals() => _db.goalsDao.watchWithSaved().map(
    (rows) => rows.map(_toGoalWithSaved).toList(),
  );

  Future<GoalWithSaved?> getGoal(int id) async {
    final row = await _db.goalsDao.getWithSaved(id);
    return row == null ? null : _toGoalWithSaved(row);
  }

  /// The money put in and taken out of goal [goalId], newest first.
  Stream<List<GoalEntry>> watchEntries(int goalId) => _db.goalsDao
      .watchEntries(goalId)
      .map((rows) => rows.map(_toEntry).toList());

  /// Where goal [goalId]'s money was moved to, by account id.
  Future<Map<int, int>> heldByPlaceOf(int goalId) async => heldByPlace(
    (await _db.goalsDao.getEntriesWithMoves(goalId)).map(_toEntry),
  );

  /// Returns the new goal's id.
  Future<int> createGoal({
    required String name,
    required int target,
    DateTime? targetDate,
    String icon = defaultGoalIcon,
    int? categoryId,
  }) async {
    final clean = _validated(name, target);
    await _checkCategory(categoryId);
    return _db.goalsDao.insertGoal(
      SavingsGoalsCompanion.insert(
        name: clean,
        target: target,
        targetDate: Value(targetDate == null ? null : dateOnly(targetDate)),
        icon: Value(_iconOrDefault(icon)),
        categoryId: Value(categoryId),
      ),
    );
  }

  Future<void> updateGoal(
    int id, {
    required String name,
    required int target,
    DateTime? targetDate,
    String icon = defaultGoalIcon,
    int? categoryId,
  }) async {
    final current = await _db.goalsDao.getWithSaved(id);
    if (current == null) throw ValidationException(tr('Goal not found.'));
    final clean = _validated(name, target);
    await _checkCategory(categoryId);
    await _db.goalsDao.updateGoal(
      current.goal.copyWith(
        name: clean,
        target: target,
        targetDate: Value(targetDate == null ? null : dateOnly(targetDate)),
        icon: _iconOrDefault(icon),
        categoryId: Value(categoryId),
      ),
    );
  }

  /// Deletes the goal and everything put into it. No account is touched.
  /// Returns what was deleted, to pass to [restoreGoal] for "Undo", or null
  /// when there was no such goal.
  Future<DeletedGoal?> deleteGoal(int id) {
    return _db.transaction(() async {
      final found = await _db.goalsDao.getWithSaved(id);
      if (found == null) return null;
      final entries = await _db.goalsDao.getEntriesOf(id);
      await _db.goalsDao.deleteGoal(id);
      return DeletedGoal._(found.goal, entries);
    });
  }

  /// Puts back a goal [deleteGoal] took away, with all its entries. It keeps
  /// its id unless a new goal took that id meanwhile. Returns the goal's id.
  Future<int> restoreGoal(DeletedGoal deleted) {
    return _db.transaction(() async {
      final taken = await _db.goalsDao.getWithSaved(deleted._goal.id) != null;
      final category = deleted._goal.categoryId;
      final categoryGone =
          category != null && await _db.goalsDao.getCategory(category) == null;
      final account = deleted._goal.accountId;
      final accountGone =
          account != null && await _db.accountsDao.getById(account) == null;
      var goal = deleted._goal.toCompanion(true);
      if (categoryGone) goal = goal.copyWith(categoryId: const Value(null));
      if (accountGone) goal = goal.copyWith(accountId: const Value(null));
      final goalId = await _db.goalsDao.insertGoal(
        taken ? goal.copyWith(id: const Value.absent()) : goal,
      );
      // New ids for the entries, in the old order: another goal may have
      // taken an old one.
      for (final entry in deleted._entries) {
        final move = entry.transactionId;
        final moveGone =
            move != null && await _db.transactionsDao.getById(move) == null;
        await _db.goalsDao.insertEntry(
          entry
              .toCompanion(true)
              .copyWith(
                id: const Value.absent(),
                goalId: Value(goalId),
                transactionId: moveGone ? const Value(null) : Value(move),
              ),
        );
      }
      return goalId;
    });
  }

  /// Puts [amount] into goal [goalId] (above zero), or takes it out (below
  /// zero). Taking out more than is saved is refused. Returns the entry's id.
  ///
  /// The money can move too, as a transfer between [accountId] and [placeId]:
  /// putting in, it leaves [accountId] for [placeId], where the goal's money
  /// is kept; taking out, it leaves [placeId] for [accountId]. Without
  /// [accountId] it is only recorded and no account changes.
  Future<int> addEntry(
    int goalId, {
    required int amount,
    required DateTime date,
    String note = '',
    int? accountId,
    int? placeId,
  }) {
    return _db.transaction(() async {
      final goal = await _db.goalsDao.getWithSaved(goalId);
      if (goal == null) throw ValidationException(tr('Goal not found.'));
      if (amount == 0) {
        throw ValidationException(tr('The amount cannot be zero.'));
      }
      if (note.trim().length > maxNoteLength) {
        throw ValidationException(
          tr('The note must be {max} characters or fewer.', {
            'max': maxNoteLength,
          }),
        );
      }
      if (goal.saved + amount < 0) {
        throw ValidationException(
          tr('Only {amount} is saved in this goal.', {
            'amount': formatPoisha(goal.saved),
          }),
        );
      }
      int? moveId;
      if (accountId != null) {
        moveId = await _move(
          goal.goal,
          amount: amount,
          date: date,
          note: note.trim(),
          accountId: accountId,
          placeId: placeId,
        );
      }
      return _db.goalsDao.insertEntry(
        GoalEntriesCompanion.insert(
          goalId: goalId,
          amount: amount,
          date: dateOnly(date),
          note: Value(note.trim()),
          transactionId: Value(moveId),
        ),
      );
    });
  }

  /// Makes the transfer of an entry and returns its id. Putting in, the
  /// account the money is kept in is remembered as the goal's usual place.
  Future<int> _move(
    SavingsGoalRow goal, {
    required int amount,
    required DateTime date,
    required String note,
    required int accountId,
    required int? placeId,
  }) async {
    if (placeId == null) {
      throw ValidationException(tr('Choose where the money is kept.'));
    }
    if (placeId == accountId) {
      throw ValidationException(
        tr('The money cannot move to the account it comes from.'),
      );
    }
    for (final id in [accountId, placeId]) {
      final account = await _db.accountsDao.getById(id);
      if (account == null || account.isArchived) {
        throw ValidationException(tr('Account not found.'));
      }
      if (account.type == AccountType.creditCard) {
        throw ValidationException(
          tr('A goal\'s money cannot be kept in or moved from a credit card.'),
        );
      }
    }
    if (amount < 0) {
      final held =
          heldByPlace(
            (await _db.goalsDao.getEntriesWithMoves(goal.id)).map(_toEntry),
          )[placeId] ??
          0;
      if (held < -amount) {
        throw ValidationException(
          tr('Only {amount} of this goal is in that account.', {
            'amount': formatPoisha(held),
          }),
        );
      }
    }
    final putIn = amount > 0;
    final moveId = await TransactionsRepository(_db).addTransaction(
      TransactionInput(
        type: TransactionType.transfer,
        amount: amount.abs(),
        accountId: putIn ? accountId : placeId,
        toAccountId: putIn ? placeId : accountId,
        date: dateOnly(date),
        note: note.isEmpty ? goal.name : '${goal.name}: $note',
      ),
    );
    if (putIn && goal.accountId != placeId) {
      await _db.goalsDao.updateGoal(goal.copyWith(accountId: Value(placeId)));
    }
    return moveId;
  }

  /// Removes one entry. Refused when what was taken out afterwards would then
  /// be more than what is left.
  Future<void> deleteEntry(int id) {
    return _db.transaction(() async {
      final entry = await _db.goalsDao.getEntry(id);
      if (entry == null) return;
      final goal = await _db.goalsDao.getWithSaved(entry.goalId);
      if (goal != null && goal.saved - entry.amount < 0) {
        throw ValidationException(
          tr(
            'This cannot be removed: money was taken out of the goal after '
            'it.',
          ),
        );
      }
      await _db.goalsDao.deleteEntry(id);
      // The transfer it made goes with it.
      final move = entry.transactionId;
      if (move != null) await _db.transactionsDao.deleteTransaction(move);
    });
  }

  /// Every goal category, by name.
  Stream<List<GoalCategory>> watchCategories() => _db.goalsDao
      .watchCategories()
      .map((rows) => rows.map(_toCategory).toList());

  /// Returns the new category's id.
  Future<int> createCategory({
    required String name,
    String icon = defaultGoalIcon,
  }) {
    return _db.transaction(() async {
      final clean = await _validCategoryName(name);
      return _db.goalsDao.insertCategory(
        GoalCategoriesCompanion.insert(
          name: clean,
          icon: Value(_iconOrDefault(icon)),
        ),
      );
    });
  }

  Future<void> updateCategory(
    int id, {
    required String name,
    required String icon,
  }) {
    return _db.transaction(() async {
      final current = await _db.goalsDao.getCategory(id);
      if (current == null) {
        throw ValidationException(tr('Category not found.'));
      }
      final clean = await _validCategoryName(name, except: id);
      await _db.goalsDao.updateCategory(
        current.copyWith(name: clean, icon: _iconOrDefault(icon)),
      );
    });
  }

  /// Deletes the category. Its goals stay, without a category. Returns what
  /// was deleted, to pass to [restoreCategory] for "Undo", or null when there
  /// was no such category.
  Future<DeletedGoalCategory?> deleteCategory(int id) {
    return _db.transaction(() async {
      final found = await _db.goalsDao.getCategory(id);
      if (found == null) return null;
      final goalIds = await _db.goalsDao.goalIdsIn(id);
      await _db.goalsDao.deleteCategory(id);
      return DeletedGoalCategory._(found, goalIds);
    });
  }

  /// Puts back a category [deleteCategory] took away, and its goals (those
  /// still there) back into it. It keeps its id unless a new category took
  /// that id meanwhile. Returns the category's id.
  Future<int> restoreCategory(DeletedGoalCategory deleted) {
    return _db.transaction(() async {
      final row = deleted._category;
      final taken = await _db.goalsDao.getCategory(row.id) != null;
      final companion = row.toCompanion(true);
      final id = await _db.goalsDao.insertCategory(
        taken ? companion.copyWith(id: const Value.absent()) : companion,
      );
      await _db.goalsDao.setCategoryOf(deleted._goalIds, id);
      return id;
    });
  }

  Future<String> _validCategoryName(String name, {int? except}) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ValidationException(tr('Enter a name.'));
    if (clean.length > maxCategoryName) {
      throw ValidationException(
        tr('The name must be {max} characters or fewer.', {
          'max': maxCategoryName,
        }),
      );
    }
    final all = await _db.goalsDao.getAllCategories();
    final key = clean.toLowerCase();
    if (all.any((c) => c.id != except && c.name.toLowerCase() == key)) {
      throw ValidationException(
        tr('A goal category named "{name}" already exists.', {'name': clean}),
      );
    }
    return clean;
  }

  Future<void> _checkCategory(int? id) async {
    if (id == null) return;
    if (await _db.goalsDao.getCategory(id) == null) {
      throw ValidationException(tr('Category not found.'));
    }
  }

  String _validated(String name, int target) {
    final clean = name.trim();
    if (clean.isEmpty) throw ValidationException(tr('Enter a name.'));
    if (clean.length > 60) {
      throw ValidationException(
        tr('The name must be {max} characters or fewer.', {'max': 60}),
      );
    }
    if (target <= 0) {
      throw ValidationException(tr('The target must be above zero.'));
    }
    return clean;
  }

  String _iconOrDefault(String icon) =>
      goalIcons.contains(icon) ? icon : defaultGoalIcon;
}

GoalWithSaved _toGoalWithSaved(GoalRowWithSaved row) => GoalWithSaved(
  goal: SavingsGoal(
    id: row.goal.id,
    name: row.goal.name,
    target: row.goal.target,
    targetDate: row.goal.targetDate?.toLocal(),
    icon: row.goal.icon,
    createdAt: row.goal.createdAt.toLocal(),
    categoryId: row.goal.categoryId,
    accountId: row.goal.accountId,
  ),
  saved: row.saved,
);

GoalCategory _toCategory(GoalCategoryRow row) =>
    GoalCategory(id: row.id, name: row.name, icon: row.icon);

GoalEntry _toEntry(GoalEntryRowWithMove row) => GoalEntry(
  id: row.entry.id,
  goalId: row.entry.goalId,
  amount: row.entry.amount,
  date: row.entry.date.toLocal(),
  note: row.entry.note,
  fromAccountId: row.move?.accountId,
  toAccountId: row.move?.toAccountId,
);

/// A goal [GoalsRepository.deleteGoal] took away, with its entries, kept only
/// to put it back.
class DeletedGoal {
  const DeletedGoal._(this._goal, this._entries);

  final SavingsGoalRow _goal;
  final List<GoalEntryRow> _entries;
}

/// A goal category [GoalsRepository.deleteCategory] took away, with the goals
/// that were in it, kept only to put it back.
class DeletedGoalCategory {
  const DeletedGoalCategory._(this._category, this._goalIds);

  final GoalCategoryRow _category;
  final List<int> _goalIds;
}
