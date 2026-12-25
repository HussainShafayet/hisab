import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/transactions/data/receipt_photos_table.dart';
import 'package:hishab/features/transactions/data/transactions_table.dart';

part 'receipt_photos_dao.g.dart';

@DriftAccessor(tables: [ReceiptPhotos, Transactions])
class ReceiptPhotosDao extends DatabaseAccessor<AppDatabase>
    with _$ReceiptPhotosDaoMixin {
  ReceiptPhotosDao(super.attachedDatabase);

  Future<Uint8List?> getBytes(int transactionId) async {
    final row = await (select(
      receiptPhotos,
    )..where((r) => r.transactionId.equals(transactionId))).getSingleOrNull();
    return row?.bytes;
  }

  /// Saves [bytes] as the receipt of the transaction, in place of the one it
  /// had. Null takes it off.
  Future<void> put(int transactionId, Uint8List? bytes) async {
    if (bytes == null) {
      await (delete(
        receiptPhotos,
      )..where((r) => r.transactionId.equals(transactionId))).go();
      return;
    }
    await into(receiptPhotos).insertOnConflictUpdate(
      ReceiptPhotosCompanion.insert(
        transactionId: Value(transactionId),
        bytes: bytes,
      ),
    );
  }

  /// The photos of the transactions that are there, for a backup.
  Future<List<ReceiptPhotoRow>> getAll() =>
      (select(receiptPhotos)
            ..where(
              (r) => existsQuery(
                select(transactions)
                  ..where((t) => t.id.equalsExp(r.transactionId)),
              ),
            )
            ..orderBy([(r) => OrderingTerm.asc(r.transactionId)]))
          .get();
}
