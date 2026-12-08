// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'category_images_dao.dart';

// ignore_for_file: type=lint
mixin _$CategoryImagesDaoMixin on DatabaseAccessor<AppDatabase> {
  $CategoryImagesTable get categoryImages => attachedDatabase.categoryImages;
  $CategoriesTable get categories => attachedDatabase.categories;
  CategoryImagesDaoManager get managers => CategoryImagesDaoManager(this);
}

class CategoryImagesDaoManager {
  final _$CategoryImagesDaoMixin _db;
  CategoryImagesDaoManager(this._db);
  $$CategoryImagesTableTableManager get categoryImages =>
      $$CategoryImagesTableTableManager(
        _db.attachedDatabase,
        _db.categoryImages,
      );
  $$CategoriesTableTableManager get categories =>
      $$CategoriesTableTableManager(_db.attachedDatabase, _db.categories);
}
