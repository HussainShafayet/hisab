import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';

/// Which features already have something in them. A feature with data stays on
/// in every mode (see the spec, Rule 1), so a bill that is due or a loan that
/// is owed is never put away by a mode.
///
/// Only features that keep data of their own are here. A tool with nothing to
/// keep (Insights, Add several, bulk edit) is never "in use".
class FeatureUsage {
  const FeatureUsage(this._db);

  final AppDatabase _db;

  /// The features that have data now.
  Future<Set<AppFeature>> inUse() async {
    final settings = await _db.settingsDao.getAll();
    final used = <AppFeature>{};
    Future<void> check(AppFeature feature, String exists) async {
      if (await _any(exists)) used.add(feature);
    }

    await check(AppFeature.loans, 'SELECT 1 FROM debts');
    await check(AppFeature.recurring, 'SELECT 1 FROM recurring_rules');
    await check(AppFeature.goals, 'SELECT 1 FROM savings_goals');
    await check(AppFeature.investments, 'SELECT 1 FROM investments');
    await check(AppFeature.trips, 'SELECT 1 FROM tags');
    await check(AppFeature.bazar, 'SELECT 1 FROM shopping_items');
    await check(AppFeature.metals, 'SELECT 1 FROM metal_holdings');
    await check(AppFeature.challenges, 'SELECT 1 FROM challenges');
    await check(AppFeature.csvImport, 'SELECT 1 FROM import_batches');
    await check(
      AppFeature.creditCards,
      "SELECT 1 FROM accounts WHERE type = 'creditCard' AND is_archived = 0",
    );
    await check(
      AppFeature.dollars,
      'SELECT 1 FROM transactions WHERE usd_amount IS NOT NULL '
      'UNION ALL SELECT 1 FROM accounts WHERE usd_limit IS NOT NULL',
    );
    await check(
      AppFeature.feelings,
      'SELECT 1 FROM transactions WHERE feeling IS NOT NULL',
    );

    // Things kept as settings: a zakat day or basis, the Google Form of the
    // bazar list, a budget that carries over, the daily reminder.
    if (settings.keys.any((key) => key.startsWith('zakat.'))) {
      used.add(AppFeature.zakat);
    }
    if ((settings[formLinkKey] ?? '').isNotEmpty) {
      used.add(AppFeature.bazarForm);
    }
    if (settings[PreferenceKeys.budgetRollover] == 'true') {
      used.add(AppFeature.budgetExtras);
    }
    if (settings[PreferenceKeys.dailyReminder] == 'true') {
      used.add(AppFeature.reminders);
    }
    return used;
  }

  /// Emits when something that [inUse] reads may have changed.
  Stream<void> changes() => _db.tableUpdates(
    TableUpdateQuery.onAllTables([
      _db.debts,
      _db.recurringRules,
      _db.savingsGoals,
      _db.investments,
      _db.tags,
      _db.shoppingItems,
      _db.metalHoldings,
      _db.challenges,
      _db.importBatches,
      _db.accounts,
      _db.transactions,
      _db.appSettings,
    ]),
  );

  Future<bool> _any(String select) async {
    final rows = await _db
        .customSelect('SELECT EXISTS($select) AS found')
        .get();
    return rows.single.read<int>('found') == 1;
  }
}
