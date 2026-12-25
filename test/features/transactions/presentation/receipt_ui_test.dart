import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/transactions/data/receipt_picker.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/presentation/widgets/receipt_field.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';

Finder key(String name) => find.byKey(ValueKey(name));

/// A picture of one pixel.
final pixel = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwAD'
  'hgGAWjR9awAAAABJRU5ErkJggg==',
);

class FakePicker implements ReceiptPicker {
  FakePicker(this.result, {this.fails = false, this.never = false});

  final Uint8List? result;
  final bool fails;

  /// The camera is open and never answers: the app is closed behind it.
  final bool never;
  Uint8List? left;
  int askedForLost = 0;

  @override
  Future<Uint8List?> lost() async {
    askedForLost++;
    return left;
  }

  final asked = <bool>[];

  @override
  Future<Uint8List?> pick({required bool camera}) async {
    asked.add(camera);
    if (fails) throw StateError('no camera');
    if (never) return Completer<Uint8List?>().future;
    return result;
  }
}

Future<void> tapKey(WidgetTester tester, String name) async {
  await tester.ensureVisible(key(name));
  await tester.tap(key(name));
  await tester.pumpAndSettle();
}

void main() {
  testWithDatabase('a photo is added, seen, kept and taken off', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    final picker = FakePicker(pixel);
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [receiptPickerProvider.overrideWithValue(picker)],
    );
    await openAddForm(tester);
    await typeAmount(tester, '250');
    await chooseCategory(tester, b.food);
    await openMoreDetails(tester);
    await tapKey(tester, 'receipt-add');
    await tapKey(tester, 'receipt-camera');
    expect(picker.asked, [true]);
    await tapKey(tester, 'receipt-open');
    expect(find.byType(ReceiptScreen), findsOneWidget);
    await tester.tap(find.byType(CloseButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final repo = TransactionsRepository(db);
    final id = (await db.select(db.transactions).get()).single.id;
    expect(await repo.receiptOf(id), pixel);

    // The entry says so in the list; opening it shows the photo.
    await tester.tap(find.text('Transactions').last);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Receipt'));
    await tester.pumpAndSettle();
    await tapKey(tester, 'receipt-remove');
    expect(key('receipt-add'), findsOneWidget);
    expect(await repo.receiptOf(id), pixel);
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(await repo.receiptOf(id), isNull);
  });

  testWithDatabase('the form comes back when the app was closed behind the '
      'camera', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [
        receiptPickerProvider.overrideWithValue(FakePicker(null, never: true)),
      ],
    );
    await openAddForm(tester);
    await typeAmount(tester, '250');
    await chooseCategory(tester, b.food);
    await openMoreDetails(tester);
    await tapKey(tester, 'receipt-add');
    await tapKey(tester, 'receipt-camera');
    expect((await db.settingsDao.getAll())[entryDraftKey], isNotNull);

    // Android closes the app; it starts again with the photo waiting.
    await tester.pumpWidget(const SizedBox());
    final picker = FakePicker(null)..left = pixel;
    final overrides = [receiptPickerProvider.overrideWithValue(picker)];
    await pumpAppWithDatabase(tester, db, overrides: overrides);

    expect(amountText(tester), '250');
    expect(categoryShown(tester), 'Food');
    expect(key('receipt-open'), findsOneWidget);
    expect(find.text('What you were writing is back.'), findsOneWidget);
    // Nothing was saved, so leaving asks.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tapKey(tester, 'discard-keep');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final entry = (await db.select(db.transactions).get()).single;
    expect(entry.amount, 25000);
    expect(await TransactionsRepository(db).receiptOf(entry.id), pixel);

    // Only once: the next start is a plain one.
    await tester.pumpWidget(const SizedBox());
    await pumpAppWithDatabase(tester, db, overrides: overrides);
    expect(find.text('What you were writing is back.'), findsNothing);
    expect(picker.askedForLost, 1);
  });

  testWithDatabase('a photo taken or not, no form is left behind', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await seedBasics(db);
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [receiptPickerProvider.overrideWithValue(FakePicker(null))],
    );
    await openAddForm(tester);
    await openMoreDetails(tester);
    await tapKey(tester, 'receipt-add');
    await tapKey(tester, 'receipt-camera');
    expect((await db.settingsDao.getAll())[entryDraftKey], isNull);
  });

  testWithDatabase('a photo that is not saved is asked about', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    await seedBasics(db);
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [receiptPickerProvider.overrideWithValue(FakePicker(pixel))],
    );
    await openAddForm(tester);
    await openMoreDetails(tester);
    await tapKey(tester, 'receipt-add');
    await tapKey(tester, 'receipt-gallery');

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(key('discard-dialog'), findsOneWidget);
    await tapKey(tester, 'discard-keep');
    expect(key('receipt-open'), findsOneWidget);
  });

  testWithDatabase('a camera that fails says so', (tester, db) async {
    useTallScreen(tester);
    await seedBasics(db);
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [
        receiptPickerProvider.overrideWithValue(FakePicker(null, fails: true)),
      ],
    );
    await openAddForm(tester);
    await openMoreDetails(tester);
    await tapKey(tester, 'receipt-add');
    await tapKey(tester, 'receipt-gallery');

    expect(
      find.text('The photo could not be opened. Try again.'),
      findsOneWidget,
    );
    expect(key('receipt-add'), findsOneWidget);
  });
}
