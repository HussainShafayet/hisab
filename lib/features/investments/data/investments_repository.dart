import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/utils/money.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/investments/data/investments_dao.dart';
import 'package:hishab/features/investments/domain/investment.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Everything the UI needs for investments: reading them with their sums, and
/// making, changing and deleting them and their lines, with the rules checked
/// in one place. When a line names an account, that account's balance moves
/// too: profit as income, and everything else (money put in or taken back, a
/// share paid, others' money in or handed back) through a correction (not
/// spending, not income).
class InvestmentsRepository {
  InvestmentsRepository(this._db);

  final AppDatabase _db;

  static const maxNameLength = 60;
  static const maxNoteLength = 200;

  /// Every investment, oldest first, with what went in, came as profit and was
  /// taken back.
  Stream<List<InvestmentItem>> watchInvestments() => _db.investmentsDao
      .watchWithSums()
      .map((rows) => rows.map(_toItem).toList());

  Future<InvestmentItem?> getInvestment(int id) async {
    final row = await _db.investmentsDao.getWithSums(id);
    return row == null ? null : _toItem(row);
  }

  /// The lines of investment [investmentId], newest first.
  Stream<List<InvestmentEntry>> watchEntries(int investmentId) => _db
      .investmentsDao
      .watchEntries(investmentId)
      .map((rows) => rows.map(_toEntry).toList());

  /// Returns the new investment's id.
  Future<int> createInvestment({
    required String name,
    String note = '',
    required DateTime startedOn,
  }) async {
    final clean = _validatedName(name);
    _validateNote(note);
    return _db.investmentsDao.insertInvestment(
      InvestmentsCompanion.insert(
        name: clean,
        note: Value(note.trim()),
        startedOn: dateOnly(startedOn),
      ),
    );
  }

  Future<void> updateInvestment(
    int id, {
    required String name,
    String note = '',
    required DateTime startedOn,
  }) async {
    final current = await _requireInvestment(id);
    final clean = _validatedName(name);
    _validateNote(note);
    await _db.investmentsDao.updateInvestment(
      current.copyWith(
        name: clean,
        note: note.trim(),
        startedOn: dateOnly(startedOn),
      ),
    );
  }

  /// Sets what the money still in the investment is worth now. Null clears it,
  /// so the money is taken to be worth what it cost again.
  Future<void> setCurrentValue(int id, int? value) async {
    final current = await _requireInvestment(id);
    if (value != null && value < 0) {
      throw ValidationException(tr('The value cannot be negative.'));
    }
    await _db.investmentsDao.updateInvestment(
      current.copyWith(currentValue: Value(value)),
    );
  }

  /// Closes the investment (it is over; what was not taken back is lost) or
  /// opens it again.
  Future<void> setClosed(int id, {required bool closed}) async {
    final current = await _requireInvestment(id);
    await _db.investmentsDao.updateInvestment(
      current.copyWith(isClosed: closed),
    );
  }

  /// Deletes the investment, its lines and every balance change they made.
  Future<void> deleteInvestment(int id) {
    return _db.transaction(() async {
      await _requireInvestment(id);
      final entries = await _db.investmentsDao.getEntries(id);
      await _db.investmentsDao.deleteInvestment(id);
      for (final entry in entries) {
        await _deleteTransaction(entry.transactionId);
        await _deleteTransaction(entry.heldTransactionId);
      }
    });
  }

  /// Adds a line and returns its id. Money cannot be taken back beyond what
  /// is still in the investment: the rest is profit. For others' money the
  /// [note] is their name: no more can be marked than is in it and not marked
  /// yet, and no more handed back than is theirs. With an [accountId], that
  /// account's balance moves too.
  Future<int> addEntry(
    int investmentId, {
    required InvestmentEntryKind kind,
    required int amount,
    required DateTime date,
    String note = '',
    int? accountId,
  }) {
    return _db.transaction(() async {
      final item = await getInvestment(investmentId);
      if (item == null) {
        throw ValidationException(tr('Investment not found.'));
      }
      if (kind == InvestmentEntryKind.profitShare) {
        throw ArgumentError('A profit share is added with shareProfit.');
      }
      if (amount <= 0) {
        throw ValidationException(tr('The amount must be above zero.'));
      }
      _validateNote(note);
      if (kind == InvestmentEntryKind.putIn && item.investment.isClosed) {
        throw ValidationException(
          tr('This investment is closed. Open it again to put money in.'),
        );
      }
      if (kind == InvestmentEntryKind.takeBack && amount > item.stillIn) {
        throw ValidationException(
          item.stillIn == 0
              ? tr(
                  'No money is left in it to take back. Money above what you '
                  'put in is profit: record it as profit.',
                )
              : tr(
                  'Only {amount} of what you put in is still there. Money '
                  'above that is profit: record it as profit.',
                  {'amount': formatPoisha(item.stillIn)},
                ),
        );
      }
      if (kind == InvestmentEntryKind.othersIn ||
          kind == InvestmentEntryKind.othersBack) {
        await _checkOthers(item, kind, person: note, amount: amount);
      }
      await _requireUsableAccount(accountId);

      final transactionId = accountId == null
          ? null
          : await _moveBalance(
              accountId: accountId,
              kind: kind,
              amount: amount,
              date: date,
              name: item.investment.name,
            );
      return _db.investmentsDao.insertEntry(
        InvestmentEntriesCompanion.insert(
          investmentId: investmentId,
          kind: kind,
          amount: amount,
          date: date,
          note: Value(note.trim()),
          accountId: Value(accountId),
          transactionId: Value(transactionId),
        ),
      );
    });
  }

  /// Pays [amount] of the profit line [profitEntryId] to someone else, and
  /// returns the new line's id. That part stops counting as your income. With
  /// an [accountId], the money leaves that account, not as spending.
  Future<int> shareProfit(
    int profitEntryId, {
    required int amount,
    required DateTime date,
    String note = '',
    int? accountId,
  }) {
    return _db.transaction(() async {
      final profit = await _db.investmentsDao.getEntry(profitEntryId);
      if (profit == null || profit.kind != InvestmentEntryKind.profit) {
        throw ValidationException(tr('That line was not found.'));
      }
      if (amount <= 0) {
        throw ValidationException(tr('The amount must be above zero.'));
      }
      _validateNote(note);
      final shares = await _db.investmentsDao.getSharesOf(profitEntryId);
      final left = shares.fold(profit.amount, (sum, s) => sum - s.amount);
      if (amount > left) {
        throw ValidationException(
          tr('Only {amount} of this profit is left to share.', {
            'amount': formatPoisha(left),
          }),
        );
      }
      await _requireUsableAccount(accountId);
      final investment = await _requireInvestment(profit.investmentId);

      final held = await _holdBack(profit, amount);
      final paid = accountId == null
          ? null
          : await _moveBalance(
              accountId: accountId,
              kind: InvestmentEntryKind.profitShare,
              amount: amount,
              date: date,
              name: investment.name,
            );
      return _db.investmentsDao.insertEntry(
        InvestmentEntriesCompanion.insert(
          investmentId: profit.investmentId,
          kind: InvestmentEntryKind.profitShare,
          amount: amount,
          date: date,
          note: Value(note.trim()),
          accountId: Value(accountId),
          transactionId: Value(paid),
          sourceEntryId: Value(profit.id),
          heldTransactionId: Value(held),
        ),
      );
    });
  }

  /// Deletes a line and the balance change it made. A share paid out of a
  /// profit gives that part back to your income. A profit with shares stays
  /// until they are removed.
  Future<void> deleteEntry(int id) {
    return _db.transaction(() async {
      final entry = await _db.investmentsDao.getEntry(id);
      if (entry == null) {
        throw ValidationException(tr('That line was not found.'));
      }
      if (entry.kind == InvestmentEntryKind.profit &&
          (await _db.investmentsDao.getSharesOf(id)).isNotEmpty) {
        throw ValidationException(
          tr('Remove the share paid from this profit first.'),
        );
      }
      if (entry.kind == InvestmentEntryKind.othersIn &&
          await _heldFor(entry.investmentId, entry.note) < entry.amount) {
        throw ValidationException(
          tr('Remove the money given back to them first.'),
        );
      }
      await _db.investmentsDao.deleteEntry(id);
      await _deleteTransaction(entry.transactionId);
      if (entry.kind == InvestmentEntryKind.profitShare) {
        await _giveBack(entry);
      }
    });
  }

  /// How much of [person]'s money investment [id] still holds.
  Future<int> _heldFor(int id, String person) async {
    final entries = await _db.investmentsDao.getEntries(id);
    return othersMoney([for (final e in entries) _toEntry(e)])
        .where((o) => personKey(o.person) == personKey(person))
        .fold<int>(0, (sum, o) => sum + o.held);
  }

  Future<void> _checkOthers(
    InvestmentItem item,
    InvestmentEntryKind kind, {
    required String person,
    required int amount,
  }) async {
    if (person.trim().isEmpty) {
      throw ValidationException(tr('Enter whose money it is.'));
    }
    if (kind == InvestmentEntryKind.othersIn) {
      if (amount > item.unmarked) {
        throw ValidationException(
          tr(
            'Only {amount} in this investment is not marked as someone '
            "else's. Record the money put in first.",
            {'amount': formatPoisha(item.unmarked)},
          ),
        );
      }
      return;
    }
    final held = await _heldFor(item.investment.id, person);
    if (amount > held) {
      throw ValidationException(
        tr('Only {amount} of their money is left to give back.', {
          'amount': formatPoisha(held),
        }),
      );
    }
  }

  /// Takes [amount] of [profit]'s income out of income: it stays in the
  /// account as a correction, whose id is returned. Null when the profit has
  /// no income on an account.
  Future<int?> _holdBack(InvestmentEntryRow profit, int amount) async {
    final income = await _transaction(profit.transactionId);
    if (income == null) return null;
    final categoryId = await _categoryFor(
      InvestmentEntryKind.takeBack,
      TransactionType.income,
    );
    if (amount < income.amount) {
      await _db.transactionsDao.updateTransaction(
        income.copyWith(amount: income.amount - amount),
      );
      return _db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          type: TransactionType.income,
          amount: amount,
          accountId: income.accountId,
          categoryId: Value(categoryId),
          date: income.date,
          note: Value(income.note),
          isAdjustment: const Value(true),
        ),
      );
    }
    // Nothing of it is yours: the income itself becomes the correction.
    await _db.transactionsDao.updateTransaction(
      income.copyWith(categoryId: Value(categoryId), isAdjustment: true),
    );
    await _db.investmentsDao.updateEntry(
      profit.copyWith(transactionId: const Value(null)),
    );
    return income.id;
  }

  /// Undoes [_holdBack] for a share that was deleted: its part is income again.
  Future<void> _giveBack(InvestmentEntryRow share) async {
    final held = await _transaction(share.heldTransactionId);
    final source = share.sourceEntryId;
    if (held == null || source == null) return;
    final profit = await _db.investmentsDao.getEntry(source);
    if (profit == null) return;
    final income = await _transaction(profit.transactionId);
    if (income != null) {
      await _db.transactionsDao.updateTransaction(
        income.copyWith(amount: income.amount + held.amount),
      );
      await _db.transactionsDao.deleteTransaction(held.id);
      return;
    }
    final categoryId = await _categoryFor(
      InvestmentEntryKind.profit,
      TransactionType.income,
    );
    await _db.transactionsDao.updateTransaction(
      held.copyWith(categoryId: Value(categoryId), isAdjustment: false),
    );
    await _db.investmentsDao.updateEntry(
      profit.copyWith(transactionId: Value(held.id)),
    );
  }

  Future<TransactionRow?> _transaction(int? id) async =>
      id == null ? null : await _db.transactionsDao.getById(id);

  Future<int> _categoryFor(InvestmentEntryKind kind, TransactionType type) {
    final isProfit = kind == InvestmentEntryKind.profit;
    return _db.categoriesDao.findOrCreateTopLevel(
      isProfit ? investmentProfitCategoryName : investmentCategoryName,
      type.categoryType!,
      icon: 'trending_up',
      color: isProfit ? 0xFF43A047 : 0xFF00897B,
    );
  }

  Future<int> _moveBalance({
    required int accountId,
    required InvestmentEntryKind kind,
    required int amount,
    required DateTime date,
    required String name,
  }) async {
    final isProfit = kind == InvestmentEntryKind.profit;
    // Money put in, a share paid and money handed back leave the account;
    // profit, money taken back and others' money arrive.
    final type = switch (kind) {
      InvestmentEntryKind.putIn ||
      InvestmentEntryKind.profitShare ||
      InvestmentEntryKind.othersBack => TransactionType.expense,
      InvestmentEntryKind.profit ||
      InvestmentEntryKind.takeBack ||
      InvestmentEntryKind.othersIn => TransactionType.income,
    };
    final categoryId = await _categoryFor(kind, type);
    return _db.transactionsDao.insertTransaction(
      TransactionsCompanion.insert(
        type: type,
        amount: amount,
        accountId: accountId,
        categoryId: Value(categoryId),
        date: date,
        note: Value(name),
        // Only profit is income. The rest moves money that is not earned or
        // spent.
        isAdjustment: Value(!isProfit),
      ),
    );
  }

  Future<void> _deleteTransaction(int? id) async {
    if (id != null) await _db.transactionsDao.deleteTransaction(id);
  }

  Future<InvestmentRow> _requireInvestment(int id) async {
    final row = await _db.investmentsDao.getInvestment(id);
    if (row == null) throw ValidationException(tr('Investment not found.'));
    return row;
  }

  Future<void> _requireUsableAccount(int? id) async {
    if (id == null) return;
    final account = await _db.accountsDao.getById(id);
    if (account == null) {
      throw ValidationException(tr('Account not found.'));
    }
    if (account.isArchived) {
      throw ValidationException(
        tr('The account "{name}" is archived.', {'name': account.name}),
      );
    }
  }

  String _validatedName(String raw) {
    final name = raw.trim();
    if (name.isEmpty) throw ValidationException(tr('Enter a name.'));
    if (name.length > maxNameLength) {
      throw ValidationException(
        tr('The name must be {max} characters or fewer.', {
          'max': maxNameLength,
        }),
      );
    }
    return name;
  }

  void _validateNote(String note) {
    if (note.trim().length > maxNoteLength) {
      throw ValidationException(
        tr('The note must be {max} characters or fewer.', {
          'max': maxNoteLength,
        }),
      );
    }
  }

  InvestmentItem _toItem(InvestmentRowWithSums row) => InvestmentItem(
    investment: Investment(
      id: row.investment.id,
      name: row.investment.name,
      note: row.investment.note,
      startedOn: row.investment.startedOn.toLocal(),
      isClosed: row.investment.isClosed,
      currentValue: row.investment.currentValue,
    ),
    putIn: row.putIn,
    profit: row.profit,
    takenBack: row.takenBack,
    shared: row.shared,
    othersIn: row.othersIn,
    othersBack: row.othersBack,
  );

  InvestmentEntry _toEntry(InvestmentEntryRow row) => InvestmentEntry(
    id: row.id,
    investmentId: row.investmentId,
    kind: row.kind,
    amount: row.amount,
    date: row.date.toLocal(),
    note: row.note,
    accountId: row.accountId,
    sourceEntryId: row.sourceEntryId,
  );
}
