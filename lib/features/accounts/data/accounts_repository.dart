import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/account_mapper.dart';
import 'package:hishab/features/accounts/data/accounts_dao.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_balance.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/card_dollar_history.dart';
import 'package:hishab/features/accounts/domain/card_dollars.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// Everything the UI needs to know about accounts. Validates input, turns
/// database rows into domain models and keeps the rules in one place.
class AccountsRepository {
  AccountsRepository(this._db);

  final AppDatabase _db;

  static const maxNameLength = 60;

  /// Accounts with their current balance, oldest first. Emits again when an
  /// account or any transaction changes.
  Stream<List<AccountWithBalance>> watchAccounts({
    bool includeArchived = false,
  }) {
    return _db.accountsDao
        .watchAllWithFlows(includeArchived: includeArchived)
        .map((rows) => rows.map(_toAccountWithBalance).toList());
  }

  /// The dollars on each credit card that has any, by account id. "This
  /// month" is `start <= date < end`.
  Stream<Map<int, CardDollars>> watchCardDollars(DateTime start, DateTime end) {
    final expense = TransactionType.expense.name;
    final income = TransactionType.income.name;
    final transfer = TransactionType.transfer.name;
    // The type names come from our own enum, never from user input. A
    // transfer counts for the card it goes into, the rest for their account.
    // A matched card gets an empty row too, so it shows without any entry.
    return _db
        .customSelect(
          'SELECT agg.*, m.usd_matched_due AS matched_due, '
          'm.usd_matched_at AS matched_at, '
          '(SELECT t2.amount * 1.0 / t2.usd_amount '
          "FROM transactions t2 WHERE t2.type = '$expense' "
          'AND t2.account_id = agg.card_id AND t2.usd_amount IS NOT NULL '
          'ORDER BY t2.date DESC, t2.id DESC LIMIT 1) AS last_rate '
          'FROM (SELECT e.card_id AS card_id, '
          "SUM(CASE WHEN e.type = '$expense' THEN e.usd_amount ELSE 0 END) "
          'AS spent, '
          "SUM(CASE WHEN e.type = '$income' THEN e.usd_amount ELSE 0 END) "
          'AS refunded, '
          "SUM(CASE WHEN e.type = '$transfer' THEN e.usd_amount ELSE 0 END) "
          'AS settled, '
          "SUM(CASE WHEN e.type = '$expense' AND e.date >= ? AND e.date < ? "
          'THEN e.usd_amount ELSE 0 END) AS month_spent, '
          'SUM(CASE WHEN c.usd_matched_at IS NULL '
          'OR e.date <= c.usd_matched_at THEN 0 '
          "WHEN e.type = '$expense' THEN e.usd_amount "
          'ELSE -e.usd_amount END) AS since_match '
          'FROM (SELECT '
          "CASE WHEN type = '$transfer' THEN to_account_id ELSE account_id END "
          'AS card_id, type, usd_amount, date '
          'FROM transactions WHERE usd_amount IS NOT NULL '
          "UNION ALL SELECT id, '', 0, 0 FROM accounts "
          'WHERE usd_matched_at IS NOT NULL) e '
          'JOIN accounts c ON c.id = e.card_id '
          'GROUP BY e.card_id) agg '
          'JOIN accounts m ON m.id = agg.card_id',
          variables: [Variable.withDateTime(start), Variable.withDateTime(end)],
          readsFrom: {_db.transactions, _db.accounts},
        )
        .watch()
        .map(
          (rows) => {
            for (final row in rows)
              row.read<int>('card_id'): CardDollars(
                spent: row.read<int>('spent'),
                refunded: row.read<int>('refunded'),
                settled: row.read<int>('settled'),
                spentThisMonth: row.read<int>('month_spent'),
                lastRate: row.readNullable<double>('last_rate'),
                match: switch ((
                  row.readNullable<int>('matched_due'),
                  row.readNullable<DateTime>('matched_at'),
                )) {
                  (final due?, final at?) => (due: due, at: at),
                  _ => null,
                },
                sinceMatch: row.read<int>('since_match'),
              ),
          },
        );
  }

  /// Takes [due] US cents as the dollars owed on a card at [at], the figure the
  /// bank shows: entries dated up to then are part of it and later ones are
  /// added to it. Only for a card whose dollars a bill payment clears.
  Future<void> matchCardDollars(
    int cardId, {
    required int due,
    required DateTime at,
  }) async {
    if (due < 0) {
      throw ValidationException(tr('The dollar due cannot be below zero.'));
    }
    final card = await _db.accountsDao.getById(cardId);
    if (card == null) throw ValidationException(tr('Account not found.'));
    if (!_billClearsDollars(card.type, card.usdLimit, card.usdReset)) {
      throw ValidationException(
        tr(
          'Only a card whose dollars a bill clears can be matched with the bank.',
        ),
      );
    }
    await _db.accountsDao.updateAccount(
      card.copyWith(usdMatchedDue: Value(due), usdMatchedAt: Value(at)),
    );
  }

  /// Goes back to counting a card's dollars due from its entries alone.
  Future<void> removeCardDollarMatch(int cardId) async {
    final card = await _db.accountsDao.getById(cardId);
    if (card == null) throw ValidationException(tr('Account not found.'));
    await _db.accountsDao.updateAccount(
      card.copyWith(
        usdMatchedDue: const Value(null),
        usdMatchedAt: const Value(null),
      ),
    );
  }

  /// A credit card whose dollars come back when the bill is paid, not one with
  /// an allowance.
  static bool _billClearsDollars(
    AccountType type,
    int? usdLimit,
    DollarReset? usdReset,
  ) =>
      type == AccountType.creditCard &&
      (usdLimit == null || usdReset == null || usdReset == DollarReset.bill);

  /// Every entry with dollars on a credit card, oldest first: what was spent
  /// with it, refunded to it and cleared by payments into it. Shown on the
  /// card's page, to see where its dollars went.
  Stream<List<CardDollarEntry>> watchCardDollarHistory(int cardId) {
    final expense = TransactionType.expense.name;
    final income = TransactionType.income.name;
    final transfer = TransactionType.transfer.name;
    return _db
        .customSelect(
          'SELECT id, type, amount, usd_amount, date FROM transactions '
          'WHERE usd_amount IS NOT NULL AND ('
          "(type IN ('$expense', '$income') AND account_id = ?1) OR "
          "(type = '$transfer' AND to_account_id = ?1)) "
          'ORDER BY date ASC, id ASC',
          variables: [Variable.withInt(cardId)],
          readsFrom: {_db.transactions},
        )
        .watch()
        .map(
          (rows) => [
            for (final row in rows)
              CardDollarEntry(
                id: row.read<int>('id'),
                date: row.read<DateTime>('date'),
                kind: switch (row.read<String>('type')) {
                  final t when t == income => CardDollarKind.refunded,
                  final t when t == transfer => CardDollarKind.paid,
                  _ => CardDollarKind.spent,
                },
                cents: row.read<int>('usd_amount'),
                poisha: row.read<int>('amount'),
              ),
          ],
        );
  }

  /// The dollar expenses and refunds of each account, by account id, for the
  /// dollar allowances (see `dollarAllowanceOf`). Dollars on a transfer belong
  /// to a credit line, not an allowance, so they are left out.
  Stream<Map<int, List<DollarEntry>>> watchDollarEntries() {
    final expense = TransactionType.expense.name;
    final income = TransactionType.income.name;
    return _db
        .customSelect(
          'SELECT account_id, type, usd_amount, date FROM transactions '
          "WHERE usd_amount IS NOT NULL AND type IN ('$expense', '$income')",
          readsFrom: {_db.transactions},
        )
        .watch()
        .map((rows) {
          final byAccount = <int, List<DollarEntry>>{};
          for (final row in rows) {
            byAccount
                .putIfAbsent(row.read<int>('account_id'), () => [])
                .add(
                  DollarEntry(
                    date: row.read<DateTime>('date'),
                    cents: row.read<int>('usd_amount'),
                    isRefund: row.read<String>('type') == income,
                  ),
                );
          }
          return byAccount;
        });
  }

  /// The balance of all accounts that count in the total: active ones that
  /// are not left out with "include in total". See [calculateTotalBalance].
  Future<int> totalBalance() async {
    final rows = await _db.accountsDao.getAllWithFlows(includeArchived: true);
    return calculateTotalBalance(rows.map(_toAccountWithBalance));
  }

  /// A one-off read of the accounts, without balances.
  Future<List<Account>> getAccounts({bool includeArchived = false}) async {
    final rows = await _db.accountsDao.getAll(includeArchived: includeArchived);
    return [for (final row in rows) row.toDomain()];
  }

  Future<Account?> getAccount(int id) async {
    final row = await _db.accountsDao.getById(id);
    return row?.toDomain();
  }

  /// Returns the new account's id.
  Future<int> createAccount({
    required String name,
    required AccountType type,
    int openingBalance = 0,
    bool includeInTotal = true,
    int? creditLimit,
    int? usdLimit,
    DollarReset? usdReset,
    DateTime? usdCycleStart,
    int? usdUsedBefore,
    int? billDueDay,
  }) async {
    final cleanName = await _validatedName(name);
    final card = _validatedCard(
      type,
      creditLimit,
      usdLimit,
      billDueDay,
      usdReset: usdReset,
      usdCycleStart: usdCycleStart,
      usdUsedBefore: usdUsedBefore,
    );
    return _db.accountsDao.insertAccount(
      AccountsCompanion.insert(
        name: cleanName,
        type: type,
        openingBalance: Value(openingBalance),
        includeInTotal: Value(includeInTotal),
        creditLimit: Value(card.limit),
        usdLimit: Value(card.usdLimit),
        usdReset: Value(card.usdReset),
        usdCycleStart: Value(card.usdCycleStart),
        usdUsedBefore: Value(card.usdUsedBefore),
        billDueDay: Value(card.dueDay),
      ),
    );
  }

  Future<void> updateAccount(
    int id, {
    required String name,
    required AccountType type,
    required int openingBalance,
    required bool includeInTotal,
    int? creditLimit,
    int? usdLimit,
    DollarReset? usdReset,
    DateTime? usdCycleStart,
    int? usdUsedBefore,
    int? billDueDay,
  }) async {
    final current = await _requireRow(id);
    final cleanName = await _validatedName(name, excludeId: id);
    final card = _validatedCard(
      type,
      creditLimit,
      usdLimit,
      billDueDay,
      usdReset: usdReset,
      usdCycleStart: usdCycleStart,
      usdUsedBefore: usdUsedBefore,
    );
    await _db.accountsDao.updateAccount(
      current.copyWith(
        name: cleanName,
        type: type,
        openingBalance: openingBalance,
        includeInTotal: includeInTotal,
        creditLimit: Value(card.limit),
        usdLimit: Value(card.usdLimit),
        usdReset: Value(card.usdReset),
        usdCycleStart: Value(card.usdCycleStart),
        usdUsedBefore: Value(card.usdUsedBefore),
        billDueDay: Value(card.dueDay),
        usdMatchedDue: _billClearsDollars(type, card.usdLimit, card.usdReset)
            ? const Value.absent()
            : const Value(null),
        usdMatchedAt: _billClearsDollars(type, card.usdLimit, card.usdReset)
            ? const Value.absent()
            : const Value(null),
      ),
    );
  }

  /// The accounts that have an entry, as either end of it.
  Future<Set<int>> idsWithEntries() async {
    final rows = await _db
        .customSelect(
          'SELECT account_id AS id FROM transactions UNION '
          'SELECT to_account_id FROM transactions '
          'WHERE to_account_id IS NOT NULL',
        )
        .get();
    return {for (final row in rows) row.read<int>('id')};
  }

  /// Sets what accounts held before their first entry ([amounts] by id, in
  /// poisha), all or none. Only for accounts without entries, and not for a
  /// credit card: changing the start of an account in use would hide what is
  /// wrong in it.
  Future<void> setOpeningBalances(Map<int, int> amounts) {
    return _db.transaction(() async {
      final used = await idsWithEntries();
      for (final entry in amounts.entries) {
        final current = await _requireRow(entry.key);
        if (used.contains(entry.key) ||
            current.type == AccountType.creditCard) {
          throw ValidationException(
            tr('"{name}" cannot be set here.', {'name': current.name}),
          );
        }
        await _db.accountsDao.updateAccount(
          current.copyWith(openingBalance: entry.value),
        );
      }
      await _db.settingsDao.put(walletsSetKey, 'true');
    });
  }

  /// What to save of a card: a credit card has a taka limit and a bill day; a
  /// debit or credit card has a dollar limit, and how it starts again. They
  /// must make sense. Another kind saves none of it.
  ({
    int? limit,
    int? usdLimit,
    DollarReset? usdReset,
    DateTime? usdCycleStart,
    int? usdUsedBefore,
    int? dueDay,
  })
  _validatedCard(
    AccountType type,
    int? creditLimit,
    int? usdLimit,
    int? billDueDay, {
    DollarReset? usdReset,
    DateTime? usdCycleStart,
    int? usdUsedBefore,
  }) {
    const none = (
      limit: null,
      usdLimit: null,
      usdReset: null,
      usdCycleStart: null,
      usdUsedBefore: null,
      dueDay: null,
    );
    final credit = type == AccountType.creditCard;
    if (!credit && type != AccountType.card) return none;
    if (credit) {
      if (creditLimit != null && creditLimit <= 0) {
        throw ValidationException(tr('The credit limit must be above zero.'));
      }
      if (billDueDay != null && (billDueDay < 1 || billDueDay > 31)) {
        throw ValidationException(tr('The bill day must be from 1 to 31.'));
      }
    }
    if (usdLimit == null) {
      return (
        limit: credit ? creditLimit : null,
        usdLimit: null,
        usdReset: null,
        usdCycleStart: null,
        usdUsedBefore: null,
        dueDay: credit ? billDueDay : null,
      );
    }
    if (usdLimit <= 0) {
      throw ValidationException(
        credit
            ? tr('The dollar limit must be above zero.')
            : tr('The dollar allowance must be above zero.'),
      );
    }
    // A card with a dollar limit and no choice starts again as before: a credit
    // card when its bill is paid, a debit card never.
    final reset = usdReset ?? (credit ? DollarReset.bill : DollarReset.never);
    if (reset == DollarReset.bill && !credit) {
      throw ValidationException(
        tr('Only a credit card can start again when its bill is paid.'),
      );
    }
    if (reset.hasPeriod && usdCycleStart == null) {
      throw ValidationException(tr('Choose the day the card was endorsed.'));
    }
    if (usdUsedBefore != null && usdUsedBefore < 0) {
      throw ValidationException(
        tr('The dollars already used cannot be below zero.'),
      );
    }
    return (
      limit: credit ? creditLimit : null,
      usdLimit: usdLimit,
      usdReset: reset,
      usdCycleStart: reset.hasPeriod ? usdCycleStart : null,
      usdUsedBefore: reset == DollarReset.bill ? null : usdUsedBefore,
      dueDay: credit ? billDueDay : null,
    );
  }

  /// Hides the account from lists. Its transactions are untouched.
  Future<void> archiveAccount(int id) async {
    await _requireRow(id);
    await _db.accountsDao.setArchived(id, archived: true);
  }

  Future<void> restoreAccount(int id) async {
    await _requireRow(id);
    await _db.accountsDao.setArchived(id, archived: false);
  }

  /// Records an income or expense transaction so the account's balance becomes
  /// [targetBalance]. Returns what was recorded, or null if the balance
  /// already matched.
  Future<BalanceAdjustment?> adjustBalance(
    int accountId, {
    required int targetBalance,
  }) {
    return _db.transaction(() async {
      final row = await _db.accountsDao.getWithFlows(accountId);
      if (row == null) throw ValidationException(tr('Account not found.'));

      final adjustment = calculateBalanceAdjustment(
        current: _balanceOf(row),
        target: targetBalance,
      );
      if (adjustment == null) return null;

      final categoryId = await _balanceAdjustmentCategoryId(
        adjustment.type == TransactionType.income
            ? CategoryType.income
            : CategoryType.expense,
      );
      await _db.transactionsDao.insertTransaction(
        TransactionsCompanion.insert(
          type: adjustment.type,
          amount: adjustment.amount,
          accountId: accountId,
          categoryId: Value(categoryId),
          date: DateTime.now(),
          note: const Value(balanceAdjustmentNote),
          isAdjustment: const Value(true),
        ),
      );
      return adjustment;
    });
  }

  Future<int> _balanceAdjustmentCategoryId(CategoryType type) => _db
      .categoriesDao
      .findOrCreateTopLevel(balanceAdjustmentCategoryName, type, icon: 'tune');

  Future<AccountRow> _requireRow(int id) async {
    final row = await _db.accountsDao.getById(id);
    if (row == null) throw ValidationException(tr('Account not found.'));
    return row;
  }

  /// Trims [raw] and checks it is a usable, unused name.
  Future<String> _validatedName(String raw, {int? excludeId}) async {
    final name = raw.trim();
    if (name.isEmpty) throw ValidationException(tr('Name is required.'));
    if (name.length > maxNameLength) {
      throw ValidationException(
        tr('Name must be {max} characters or fewer.', {'max': maxNameLength}),
      );
    }
    final all = await _db.accountsDao.getAll(includeArchived: true);
    for (final other in all) {
      if (other.id != excludeId &&
          other.name.toLowerCase() == name.toLowerCase()) {
        throw ValidationException(
          other.isArchived
              ? tr(
                  'An archived account named "{name}" exists. '
                  'Restore it instead.',
                  {'name': other.name},
                )
              : tr('An account named "{name}" already exists.', {
                  'name': other.name,
                }),
        );
      }
    }
    return name;
  }

  int _balanceOf(AccountWithFlows row) => calculateAccountBalance(
    openingBalance: row.account.openingBalance,
    flows: row.flows,
  );

  AccountWithBalance _toAccountWithBalance(AccountWithFlows row) =>
      AccountWithBalance(
        account: row.account.toDomain(),
        balance: _balanceOf(row),
      );
}
