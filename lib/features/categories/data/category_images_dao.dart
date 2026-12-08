import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/categories/data/categories_table.dart';
import 'package:hishab/features/categories/data/category_images_table.dart';

part 'category_images_dao.g.dart';

@DriftAccessor(tables: [CategoryImages, Categories])
class CategoryImagesDao extends DatabaseAccessor<AppDatabase>
    with _$CategoryImagesDaoMixin {
  CategoryImagesDao(super.attachedDatabase);

  Future<int> insertImage(Uint8List bytes) =>
      into(categoryImages).insert(CategoryImagesCompanion.insert(bytes: bytes));

  Future<Uint8List?> getBytes(int id) async {
    final row = await (select(
      categoryImages,
    )..where((i) => i.id.equals(id))).getSingleOrNull();
    return row?.bytes;
  }

  Future<List<CategoryImageRow>> getAll() =>
      (select(categoryImages)..orderBy([(i) => OrderingTerm.asc(i.id)])).get();

  /// Removes the photos no category uses any more (one chosen and then
  /// changed, or a form left without saving). Returns how many went.
  Future<int> deleteUnused() async {
    final icons = await (selectOnly(
      categories,
    )..addColumns([categories.icon])).map((r) => r.read(categories.icon)).get();
    final used = <int>{
      for (final icon in icons)
        if (icon != null && icon.startsWith('image:'))
          ?int.tryParse(icon.substring(6)),
    };
    return (delete(categoryImages)..where((i) => i.id.isNotIn(used))).go();
  }
}
