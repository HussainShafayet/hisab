import 'package:drift/drift.dart';

/// The photo of the receipt of a transaction, one at most, made small (JPEG).
/// Kept in the database so a backup carries it. No foreign key: the photo of
/// a deleted transaction stays until the app starts again, so Undo brings it
/// back with the entry.
@DataClassName('ReceiptPhotoRow')
class ReceiptPhotos extends Table {
  IntColumn get transactionId => integer()();

  BlobColumn get bytes => blob()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {transactionId};
}
