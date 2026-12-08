import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/goals/data/goals_table.dart';
import 'package:hishab/features/transactions/data/transactions_table.dart';

part 'goals_dao.g.dart';

/// A goal row with the total of its entries, in poisha.
typedef GoalRowWithSaved = ({SavingsGoalRow goal, int saved});

/// An entry with the transfer that moved its money, if it moved.
typedef GoalEntryRowWithMove = ({GoalEntryRow entry, TransactionRow? move});

@DriftAccessor(
  tables: [GoalCategories, SavingsGoals, GoalEntries, Transactions],
)
class GoalsDao extends DatabaseAccessor<AppDatabase> with _$GoalsDaoMixin {
  GoalsDao(super.attachedDatabase);

  JoinedSelectStatement<HasResultSet, dynamic> _withSaved(
    Expression<int> saved,
  ) {
    return select(savingsGoals).join([
        leftOuterJoin(
          goalEntries,
          goalEntries.goalId.equalsExp(savingsGoals.id),
        ),
      ])
      ..addColumns([saved])
      ..groupBy([savingsGoals.id])
      ..orderBy([OrderingTerm.asc(savingsGoals.id)]);
  }

  /// Every goal, oldest first, with what has been put aside for it.
  Stream<List<GoalRowWithSaved>> watchWithSaved() {
    final saved = goalEntries.amount.sum();
    return _withSaved(saved).watch().map(
      (rows) => [
        for (final row in rows)
          (goal: row.readTable(savingsGoals), saved: row.read(saved) ?? 0),
      ],
    );
  }

  Future<GoalRowWithSaved?> getWithSaved(int id) async {
    final saved = goalEntries.amount.sum();
    final query = _withSaved(saved)..where(savingsGoals.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null
        ? null
        : (goal: row.readTable(savingsGoals), saved: row.read(saved) ?? 0);
  }

  Future<List<SavingsGoalRow>> getAllGoals() =>
      (select(savingsGoals)..orderBy([(g) => OrderingTerm.asc(g.id)])).get();

  Future<List<GoalEntryRow>> getAllEntries() =>
      (select(goalEntries)..orderBy([(e) => OrderingTerm.asc(e.id)])).get();

  JoinedSelectStatement<HasResultSet, dynamic> _entriesWithMoves(int goalId) =>
      select(goalEntries).join([
          leftOuterJoin(
            transactions,
            transactions.id.equalsExp(goalEntries.transactionId),
          ),
        ])
        ..where(goalEntries.goalId.equals(goalId))
        ..orderBy([
          OrderingTerm.desc(goalEntries.date),
          OrderingTerm.desc(goalEntries.id),
        ]);

  List<GoalEntryRowWithMove> _withMoves(List<TypedResult> rows) => [
    for (final row in rows)
      (
        entry: row.readTable(goalEntries),
        move: row.readTableOrNull(transactions),
      ),
  ];

  /// The entries of a goal, newest first, with the transfers that moved them.
  Stream<List<GoalEntryRowWithMove>> watchEntries(int goalId) =>
      _entriesWithMoves(goalId).watch().map(_withMoves);

  /// The same, once.
  Future<List<GoalEntryRowWithMove>> getEntriesWithMoves(int goalId) async =>
      _withMoves(await _entriesWithMoves(goalId).get());

  /// The entries of a goal, oldest first.
  Future<List<GoalEntryRow>> getEntriesOf(int goalId) =>
      (select(goalEntries)
            ..where((e) => e.goalId.equals(goalId))
            ..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .get();

  Future<GoalEntryRow?> getEntry(int id) =>
      (select(goalEntries)..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> insertGoal(SavingsGoalsCompanion goal) =>
      into(savingsGoals).insert(goal);

  Future<bool> updateGoal(SavingsGoalRow goal) =>
      update(savingsGoals).replace(goal);

  /// Deletes the goal and, with it, its entries.
  Future<int> deleteGoal(int id) =>
      (delete(savingsGoals)..where((g) => g.id.equals(id))).go();

  /// Every goal category, by name.
  Stream<List<GoalCategoryRow>> watchCategories() =>
      (select(goalCategories)..orderBy([
            (c) => OrderingTerm.asc(c.name.collate(Collate.noCase)),
            (c) => OrderingTerm.asc(c.id),
          ]))
          .watch();

  Future<List<GoalCategoryRow>> getAllCategories() =>
      (select(goalCategories)..orderBy([(c) => OrderingTerm.asc(c.id)])).get();

  Future<GoalCategoryRow?> getCategory(int id) =>
      (select(goalCategories)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<int> insertCategory(GoalCategoriesCompanion category) =>
      into(goalCategories).insert(category);

  Future<bool> updateCategory(GoalCategoryRow category) =>
      update(goalCategories).replace(category);

  /// The ids of the goals in category [id].
  Future<List<int>> goalIdsIn(int id) async {
    final rows = await (select(
      savingsGoals,
    )..where((g) => g.categoryId.equals(id))).get();
    return [for (final row in rows) row.id];
  }

  /// Deletes the category; its goals are left without one.
  Future<void> deleteCategory(int id) async {
    await (update(savingsGoals)..where((g) => g.categoryId.equals(id))).write(
      const SavingsGoalsCompanion(categoryId: Value(null)),
    );
    await (delete(goalCategories)..where((c) => c.id.equals(id))).go();
  }

  /// Puts the goals [goalIds] (those that still exist) into category [id].
  Future<void> setCategoryOf(Iterable<int> goalIds, int id) =>
      (update(savingsGoals)..where((g) => g.id.isIn(goalIds))).write(
        SavingsGoalsCompanion(categoryId: Value(id)),
      );

  Future<int> insertEntry(GoalEntriesCompanion entry) =>
      into(goalEntries).insert(entry);

  Future<int> deleteEntry(int id) =>
      (delete(goalEntries)..where((e) => e.id.equals(id))).go();
}
