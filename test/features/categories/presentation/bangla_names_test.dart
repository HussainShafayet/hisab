import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../../../helpers/pump_app.dart';

Future<void> pumpInBangla(WidgetTester tester, AppDatabase db) async {
  const bangla = AppPreferences(language: AppLanguage.bangla);
  await tester.runAsync(() => initializeDateFormatting('bn'));
  await SettingsRepository(db).save(bangla);
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [initialPreferencesProvider.overrideWithValue(bangla)],
  );
}

Future<Set<String>> names(AppDatabase db) async => {
  for (final row in await db.select(db.categories).get()) row.name,
};

void main() {
  testWithDatabase('the categories of the app are in Bangla, and saving one '
      'keeps its name', (tester, db) async {
    useTallScreen(tester);
    await pumpInBangla(tester, db);
    await tester.tap(find.text('আরও'));
    await tester.pumpAndSettle();
    await tapMoreRow(tester, 'ক্যাটাগরি');
    expect(find.text('খাবার'), findsWidgets);
    expect(find.text('Food'), findsNothing);

    await tester.tap(find.text('খাবার').first);
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextFormField, 'খাবার');
    expect(field, findsOneWidget);
    final before = await names(db);
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect(await names(db), before);
    expect(find.text('খাবার'), findsWidgets);
  }, seedDefaults: true);

  testWithDatabase('a second one with the Bangla name is refused', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await pumpInBangla(tester, db);
    await tester.tap(find.text('আরও'));
    await tester.pumpAndSettle();
    await tapMoreRow(tester, 'ক্যাটাগরি');
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final before = (await db.select(db.categories).get()).length;
    await tester.enterText(find.byType(TextFormField).first, 'খাবার');
    await tester.pump();
    await tester.tap(find.byType(FilledButton).last);
    await tester.pumpAndSettle();
    expect((await db.select(db.categories).get()).length, before);
  }, seedDefaults: true);
}
