import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_offer.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

/// What the offers of Home read and keep: the entries of the last days (never
/// the balance adjustments of loans and the like) and the "Not now" record.
class FeatureOfferData {
  const FeatureOfferData(this._db);

  final AppDatabase _db;

  /// The entries from [since] on, newest limit 3000, as much as an offer reads.
  Future<List<EntryHint>> hints(DateTime since) async {
    final rows =
        await (_db.select(_db.transactions)
              ..where(
                (t) =>
                    t.isAdjustment.equals(false) &
                    t.date.isBiggerOrEqualValue(since),
              )
              ..limit(3000))
            .get();
    return [
      for (final row in rows)
        EntryHint(
          date: row.date,
          amount: row.amount,
          categoryId: row.categoryId,
          note: row.note,
          isExpense: row.type == TransactionType.expense,
        ),
    ];
  }

  /// Puts the offer of [feature] away for now ("Not now").
  Future<void> dismiss(AppFeature feature, DateTime now) async {
    final saved = (await _db.settingsDao.getAll())[featureOffersKey];
    final next = OfferHistory.parse(saved).dismissed(feature, now);
    await _db.settingsDao.put(featureOffersKey, next.encode());
  }
}
