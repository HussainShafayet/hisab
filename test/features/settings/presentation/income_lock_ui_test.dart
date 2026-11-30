import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/lock/data/lock_gateway.dart';
import 'package:hishab/features/settings/data/settings_repository.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fake_lock_gateway.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

final _dots = find.byKey(const ValueKey('hidden-income'));
final _masked = find.byKey(const ValueKey('masked-amount'));
final _eye = find.byKey(const ValueKey('show-amount'));
final _lockSwitch = find.byKey(const ValueKey('income-lock'));
final _hideSwitch = find.byKey(const ValueKey('hide-income'));

Future<void> pumpWithIncome(
  WidgetTester tester,
  AppDatabase db,
  FakeLockGateway lock, {
  bool locked = true,
}) async {
  useTallScreen(tester);
  final b = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.income,
    amount: 5000000,
    accountId: b.cash,
    categoryId: b.salary,
    date: DateTime(2026, 10, 10),
  );
  await db.settingsDao.put(PreferenceKeys.hideIncome, 'true');
  if (locked) await db.settingsDao.put(PreferenceKeys.incomeLock, 'true');
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [lockGatewayProvider.overrideWithValue(lock)],
  );
}

Future<AppPreferences> saved(AppDatabase db) => SettingsRepository(db).load();

void main() {
  test('the lock covers income by itself and stays on this phone', () {
    expect(const AppPreferences(incomeLock: true).incomeCovered, isTrue);
    expect(isDeviceSetting(PreferenceKeys.incomeLock), isTrue);
  });

  testWithDatabase('the dots open only after the phone lock', (
    tester,
    db,
  ) async {
    final lock = FakeLockGateway(passes: false);
    await pumpWithIncome(tester, db, lock);
    final before = _dots.evaluate().length;
    expect(before, greaterThan(0));

    await tester.tap(_dots.first);
    await tester.pumpAndSettle();
    expect(lock.asked, 1);
    expect(_dots, findsNWidgets(before));

    lock.passes = true;
    await tester.tap(_dots.first);
    await tester.pump();
    await tester.pump();
    expect(lock.asked, 2);
    expect(_dots, findsNothing);
    // Covered again after a few seconds.
    await tester.pump(const Duration(seconds: 6));
    expect(_dots, findsNWidgets(before));
  });

  testWithDatabase('the eye of an opened income asks too', (tester, db) async {
    final lock = FakeLockGateway(passes: false);
    await pumpWithIncome(tester, db, lock);
    await tester.tap(find.text('Salary').first);
    await tester.pumpAndSettle();

    await tester.tap(_eye);
    await tester.pumpAndSettle();
    expect(_masked, findsOneWidget);

    lock.passes = true;
    await tester.tap(_eye);
    await tester.pumpAndSettle();
    expect(_masked, findsNothing);
  });

  testWithDatabase('without the lock the dots open at once', (
    tester,
    db,
  ) async {
    final lock = FakeLockGateway(passes: false);
    await pumpWithIncome(tester, db, lock, locked: false);

    await tester.tap(_dots.first);
    await tester.pump();
    expect(lock.asked, 0);
    expect(_dots, findsNothing);
    await tester.pump(const Duration(seconds: 6));
  });

  testWithDatabase('both switches need the lock to go off', (tester, db) async {
    final lock = FakeLockGateway(passes: false);
    await pumpWithIncome(tester, db, lock);
    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'privacy');

    await tester.tap(_hideSwitch);
    await tester.pumpAndSettle();
    await tester.tap(_lockSwitch);
    await tester.pumpAndSettle();
    expect((await saved(db)).hideIncome, isTrue);
    expect((await saved(db)).incomeLock, isTrue);

    lock.passes = true;
    await tester.tap(_hideSwitch);
    await tester.pumpAndSettle();
    expect((await saved(db)).incomeCovered, isFalse);
    expect(_lockSwitch, findsNothing);
  });

  testWithDatabase('a phone without a screen lock cannot switch it on', (
    tester,
    db,
  ) async {
    final lock = FakeLockGateway(available: false);
    await pumpWithIncome(tester, db, lock, locked: false);
    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'privacy');

    await tester.tap(_lockSwitch);
    await tester.pumpAndSettle();

    expect(find.text('Set a screen lock on your phone first.'), findsOneWidget);
    expect((await saved(db)).incomeLock, isFalse);
  });
}
