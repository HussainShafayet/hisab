import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';
import 'package:hishab/features/whats_new/data/seen_version.dart';
import 'package:hishab/features/whats_new/domain/releases.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

final _card = find.byKey(const ValueKey('whats-new-card'));
final _release = find.byKey(const ValueKey('release-$appVersion'));

Future<String?> seen(AppDatabase db) async =>
    (await db.settingsDao.getAll())[seenVersionKey];

Future<void> addOne(AppDatabase db) async {
  final b = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.expense,
    amount: 100,
    accountId: b.cash,
    categoryId: b.food,
    date: DateTime(2026, 10, 10),
  );
}

void main() {
  test('the newest notes are those of this version', () {
    expect(releases().first.version, appVersion);
    expect(releases().first.news, isNotEmpty);
    expect(isDeviceSetting(seenVersionKey), isTrue);
  });

  testWithDatabase('a new install has nothing to catch up on', (
    tester,
    db,
  ) async {
    await noteInstalledVersion(db);

    expect(await seen(db), appVersion);
    await pumpAppWithDatabase(tester, db);
    expect(_card, findsNothing);
  });

  testWithDatabase('an update shows the card, and opening it ends that', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await addOne(db);
    await noteInstalledVersion(db);
    await pumpAppWithDatabase(tester, db);

    expect(find.text('New in $appVersion'), findsOneWidget);
    await tester.tap(_card);
    await tester.pumpAndSettle();
    expect(_release, findsOneWidget);
    expect(await seen(db), appVersion);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(_card, findsNothing);
  });

  testWithDatabase('the cross puts the card away', (tester, db) async {
    useTallScreen(tester);
    await db.settingsDao.put(seenVersionKey, '1.0.0');
    await pumpAppWithDatabase(tester, db);

    await tester.tap(find.byKey(const ValueKey('whats-new-dismiss')));
    await tester.pumpAndSettle();

    expect(_card, findsNothing);
    expect(await seen(db), appVersion);
  });

  testWithDatabase('About opens the list', (tester, db) async {
    useTallScreen(tester);
    await pumpAppWithDatabase(tester, db);
    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'about');

    await tester.tap(find.byKey(const ValueKey('whats-new')));
    await tester.pumpAndSettle();

    expect(_release, findsOneWidget);
  });
}
