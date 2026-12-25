// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'receipt_photos_dao.dart';

// ignore_for_file: type=lint
mixin _$ReceiptPhotosDaoMixin on DatabaseAccessor<AppDatabase> {
  $ReceiptPhotosTable get receiptPhotos => attachedDatabase.receiptPhotos;
  $AccountsTable get accounts => attachedDatabase.accounts;
  $CategoriesTable get categories => attachedDatabase.categories;
  $TransactionsTable get transactions => attachedDatabase.transactions;
  ReceiptPhotosDaoManager get managers => ReceiptPhotosDaoManager(this);
}

class ReceiptPhotosDaoManager {
  final _$ReceiptPhotosDaoMixin _db;
  ReceiptPhotosDaoManager(this._db);
  $$ReceiptPhotosTableTableManager get receiptPhotos =>
      $$ReceiptPhotosTableTableManager(_db.attachedDatabase, _db.receiptPhotos);
  $$AccountsTableTableManager get accounts =>
      $$AccountsTableTableManager(_db.attachedDatabase, _db.accounts);
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
  $$TransactionsTableTableManager get transactions =>
      $$TransactionsTableTableManager(_db.attachedDatabase, _db.transactions);
}
