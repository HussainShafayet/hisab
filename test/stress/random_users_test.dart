// Made-up people use the app at random: entries, transfers with fees, edits,
// deletes and undos, balance fixes, loans, savings goals, archived accounts
// and input that must be refused. A separate, simple book is kept beside the
// app, and the two must agree to the poisha: every balance, the total, every
// month's income and expense, what is left of each loan and what is in each
// goal. At the end each person's backup is restored into an empty app and must
// give the same again.
//
// Everything is in memory; no file and no phone is touched. It runs small by
// default. For more people and steps:
//
//   STRESS_USERS=200 STRESS_STEPS=300 flutter test test/stress/random_users_test.dart
//
// A failure names the person. STRESS_SEED=<number> STRESS_USERS=1 with the
// same STRESS_STEPS plays exactly that person again.
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/debts/data/debts_repository.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/domain/debt_charge.dart';
import 'package:hishab/features/goals/data/goals_repository.dart';
import 'package:hishab/features/reports/data/reports_repository.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../helpers/test_database.dart';

int _setting(String name, int fallback) =>
    int.tryParse(Platform.environment[name] ?? '') ?? fallback;

void main() {
  final users = _setting('STRESS_USERS', 5);
  final steps = _setting('STRESS_STEPS', 60);
  final firstSeed = _setting('STRESS_SEED', 1);

  test(
    '$users random people, $steps steps each: the money is always right',
    () async {
      final done = <String, int>{};
      for (var seed = firstSeed; seed < firstSeed + users; seed++) {
        final db = createTestDatabase(seedDefaults: true);
        final person = _Person(db, seed);
        try {
          await person.live(steps);
        } on Object catch (e, stack) {
          Error.throwWithStackTrace(
            TestFailure(
              'Person $seed, step ${person.step} (${person.doing}): $e\n'
              'Play it again: STRESS_SEED=$seed STRESS_USERS=1 '
              'STRESS_STEPS=$steps',
            ),
            stack,
          );
        } finally {
          await db.close();
        }
        person.done.forEach((k, n) => done[k] = (done[k] ?? 0) + n);
      }
      printOnFailure('$done');
      if (Platform.environment.containsKey('STRESS_USERS')) {
        // ignore: avoid_print
        print('Did: $done');
      }
    },
    timeout: Timeout.none,
  );
}

/// What one thing the person did should have changed.
class _Effect {
  _Effect(this.date, {this.moves = const {}, this.income = 0, this.spent = 0});

  final DateTime date;

  /// By account id, in poisha.
  final Map<int, int> moves;

  /// What reports should count of it.
  final int income;
  final int spent;
}

class _Loan {
  _Loan(this.direction, this.amount);

  final DebtDirection direction;
  int amount;

  /// By id, in poisha.
  final payments = <int, int>{};
  final charges = <int, int>{};

  int get paid => payments.values.fold(0, (a, b) => a + b);
  int get total => amount + charges.values.fold(0, (a, b) => a + b);
  int get remaining => total - paid;
}

class _Person {
  _Person(this.db, int seed)
    : random = Random(seed),
      entries = TransactionsRepository(db),
      accounts = AccountsRepository(db),
      debts = DebtsRepository(db),
      goals = GoalsRepository(db);

  final AppDatabase db;
  final Random random;
  final TransactionsRepository entries;
  final AccountsRepository accounts;
  final DebtsRepository debts;
  final GoalsRepository goals;

  int step = 0;
  String doing = 'start';
  final done = <String, int>{};

  // The simple book.
  final opening = <int, int>{};
  final inTotal = <int, bool>{};
  final types = <int, AccountType>{};
  final archived = <int>{};
  final book = <String, _Effect>{};
  final loans = <int, _Loan>{};
  final saved = <int, int>{};
  final goalEntries = <int, ({int goal, int amount})>{};
  int _fixes = 0;

  late final List<int> spendOn;
  late final List<int> earnFrom;

  T pick<T>(Iterable<T> from) => from.elementAt(random.nextInt(from.length));

  /// Mostly everyday amounts, sometimes one poisha or many crore.
  int amount() => switch (random.nextInt(20)) {
    0 => 1,
    1 => 1 + random.nextInt(1 << 30) * 100,
    < 8 => 1 + random.nextInt(1000000),
    _ => (1 + random.nextInt(5000)) * 100,
  };

  /// Any minute of 2025 and 2026, with month ends and midnights often.
  DateTime date() {
    final month = DateTime(2025, 1 + random.nextInt(24));
    return switch (random.nextInt(8)) {
      0 => month,
      1 => DateTime(month.year, month.month + 1, 0, 23, 59, 59),
      _ => DateTime(
        month.year,
        month.month,
        1 + random.nextInt(28),
        random.nextInt(24),
        random.nextInt(60),
      ),
    };
  }

  List<int> get usable => [
    for (final id in opening.keys)
      if (!archived.contains(id)) id,
  ];

  Future<void> live(int steps) async {
    for (final a in await accounts.getAccounts(includeArchived: true)) {
      opening[a.id] = a.openingBalance;
      inTotal[a.id] = a.includeInTotal;
      types[a.id] = a.type;
      if (a.isArchived) archived.add(a.id);
    }
    for (var i = 0; i < 4; i++) {
      await _newAccount(i);
    }
    final categories = [
      for (final c in await db.categoriesDao.getAll())
        if (!c.isArchived) c,
    ];
    spendOn = [
      for (final c in categories)
        if (c.type == CategoryType.expense) c.id,
    ];
    earnFrom = [
      for (final c in categories)
        if (c.type == CategoryType.income) c.id,
    ];

    for (step = 1; step <= steps; step++) {
      final (name, action) = _next();
      doing = name;
      await action();
      done[name] = (done[name] ?? 0) + 1;
      await _checkBalances(db);
      if (step % 50 == 0) await _checkAll(db);
    }
    doing = 'last check';
    await _checkAll(db);
    doing = 'backup and restore';
    await _checkBackup();
  }

  (String, Future<void> Function()) _next() => switch (random.nextInt(100)) {
    < 32 => ('add', _add),
    < 40 => ('transfer', _transfer),
    < 50 => ('edit', _edit),
    < 57 => ('delete', _delete),
    < 61 => ('delete and undo', _deleteAndUndo),
    < 64 => ('fix balance', _fixBalance),
    < 70 => ('new loan', _newLoan),
    < 78 => ('pay loan', _payLoan),
    < 81 => ('loan charge', _chargeLoan),
    < 83 => ('change loan', _changeLoan),
    < 85 => ('take payment back', _takePaymentBack),
    < 86 => ('delete loan', _deleteLoan),
    < 91 => ('goal', _goal),
    < 92 => ('take goal entry back', _takeGoalEntryBack),
    < 95 => ('archive', _archive),
    _ => ('wrong input', _wrongInput),
  };

  Future<void> _newAccount(int i) async {
    final type = pick(AccountType.values);
    final start = random.nextBool() ? 0 : amount();
    final counts = random.nextInt(4) > 0;
    final id = await accounts.createAccount(
      name: 'Stress $i',
      type: type,
      openingBalance: start,
      includeInTotal: counts,
    );
    // A card's opening balance may be kept as money owed, so its starting
    // point is read back; everything after it is counted here.
    opening[id] = (await accounts.getAccount(id))!.openingBalance;
    expect(opening[id]!.abs(), start, reason: 'opening balance');
    inTotal[id] = counts;
    types[id] = type;
  }

  TransactionInput _entry() {
    final type = random.nextInt(4) == 0
        ? TransactionType.income
        : TransactionType.expense;
    return TransactionInput(
      type: type,
      amount: amount(),
      accountId: pick(usable),
      categoryId: pick(type == TransactionType.income ? earnFrom : spendOn),
      date: date(),
      note: pick(['', 'চা', "Rahim's shop", '☕ "tea", 50%']),
    );
  }

  TransactionInput _move() {
    final from = pick(usable);
    return TransactionInput(
      type: TransactionType.transfer,
      amount: amount(),
      accountId: from,
      toAccountId: pick(usable.where((id) => id != from)),
      date: date(),
    );
  }

  _Effect _effectOf(TransactionInput t) => switch (t.type) {
    TransactionType.income => _Effect(
      t.date,
      moves: {t.accountId: t.amount},
      income: t.amount,
    ),
    TransactionType.expense => _Effect(
      t.date,
      moves: {t.accountId: -t.amount},
      spent: t.amount,
    ),
    TransactionType.transfer => _Effect(
      t.date,
      moves: {t.accountId: -t.amount, t.toAccountId!: t.amount},
    ),
  };

  Iterable<String> get _own => book.keys.where((k) => k.startsWith('t'));
  int _idOf(String key) => int.parse(key.substring(1));

  Future<void> _add() async {
    final input = _entry();
    book['t${await entries.addTransaction(input)}'] = _effectOf(input);
  }

  Future<void> _transfer() async {
    if (usable.length < 2) return;
    final input = _move();
    final fee = random.nextBool() ? 0 : 1 + random.nextInt(5000);
    final id = await entries.addTransaction(input, fee: fee);
    book['t$id'] = _effectOf(input);
    if (fee > 0) {
      book['fee$id'] = _Effect(
        input.date,
        moves: {input.accountId: -fee},
        spent: fee,
      );
    }
  }

  Future<void> _edit() async {
    if (_own.isEmpty) return;
    final key = pick(_own);
    final input = usable.length > 1 && random.nextInt(4) == 0
        ? _move()
        : _entry();
    await entries.updateTransaction(_idOf(key), input);
    book[key] = _effectOf(input);
  }

  Future<void> _delete() async {
    if (_own.isEmpty) return;
    final key = pick(_own);
    expect(await entries.deleteTransaction(_idOf(key)), isNotNull);
    book.remove(key);
  }

  Future<void> _deleteAndUndo() async {
    if (_own.isEmpty) return;
    final gone = await entries.deleteTransactions({
      for (var i = 0; i < 3; i++) _idOf(pick(_own)),
    });
    await entries.restoreTransactions(gone);
  }

  Future<void> _fixBalance() async {
    final id = pick(usable);
    final target = random.nextBool() ? amount() : -amount();
    final change = target - _balance(id);
    await accounts.adjustBalance(id, targetBalance: target);
    book['fix${_fixes++}'] = _Effect(DateTime.now(), moves: {id: change});
  }

  Future<void> _newLoan() async {
    final direction = pick(DebtDirection.values);
    final sum = amount();
    final on = date();
    final account = random.nextInt(4) == 0 ? null : pick(usable);
    final id = await debts.createDebt(
      person: pick(['Rahim', 'Karim', 'আপা']),
      direction: direction,
      amount: sum,
      openedOn: on,
      accountId: account,
    );
    loans[id] = _Loan(direction, sum);
    _bookLoan(id, sum, on, account);
  }

  void _bookLoan(int id, int sum, DateTime on, int? account) {
    final sign = loans[id]!.direction == DebtDirection.lent ? -1 : 1;
    book['loan$id'] = _Effect(on, moves: {?account: sign * sum});
  }

  Future<void> _payLoan() async {
    final open = loans.keys.where((id) => loans[id]!.remaining > 0);
    if (open.isEmpty) return;
    final id = pick(open);
    final loan = loans[id]!;
    final lent = loan.direction == DebtDirection.lent;
    final sum = random.nextInt(3) == 0
        ? loan.remaining
        : min(loan.remaining, amount());
    final account = random.nextInt(4) == 0 ? null : pick(usable);
    final fee = !lent && account != null && random.nextBool()
        ? 1 + random.nextInt(3000)
        : 0;
    final on = date();
    final payment = await debts.addPayment(
      id,
      amount: sum,
      paidOn: on,
      accountId: account,
      fee: fee,
    );
    loan.payments[payment] = sum;
    book['pay$payment'] = _Effect(
      on,
      moves: {?account: lent ? sum : -sum - fee},
      spent: fee,
    );
  }

  Future<void> _chargeLoan() async {
    final mine = loans.keys.where(
      (id) => loans[id]!.direction == DebtDirection.borrowed,
    );
    if (mine.isEmpty) return;
    final id = pick(mine);
    final sum = 1 + random.nextInt(200000);
    final account = random.nextBool() ? null : pick(usable);
    final on = date();
    final charge = await debts.addCharge(
      id,
      amount: sum,
      chargedOn: on,
      kind: pick(DebtChargeKind.values),
      accountId: account,
    );
    loans[id]!.charges[charge] = sum;
    // Spending, but no account's balance moves.
    book['charge$charge'] = _Effect(on, spent: account == null ? 0 : sum);
  }

  Future<void> _changeLoan() async {
    if (loans.isEmpty) return;
    final id = pick(loans.keys);
    final loan = loans[id]!;
    final sum = max(1, loan.paid) + random.nextInt(100000);
    final account = pick(usable);
    final on = date();
    await debts.updateDebt(
      id,
      person: 'Salma',
      direction: loan.direction,
      amount: sum,
      openedOn: on,
      dueOn: null,
      note: '',
      accountId: account,
    );
    loan.amount = sum;
    _bookLoan(id, sum, on, account);
  }

  Future<void> _takePaymentBack() async {
    final paid = loans.values.where((l) => l.payments.isNotEmpty);
    if (paid.isEmpty) return;
    final loan = pick(paid);
    final payment = pick(loan.payments.keys);
    final gone = await debts.deletePayment(payment);
    if (random.nextBool()) {
      await debts.restorePayment(gone);
      return;
    }
    loan.payments.remove(payment);
    book.remove('pay$payment');
  }

  Future<void> _deleteLoan() async {
    if (loans.isEmpty) return;
    final id = pick(loans.keys);
    await debts.deleteDebt(id);
    final loan = loans.remove(id)!;
    book.remove('loan$id');
    loan.payments.keys.forEach(_forgetPayment);
    for (final charge in loan.charges.keys) {
      book.remove('charge$charge');
    }
  }

  void _forgetPayment(int id) => book.remove('pay$id');

  Future<void> _goal() async {
    if (saved.length < 2) {
      saved[await goals.createGoal(name: 'Eid', target: amount())] = 0;
      return;
    }
    final id = pick(saved.keys);
    final had = saved[id]!;
    final places = usable.where((a) => types[a] != AccountType.creditCard);
    final on = date();
    if (had > 0 && random.nextInt(3) == 0) {
      // Taken out of the goal without moving it between accounts.
      final sum = 1 + random.nextInt(min(had, 1 << 30));
      final entry = await goals.addEntry(id, amount: -sum, date: on);
      goalEntries[entry] = (goal: id, amount: -sum);
      saved[id] = had - sum;
      return;
    }
    final sum = amount();
    final move = places.length > 1 && random.nextBool();
    final from = move ? pick(places) : null;
    final to = move ? pick(places.where((a) => a != from)) : null;
    final entry = await goals.addEntry(
      id,
      amount: sum,
      date: on,
      accountId: from,
      placeId: to,
    );
    goalEntries[entry] = (goal: id, amount: sum);
    saved[id] = had + sum;
    book['goal$entry'] = _Effect(
      on,
      moves: move ? {from!: -sum, to!: sum} : const {},
    );
  }

  Future<void> _takeGoalEntryBack() async {
    if (goalEntries.isEmpty) return;
    final id = pick(goalEntries.keys);
    final (:goal, amount: sum) = goalEntries[id]!;
    if (saved[goal]! - sum < 0) {
      await _refused(() => goals.deleteEntry(id));
      return;
    }
    await goals.deleteEntry(id);
    goalEntries.remove(id);
    book.remove('goal$id');
    saved[goal] = saved[goal]! - sum;
  }

  Future<void> _archive() async {
    if (archived.isNotEmpty && random.nextBool()) {
      final id = pick(archived);
      await accounts.restoreAccount(id);
      archived.remove(id);
    } else if (usable.length > 2) {
      final id = pick(usable);
      await accounts.archiveAccount(id);
      archived.add(id);
    }
  }

  /// Input the app must refuse. The check after the step sees that nothing
  /// of it was kept.
  Future<void> _wrongInput() async {
    final account = pick(usable);
    TransactionInput wrong({
      TransactionType type = TransactionType.expense,
      int amount = 100,
      int? from,
      int? to,
      int? category,
    }) => TransactionInput(
      type: type,
      amount: amount,
      accountId: from ?? account,
      toAccountId: to,
      categoryId: category,
      date: date(),
    );
    final spend = pick(spendOn);
    await _refused(
      () => entries.addTransaction(wrong(amount: 0, category: spend)),
    );
    await _refused(
      () => entries.addTransaction(wrong(amount: -5, category: spend)),
    );
    await _refused(() => entries.addTransaction(wrong()));
    await _refused(
      () => entries.addTransaction(wrong(category: pick(earnFrom))),
    );
    await _refused(
      () => entries.addTransaction(
        wrong(type: TransactionType.transfer, to: account),
      ),
    );
    if (archived.isNotEmpty) {
      await _refused(
        () => entries.addTransaction(
          wrong(from: pick(archived), category: spend),
        ),
      );
    }
    if (loans.isNotEmpty) {
      final id = pick(loans.keys);
      await _refused(
        () => debts.addPayment(
          id,
          amount: loans[id]!.remaining + 1,
          paidOn: date(),
          accountId: account,
        ),
      );
    }
  }

  Future<void> _refused(Future<Object?> Function() action) =>
      expectLater(action(), throwsA(isA<ValidationException>()));

  int _balance(int account) {
    var sum = opening[account]!;
    for (final effect in book.values) {
      sum += effect.moves[account] ?? 0;
    }
    return sum;
  }

  Future<void> _checkBalances(AppDatabase db) async {
    final repository = AccountsRepository(db);
    final shown = await repository.watchAccounts(includeArchived: true).first;
    expect(
      {for (final a in shown) a.account.id: a.balance},
      {for (final id in opening.keys) id: _balance(id)},
      reason: 'account balances',
    );
    var total = 0;
    for (final id in usable) {
      if (inTotal[id]!) total += _balance(id);
    }
    expect(await repository.totalBalance(), total, reason: 'total balance');
  }

  Future<void> _checkAll(AppDatabase db) async {
    await _checkBalances(db);
    final reports = ReportsRepository(db);
    for (var i = 0; i < 24; i++) {
      final range = monthRange(DateTime(2025, 1 + i));
      final inMonth = book.values.where(
        (e) => !e.date.isBefore(range.start) && e.date.isBefore(range.end),
      );
      final income = inMonth.fold(0, (sum, e) => sum + e.income);
      final spent = inMonth.fold(0, (sum, e) => sum + e.spent);
      final totals = await reports.totals(range);
      final name = '${range.start.year}-${range.start.month}';
      expect(totals.income, income, reason: 'income of $name');
      expect(totals.expense, spent, reason: 'expense of $name');
      final parts = await reports.expenseByCategory(range);
      expect(
        parts.fold(0, (sum, c) => sum + c.total),
        spent,
        reason: 'the categories of $name add up',
      );
    }
    expect(
      {
        for (final item in await DebtsRepository(db).watchDebts().first)
          item.debt.id: (item.paid, item.remaining),
      },
      {
        for (final MapEntry(:key, :value) in loans.entries)
          key: (value.paid, value.remaining),
      },
      reason: 'loans',
    );
    expect(
      {
        for (final g in await GoalsRepository(db).watchGoals().first)
          g.goal.id: g.saved,
      },
      saved,
      reason: 'savings goals',
    );
  }

  Future<void> _checkBackup() async {
    final now = DateTime(2026, 12, 25);
    final text = (await BackupRepository(db).buildBackup(now)).encode();
    final other = createTestDatabase(seedDefaults: true);
    try {
      final restored = BackupRepository(other);
      await restored.restore(BackupData.decode(text));
      await _checkAll(other);
      expect(
        (await restored.buildBackup(now)).encode() == text,
        isTrue,
        reason: 'a backup of the restored data is the same backup',
      );
    } finally {
      await other.close();
    }
  }
}
