import 'package:drift/drift.dart';

/// Photos the person chose from the phone as category icons, made small
/// (PNG, at most 128 pixels a side). A category's icon key `image:<id>`
/// points here. Kept in the database so a backup carries them.
@DataClassName('CategoryImageRow')
class CategoryImages extends Table {
  IntColumn get id => integer().autoIncrement()();

  BlobColumn get bytes => blob()();

  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
}
