import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_balance.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';

/// The checks of what accounts really hold, kept in the app settings (so a
/// backup holds them).
class BalanceAuditRepository {
  BalanceAuditRepository(this._db) : _accounts = AccountsRepository(_db);

  final AppDatabase _db;
  final AccountsRepository _accounts;

  /// The checks of [accountId], newest first.
  Stream<List<BalanceAudit>> watch(int accountId) => _db.settingsDao
      .watchAll()
      .map((saved) => parseAudits(saved[balanceAuditKey(accountId)]));

  Future<List<BalanceAudit>> getAll(int accountId) async =>
      parseAudits((await _db.settingsDao.getAll())[balanceAuditKey(accountId)]);

  /// When any account was last checked, or null for never.
  Future<DateTime?> lastCheck() async {
    DateTime? latest;
    for (final entry in (await _db.settingsDao.getAll()).entries) {
      if (!entry.key.startsWith(balanceAuditPrefix)) {
        continue;
      }
      final at = parseAudits(entry.value).firstOrNull?.at;
      if (at != null && (latest == null || at.isAfter(latest))) latest = at;
    }
    return latest;
  }

  /// Keeps a check of [accountId]: [counted] against what is written now. With
  /// [adjust] a difference is written as a correction first, in one step.
  Future<BalanceAudit> check(
    int accountId, {
    required int counted,
    required DateTime at,
    bool adjust = false,
  }) {
    return _db.transaction(() async {
      final row = await _db.accountsDao.getWithFlows(accountId);
      if (row == null) throw ValidationException(tr('Account not found.'));
      final expected = calculateAccountBalance(
        openingBalance: row.account.openingBalance,
        flows: row.flows,
      );
      final correct = adjust && counted != expected;
      if (correct) {
        await _accounts.adjustBalance(accountId, targetBalance: counted);
      }
      final audit = BalanceAudit(
        at: at,
        counted: counted,
        expected: expected,
        adjusted: correct,
      );
      await _db.settingsDao.put(
        balanceAuditKey(accountId),
        encodeAudits([audit, ...await getAll(accountId)]),
      );
      return audit;
    });
  }
}
