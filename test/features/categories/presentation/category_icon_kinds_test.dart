import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/categories/data/categories_repository.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';
import 'package:hishab/features/categories/presentation/icon_photo.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

// A 1x1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

Future<void> openAddForm(WidgetTester tester) async {
  await openFromMore(tester, 'Categories');
  await tester.tap(find.byType(FloatingActionButton));
  await tester.pumpAndSettle();
  await tester.enterText(find.widgetWithText(TextFormField, 'Name'), 'Mine');
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> save(WidgetTester tester) async {
  await tester.ensureVisible(find.widgetWithText(FilledButton, 'Add category'));
  await tester.tap(find.widgetWithText(FilledButton, 'Add category'));
  await tester.pumpAndSettle();
}

void main() {
  group('icon keys', () {
    test('an emoji key and a photo key are told apart', () {
      expect(emojiOfIcon(emojiIconKey('🍚')), '🍚');
      expect(imageOfIcon(imageIconKey(7)), 7);
      expect(emojiOfIcon('restaurant'), isNull);
      expect(imageOfIcon('restaurant'), isNull);
      expect(emojiOfIcon('emoji:'), isNull);
      expect(imageOfIcon('image:x'), isNull);
    });

    test('there are over 200 icons, none the same', () {
      expect(categoryIcons.length, greaterThan(200));
      expect(categoryIcons.values.toSet(), hasLength(categoryIcons.length));
    });
  });

  group('photos', () {
    test('one no category uses goes when a category is saved', () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repo = CategoriesRepository(db);
      final used = await repo.saveIconPhoto(png);
      final dropped = await repo.saveIconPhoto(png);

      await repo.createCategory(
        name: 'Cat',
        type: CategoryType.expense,
        icon: imageIconKey(used),
        color: defaultCategoryColor,
      );

      expect(await repo.iconPhoto(used), png);
      expect(await repo.iconPhoto(dropped), isNull);
    });

    test('a backup keeps them', () async {
      final db = createTestDatabase();
      addTearDown(db.close);
      final repo = CategoriesRepository(db);
      final id = await repo.saveIconPhoto(png);
      await repo.createCategory(
        name: 'Cat',
        type: CategoryType.expense,
        icon: imageIconKey(id),
        color: defaultCategoryColor,
      );
      final backup = await BackupRepository(db).buildBackup(DateTime(2026, 12));
      final other = createTestDatabase();
      addTearDown(other.close);

      await BackupRepository(other).restore(BackupData.decode(backup.encode()));

      expect(await CategoriesRepository(other).iconPhoto(id), png);
    });
  });

  group('the icon picker', () {
    testWithDatabase('finds an icon by its name', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await tester.enterText(find.byKey(const ValueKey('icon-search')), 'mosq');
      await tester.pump();

      expect(find.byKey(const ValueKey('icon-mosque')), findsOneWidget);
      expect(find.byKey(const ValueKey('icon-restaurant')), findsNothing);

      await tester.enterText(find.byKey(const ValueKey('icon-search')), 'zzz');
      await tester.pump();
      expect(find.text('No icon has that name.'), findsOneWidget);
    });

    testWithDatabase('saves an emoji, picked or typed', (tester, db) async {
      useTallScreen(tester);
      await pumpAppWithDatabase(tester, db);
      await openAddForm(tester);

      await tapKey(tester, 'icon-tab-emoji');
      await tapKey(tester, 'emoji-🍚');
      await tester.enterText(find.byKey(const ValueKey('emoji-input')), '🐄');
      await tester.pump();
      await save(tester);

      final made = (await db.categoriesDao.getAll()).single;
      expect(made.icon, 'emoji:🐄');
      expect(find.text('🐄'), findsWidgets);
    });

    testWithDatabase('saves a photo from the phone', (tester, db) async {
      useTallScreen(tester);
      final gateway = FakeFileGateway(
        picked: PickedFile(name: 'cow.jpg', bytes: Uint8List.fromList([1, 2])),
      );
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [
          fileGatewayProvider.overrideWithValue(gateway),
          iconPhotoShrinkerProvider.overrideWithValue((_) async => png),
        ],
      );
      await openAddForm(tester);

      await tapKey(tester, 'icon-tab-photo');
      await tapKey(tester, 'pick-photo');
      await save(tester);

      expect(gateway.pickRequests.single, contains('jpg'));
      final made = (await db.categoriesDao.getAll()).single;
      final id = imageOfIcon(made.icon);
      expect(id, isNotNull);
      expect(await CategoriesRepository(db).iconPhoto(id!), png);
    });

    testWithDatabase('refuses a photo over 10 MB, without reading it', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final gateway = FakeFileGateway(
        picked: PickedFile(
          name: 'huge.jpg',
          bytes: Uint8List(iconPhotoMaxBytes + 1),
        ),
      );
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [
          fileGatewayProvider.overrideWithValue(gateway),
          iconPhotoShrinkerProvider.overrideWithValue((_) async => png),
        ],
      );
      await openAddForm(tester);

      await tapKey(tester, 'icon-tab-photo');
      await tapKey(tester, 'pick-photo');

      expect(
        find.text('That photo is too big. Choose one under 10 MB.'),
        findsOneWidget,
      );
      expect(await db.categoryImagesDao.getAll(), isEmpty);
    });

    testWithDatabase('says so when a photo cannot be read', (tester, db) async {
      useTallScreen(tester);
      final gateway = FakeFileGateway(
        picked: PickedFile(name: 'x.jpg', bytes: Uint8List.fromList([1])),
      );
      await pumpAppWithDatabase(
        tester,
        db,
        overrides: [
          fileGatewayProvider.overrideWithValue(gateway),
          iconPhotoShrinkerProvider.overrideWithValue((_) async => null),
        ],
      );
      await openAddForm(tester);

      await tapKey(tester, 'icon-tab-photo');
      await tapKey(tester, 'pick-photo');

      expect(find.byKey(const ValueKey('photo-error')), findsOneWidget);
    });
  });
}
