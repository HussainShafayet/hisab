import 'package:drift/drift.dart';
import 'package:hishab/features/accounts/data/accounts_table.dart';
import 'package:hishab/features/transactions/data/transactions_table.dart';

/// The kinds of goal the person keeps (Emergency fund, Bike, Umrah...), to
/// group the goals by. Made, renamed and deleted by the person.
@DataClassName('GoalCategoryRow')
class GoalCategories extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 40)();

  /// A key of the icons a goal can have (see `goalIcons`).
  TextColumn get icon => text().withDefault(const Constant('target'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}

/// Things being saved up for. A goal may say which account its money is kept
/// in; then putting money in or taking it out can move it as a transfer.
/// Otherwise the money is set aside in the app only.
@DataClassName('SavingsGoalRow')
class SavingsGoals extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get name => text().withLength(min: 1, max: 60)();

  /// What is being saved, in poisha.
  IntColumn get target => integer()();

  /// The day the goal should be reached by (midnight, local), if there is one.
  DateTimeColumn get targetDate => dateTime().nullable()();

  /// A key of the icons a goal can have (see `goalIcons`).
  TextColumn get icon => text().withDefault(const Constant('target'))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// The goal's category, if it has one. Deleting the category leaves the
  /// goal without one.
  IntColumn get categoryId => integer().nullable().references(
    GoalCategories,
    #id,
    onDelete: KeyAction.setNull,
  )();

  /// The account the goal's money is kept in (Wife's keeping, a bank...), if
  /// the person chose one.
  IntColumn get accountId => integer().nullable().references(
    Accounts,
    #id,
    onDelete: KeyAction.setNull,
  )();

  @override
  List<String> get customConstraints => ['CHECK (target > 0)'];
}

/// Money put into a goal (above zero) or taken out of it (below zero).
@DataClassName('GoalEntryRow')
@TableIndex(name: 'idx_goal_entries_goal_id', columns: {#goalId})
class GoalEntries extends Table {
  IntColumn get id => integer().autoIncrement()();

  IntColumn get goalId =>
      integer().references(SavingsGoals, #id, onDelete: KeyAction.cascade)();

  /// In poisha. Not zero.
  IntColumn get amount => integer()();

  DateTimeColumn get date => dateTime()();

  TextColumn get note => text().withDefault(const Constant(''))();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// The transfer that moved this money into (or out of) the account the
  /// goal's money is kept in, if it moved. Removing the entry removes it.
  IntColumn get transactionId => integer().nullable().references(
    Transactions,
    #id,
    onDelete: KeyAction.setNull,
  )();

  @override
  List<String> get customConstraints => ['CHECK (amount <> 0)'];
}
