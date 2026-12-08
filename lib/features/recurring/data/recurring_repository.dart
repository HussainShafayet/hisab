import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Incomes and expenses that repeat: the rules, and turning their days into
/// transactions, either by itself or when the person says so.
class RecurringRepository {
  RecurringRepository(this._db) : _transactions = TransactionsRepository(_db);

  final AppDatabase _db;
  final TransactionsRepository _transactions;

  static const maxTitleLength = 60;

  Stream<List<RecurringRule>> watchRules() => _db.recurringDao.watchAll().map(
    (rows) => [for (final row in rows) _toRule(row)],
  );

  Future<List<RecurringRule>> getRules() async => [
    for (final row in await _db.recurringDao.getAll()) _toRule(row),
  ];

  Future<RecurringRule?> getRule(int id) async {
    final row = await _db.recurringDao.getById(id);
    return row == null ? null : _toRule(row);
  }

  /// Saves a new rule and returns its id. The first day it is due is
  /// [startDate].
  Future<int> createRule({
    required String title,
    required TransactionType type,
    required int amount,
    required int accountId,
    required int categoryId,
    required RecurrenceFrequency frequency,
    required DateTime startDate,
    DateTime? endDate,
    bool autoAdd = false,
    bool remind = true,
    DateTime? countFrom,
  }) {
    return _db.transaction(() async {
      final name = await _validate(
        title: title,
        type: type,
        amount: amount,
        accountId: accountId,
        categoryId: categoryId,
        startDate: startDate,
        endDate: endDate,
      );
      final start = dateOnly(startDate);
      return _db.recurringDao.insertRule(
        RecurringRulesCompanion.insert(
          title: name,
          type: type,
          amount: amount,
          accountId: accountId,
          categoryId: categoryId,
          frequency: frequency,
          startDate: start,
          nextDue: countFrom == null
              ? start
              : firstDayFrom(start, frequency, countFrom),
          endDate: Value(endDate == null ? null : dateOnly(endDate)),
          autoAdd: Value(autoAdd),
          remind: Value(remind),
        ),
      );
    });
  }

  /// Changes a rule. When the first day or how often it repeats changes, the
  /// days start again from the new first day; otherwise it carries on from the
  /// day it was waiting for.
  Future<void> updateRule(
    int id, {
    required String title,
    required TransactionType type,
    required int amount,
    required int accountId,
    required int categoryId,
    required RecurrenceFrequency frequency,
    required DateTime startDate,
    DateTime? endDate,
    required bool autoAdd,
    required bool remind,
    DateTime? countFrom,
  }) {
    return _db.transaction(() async {
      final row = await _requireRow(id);
      final name = await _validate(
        title: title,
        type: type,
        amount: amount,
        accountId: accountId,
        categoryId: categoryId,
        startDate: startDate,
        endDate: endDate,
        // The account and category it already has may have been archived.
        existing: row,
      );
      final start = dateOnly(startDate);
      final restart =
          start != _toRule(row).startDate || frequency != row.frequency;
      await _db.recurringDao.updateRule(
        row.copyWith(
          title: name,
          type: type,
          amount: amount,
          accountId: accountId,
          categoryId: categoryId,
          frequency: frequency,
          startDate: start,
          nextDue: restart
              ? _restartFrom(_toRule(row), start, frequency, countFrom)
              : row.nextDue,
          endDate: Value(endDate == null ? null : dateOnly(endDate)),
          autoAdd: autoAdd,
          remind: remind,
        ),
      );
    });
  }

  /// Pauses the rule, or resumes it. Resuming on [today] leaves out the days
  /// that came while it was paused (and any left waiting): it goes on from
  /// its first day on or after [today], so an automatic rule does not add
  /// the paused months all at once.
  Future<void> setPaused(
    int id, {
    required bool paused,
    DateTime? today,
  }) async {
    final row = await _requireRow(id);
    var next = row.nextDue;
    if (!paused && today != null) {
      final rule = _toRule(row);
      next = rule.nextDue;
      while (next.isBefore(dateOnly(today))) {
        next = nextOccurrence(next, rule.frequency, rule.startDate);
      }
    }
    await _db.recurringDao.updateRule(
      row.copyWith(isPaused: paused, nextDue: next),
    );
  }

  /// Deletes the rule. The transactions it already made stay. Returns what
  /// was deleted, to pass to [restoreRule] for "Undo".
  Future<DeletedRule> deleteRule(int id) async {
    final row = await _requireRow(id);
    await _db.recurringDao.deleteRule(id);
    return DeletedRule._(row);
  }

  /// Puts back a rule [deleteRule] took away, as it was: the same next day,
  /// paused or not. It keeps its id unless a new rule took that id meanwhile.
  /// Returns the rule's id.
  Future<int> restoreRule(DeletedRule deleted) async {
    final rule = deleted._row.toCompanion(true);
    final taken = await _db.recurringDao.getById(deleted._row.id) != null;
    return _db.recurringDao.insertRule(
      taken ? rule.copyWith(id: const Value.absent()) : rule,
    );
  }

  /// Adds the transaction for the day that is waiting (the oldest one due on
  /// or before [today]) and moves the rule on to the next day. [amount] is
  /// what to add when it differs from the rule's usual amount. Returns the new
  /// transaction's id.
  Future<int> addDue(int id, DateTime today, {int? amount}) {
    return _db.transaction(() async {
      final rule = _toRule(await _requireRow(id));
      final day = _waitingDay(rule, today);
      final value = amount ?? rule.amount;
      if (value <= 0) {
        throw ValidationException(tr('The amount must be above zero.'));
      }
      final transactionId = await _transactions.addTransaction(
        _transactionFor(rule, day, value, today),
      );
      await _moveOn(rule, day);
      return transactionId;
    });
  }

  /// Leaves out the day that is waiting: no transaction, the rule moves on.
  Future<void> skipDue(int id, DateTime today) {
    return _db.transaction(() async {
      final rule = _toRule(await _requireRow(id));
      await _moveOn(rule, _waitingDay(rule, today));
    });
  }

  /// Leaves out every day that is waiting, at once: no transactions, the
  /// rule moves on to its first day after [today].
  Future<void> skipAllDue(int id, DateTime today) {
    return _db.transaction(() async {
      final row = await _requireRow(id);
      final rule = _toRule(row);
      _waitingDay(rule, today);
      final last = dateOnly(today);
      var day = rule.nextDue;
      while (!day.isAfter(last)) {
        day = nextOccurrence(day, rule.frequency, rule.startDate);
      }
      await _db.recurringDao.updateRule(row.copyWith(nextDue: day));
    });
  }

  /// Adds every day that is due on or before [today] for the rules that add
  /// themselves, catching up on days missed while the app was closed. A rule
  /// whose transaction cannot be saved (its account was archived, say) is
  /// left waiting. Returns how many transactions were added.
  ///
  /// Each rule is done in one database transaction that reads the rule again
  /// first, so two runs at once (the app starting and coming to the front, or
  /// a rule changing meanwhile) never add the same day twice, and a run cut
  /// short leaves nothing half done.
  Future<int> addAutomatic(DateTime today) async {
    var added = 0;
    for (final listed in await getRules()) {
      if (listed.isPaused || !listed.autoAdd) continue;
      added += await _db.transaction(() async {
        final row = await _db.recurringDao.getById(listed.id);
        if (row == null) return 0;
        final rule = _toRule(row);
        if (rule.isPaused || !rule.autoAdd) return 0;
        var count = 0;
        var next = rule.nextDue;
        for (final day in dueDates(rule, today)) {
          try {
            await _transactions.addTransaction(
              _transactionFor(rule, day, rule.amount, today),
            );
          } on ValidationException {
            break;
          }
          count++;
          next = nextOccurrence(day, rule.frequency, rule.startDate);
        }
        if (next != rule.nextDue) {
          await _db.recurringDao.updateRule(row.copyWith(nextDue: next));
        }
        return count;
      });
    }
    return added;
  }

  /// [_restartDay], and not before [countFrom] when that is given (the days
  /// already gone are not to be counted).
  DateTime _restartFrom(
    RecurringRule old,
    DateTime start,
    RecurrenceFrequency frequency,
    DateTime? countFrom,
  ) {
    final next = _restartDay(old, start, frequency);
    if (countFrom == null) return next;
    var day = next;
    while (day.isBefore(dateOnly(countFrom))) {
      day = nextOccurrence(day, frequency, start);
    }
    return day;
  }

  /// The first day of the changed schedule ([start], [frequency]) that comes
  /// after the last day [old] already added or skipped, so changing the day
  /// of the month never brings those back. With nothing handled yet, [start].
  DateTime _restartDay(
    RecurringRule old,
    DateTime start,
    RecurrenceFrequency frequency,
  ) {
    DateTime? handled;
    var day = old.startDate;
    // Ten thousand steps is about two hundred years of weeks.
    for (var step = 0; step < 10000 && day.isBefore(old.nextDue); step++) {
      handled = day;
      day = nextOccurrence(day, old.frequency, old.startDate);
    }
    var next = start;
    for (
      var step = 0;
      step < 10000 && handled != null && !next.isAfter(handled);
      step++
    ) {
      next = nextOccurrence(next, frequency, start);
    }
    return next;
  }

  DateTime _waitingDay(RecurringRule rule, DateTime today) {
    if (rule.isPaused) {
      throw ValidationException(tr('This recurring item is paused.'));
    }
    final dates = dueDates(rule, today, limit: 1);
    if (dates.isEmpty) {
      throw ValidationException(tr('Nothing is due yet.'));
    }
    return dates.first;
  }

  Future<void> _moveOn(RecurringRule rule, DateTime day) async {
    final row = await _requireRow(rule.id);
    await _db.recurringDao.updateRule(
      row.copyWith(
        nextDue: nextOccurrence(day, rule.frequency, rule.startDate),
      ),
    );
  }

  TransactionInput _transactionFor(
    RecurringRule rule,
    DateTime day,
    int amount,
    DateTime now,
  ) => TransactionInput(
    type: rule.type,
    amount: amount,
    accountId: rule.accountId,
    categoryId: rule.categoryId,
    date: combineDayWithTime(day, now),
    note: rule.title,
  );

  Future<RecurringRuleRow> _requireRow(int id) async {
    final row = await _db.recurringDao.getById(id);
    if (row == null) {
      throw ValidationException(tr('Recurring item not found.'));
    }
    return row;
  }

  /// Checks a rule and returns its trimmed title.
  Future<String> _validate({
    required String title,
    required TransactionType type,
    required int amount,
    required int accountId,
    required int categoryId,
    required DateTime startDate,
    required DateTime? endDate,
    RecurringRuleRow? existing,
  }) async {
    final name = title.trim();
    if (name.isEmpty) throw ValidationException(tr('Name is required.'));
    if (name.length > maxTitleLength) {
      throw ValidationException(
        tr('Name must be {max} characters or fewer.', {'max': maxTitleLength}),
      );
    }
    if (type == TransactionType.transfer) {
      throw ValidationException(
        tr('A recurring item is an income or an expense.'),
      );
    }
    if (amount <= 0) {
      throw ValidationException(tr('The amount must be above zero.'));
    }
    if (endDate != null && dateOnly(endDate).isBefore(dateOnly(startDate))) {
      throw ValidationException(
        tr('The end day cannot be before the first day.'),
      );
    }

    final account = await _db.accountsDao.getById(accountId);
    if (account == null) throw ValidationException(tr('Account not found.'));
    if (account.isArchived && accountId != existing?.accountId) {
      throw ValidationException(
        tr('The account "{name}" is archived.', {'name': account.name}),
      );
    }
    final category = await _db.categoriesDao.getById(categoryId);
    if (category == null) throw ValidationException(tr('Category not found.'));
    if (category.type != type.categoryType) {
      final args = {'name': category.name};
      throw ValidationException(
        type == TransactionType.income
            ? tr('The category "{name}" is not an income category.', args)
            : tr('The category "{name}" is not an expense category.', args),
      );
    }
    if (category.isArchived && categoryId != existing?.categoryId) {
      throw ValidationException(
        tr('The category "{name}" is archived.', {'name': category.name}),
      );
    }
    return name;
  }

  RecurringRule _toRule(RecurringRuleRow row) => RecurringRule(
    id: row.id,
    title: row.title,
    type: row.type,
    amount: row.amount,
    accountId: row.accountId,
    categoryId: row.categoryId,
    frequency: row.frequency,
    startDate: row.startDate.toLocal(),
    nextDue: row.nextDue.toLocal(),
    endDate: row.endDate?.toLocal(),
    autoAdd: row.autoAdd,
    remind: row.remind,
    isPaused: row.isPaused,
  );
}

/// A rule [RecurringRepository.deleteRule] took away, kept only to put it
/// back.
class DeletedRule {
  const DeletedRule._(this._row);

  final RecurringRuleRow _row;
}
