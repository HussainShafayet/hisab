import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/categories/data/categories_repository.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

const _bangla = ValueKey('category-bangla-name');

Future<void> openCategories(
  WidgetTester tester,
  AppDatabase db,
  AppLanguage language,
) async {
  final preferences = AppPreferences(language: language);
  await tester.runAsync(() => initializeDateFormatting('bn'));
  await SettingsRepository(db).save(preferences);
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [initialPreferencesProvider.overrideWithValue(preferences)],
  );
  final bangla = language == AppLanguage.bangla;
  await tester.tap(find.text(bangla ? 'আরও' : 'More'));
  await tester.pumpAndSettle();
  await tapMoreRow(tester, bangla ? 'ক্যাটাগরি' : 'Categories');
}

Future<void> save(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.byType(FilledButton).last);
  await tester.pumpAndSettle();
}

Future<Map<String, String>> saved(AppDatabase db) =>
    CategoriesRepository(db).getBanglaNames();

void main() {
  testWithDatabase('asks for a Bangla name only when the app has none', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await openCategories(tester, db, AppLanguage.english);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final name = find.byType(TextFormField).first;

    expect(find.byKey(_bangla), findsNothing);
    for (final (text, asks) in [
      ('Forgot to budget', true),
      ('street food', false),
      ('ভুলে গেছি', false),
    ]) {
      await tester.enterText(name, text);
      await tester.pump();
      expect(find.byKey(_bangla), asks ? findsOneWidget : findsNothing);
    }
  });

  testWithDatabase('the icon search stays when the field comes and goes', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await openCategories(tester, db, AppLanguage.english);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('icon-search')), 'mosq');
    await tester.pump();
    for (final name in ['Forgot to budget', 'Food']) {
      await tester.enterText(find.byType(TextFormField).first, name);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('icon-mosque')), findsOneWidget);
      expect(find.byKey(const ValueKey('icon-restaurant')), findsNothing);
    }
  });

  testWithDatabase('a new category is listed by its Bangla name', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await openCategories(tester, db, AppLanguage.bangla);
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'Forgot to budget',
    );
    await tester.pump();
    await tester.enterText(find.byKey(_bangla), 'বাজেট ভুলে গেছি');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('preview-name'))).data,
      'বাজেট ভুলে গেছি',
    );
    await save(tester);

    expect(find.text('বাজেট ভুলে গেছি'), findsOneWidget);
    expect(find.text('Forgot to budget'), findsNothing);
    final row = (await db.categoriesDao.getAll()).single;
    expect(row.name, 'Forgot to budget');
  });

  testWithDatabase('the edit form has both names; a rename takes it along', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await insertTestCategory(db, name: 'My shop');
    await db.settingsDao.put(ownBanglaNamesKey, '{"my shop": "আমার দোকান"}');
    await openCategories(tester, db, AppLanguage.bangla);

    await tester.tap(find.text('আমার দোকান'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'My shop'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'আমার দোকান'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'My store');
    await save(tester);
    expect(await saved(db), {'my store': 'আমার দোকান'});
    expect(find.text('আমার দোকান'), findsOneWidget);

    // Emptied, the name shows as it was typed.
    await tester.tap(find.text('আমার দোকান'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(_bangla), '');
    await save(tester);
    expect(await saved(db), isEmpty);
    expect(find.text('My store'), findsOneWidget);
  });

  testWithDatabase('a restored backup brings the names to the open screen', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await insertTestCategory(db, name: 'My shop');
    await db.settingsDao.put(ownBanglaNamesKey, '{"my shop": "আমার দোকান"}');
    await SettingsRepository(db)
        .save(const AppPreferences(language: AppLanguage.bangla));
    final backups = BackupRepository(db);
    final text = (await backups.buildBackup(testNow)).encode();
    await db.settingsDao.put(ownBanglaNamesKey, null);

    await openCategories(tester, db, AppLanguage.bangla);
    expect(find.text('My shop'), findsOneWidget);
    await backups.restore(BackupData.decode(text));
    await tester.pumpAndSettle();
    expect(find.text('আমার দোকান'), findsOneWidget);
  });
}
