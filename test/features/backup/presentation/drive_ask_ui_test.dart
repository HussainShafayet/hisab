import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/data/auto_backup_gateway.dart';
import 'package:hishab/features/backup/data/drive_gateway.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fake_auto_backup_gateway.dart';
import '../../../helpers/fake_drive_gateway.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/test_database.dart';

final card = find.byKey(const ValueKey('drive-ask-card'));
final notNow = find.byKey(const ValueKey('drive-ask-no'));
final turnOn = find.byKey(const ValueKey('drive-ask-yes'));

Future<void> oneEntry(AppDatabase db) async {
  final b = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.expense,
    amount: 25000,
    accountId: b.cash,
    categoryId: b.food,
    date: DateTime(2026, 10, 3),
    note: 'Lunch',
  );
}

/// Home for a person who was not asked yet.
Future<FakeDriveGateway> pumpNotAsked(
  WidgetTester tester,
  AppDatabase db,
) async {
  useTallScreen(tester);
  await db.settingsDao.put(driveAskedKey, 'false');
  final drive = FakeDriveGateway();
  await pumpAppWithDatabase(
    tester,
    db,
    overrides: [
      driveGatewayProvider.overrideWithValue(drive),
      autoBackupGatewayProvider.overrideWithValue(FakeAutoBackupGateway()),
    ],
  );
  // An account below zero (the one entry is an expense) shares the bar.
  await openAttention(tester);
  return drive;
}

void main() {
  group('Home asks once about the Google Drive backup', () {
    testWithDatabase('asks after the first entry', (tester, db) async {
      await oneEntry(db);
      await pumpNotAsked(tester, db);

      expect(card, findsOneWidget);
      expect(find.text('Keep your records safe'), findsOneWidget);
      expect(
        find.textContaining('A copy in your own Google Drive'),
        findsOneWidget,
      );
    });

    testWithDatabase('does not ask before there is an entry', (
      tester,
      db,
    ) async {
      await seedBasics(db);
      await pumpNotAsked(tester, db);

      expect(card, findsNothing);
    });

    testWithDatabase('does not ask when the Drive backup is on', (
      tester,
      db,
    ) async {
      await oneEntry(db);
      await db.settingsDao.put(driveEnabledKey, 'true');
      await pumpNotAsked(tester, db);

      expect(card, findsNothing);
    });

    testWithDatabase('a phone that was asked already is left alone', (
      tester,
      db,
    ) async {
      await oneEntry(db);
      useTallScreen(tester);
      await db.settingsDao.put(driveAskedKey, 'true');
      await pumpAppWithDatabase(tester, db);

      expect(card, findsNothing);
    });

    testWithDatabase('Not now puts it away for good', (tester, db) async {
      await oneEntry(db);
      await pumpNotAsked(tester, db);

      await tester.tap(notNow);
      await tester.pumpAndSettle();

      expect(card, findsNothing);
      expect((await db.settingsDao.getAll())[driveAskedKey], 'true');
      expect((await db.settingsDao.getAll())[driveEnabledKey], isNull);

      // A new start of the app does not bring it back.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpAppWithDatabase(tester, db);
      await openAttention(tester);
      expect(card, findsNothing);
    });

    testWithDatabase('Turn on signs in, saves a copy and puts it away', (
      tester,
      db,
    ) async {
      await oneEntry(db);
      final drive = await pumpNotAsked(tester, db);

      await tester.tap(turnOn);
      await tester.pumpAndSettle();

      expect(drive.signInCalls, 1);
      expect(drive.uploads, hasLength(1));
      final saved = await db.settingsDao.getAll();
      expect(saved[driveEnabledKey], 'true');
      expect(saved[driveAskedKey], 'true');
      expect(card, findsNothing);
    });

    testWithDatabase('a sign-in that is closed leaves the question', (
      tester,
      db,
    ) async {
      await oneEntry(db);
      final drive = await pumpNotAsked(tester, db);
      drive.signInFails = DriveProblem.cancelled;

      await tester.tap(turnOn);
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Google sign-in did not finish'),
        findsWidgets,
      );
      expect(card, findsOneWidget);
      final saved = await db.settingsDao.getAll();
      expect(saved[driveEnabledKey], isNull);
      expect(saved[driveAskedKey], 'false');
    });

    testWithDatabase('a restore does not bring the question back', (
      tester,
      db,
    ) async {
      expect(isDeviceSetting(driveAskedKey), isTrue);
    });
  });
}
