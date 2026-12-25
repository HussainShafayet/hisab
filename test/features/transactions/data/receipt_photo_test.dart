import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/test_database.dart';

final photo = Uint8List.fromList([1, 2, 3]);
final other = Uint8List.fromList([4, 5]);

TransactionInput spend(Basics b, {ReceiptChange? receipt}) => TransactionInput(
  type: TransactionType.expense,
  amount: 1000,
  accountId: b.cash,
  categoryId: b.food,
  date: DateTime(2026, 10, 11, 12),
  receipt: receipt,
);

void main() {
  late AppDatabase db;
  late TransactionsRepository repo;
  late Basics b;

  setUp(() async {
    db = createTestDatabase();
    repo = TransactionsRepository(db);
    b = await seedBasics(db);
  });
  tearDown(() => db.close());

  test('is saved, kept, changed and taken off with the entry', () async {
    final id = await repo.addTransaction(spend(b, receipt: (bytes: photo)));
    expect(await repo.receiptOf(id), photo);
    expect((await repo.getTransaction(id))!.hasReceipt, isTrue);

    await repo.updateTransaction(id, spend(b));
    expect(await repo.receiptOf(id), photo);

    await repo.updateTransaction(id, spend(b, receipt: (bytes: other)));
    expect(await repo.receiptOf(id), other);

    await repo.updateTransaction(id, spend(b, receipt: (bytes: null)));
    expect(await repo.receiptOf(id), isNull);
    expect((await repo.getTransaction(id))!.hasReceipt, isFalse);
  });

  test('Undo after a delete brings the photo back', () async {
    final id = await repo.addTransaction(spend(b, receipt: (bytes: photo)));
    final deleted = await repo.deleteTransaction(id);
    expect(await db.receiptPhotosDao.getAll(), isEmpty);

    await repo.restoreTransaction(deleted!);

    expect(await repo.receiptOf(id), photo);
  });

  test('a split puts it on the first part only', () async {
    await repo.saveSplit(spend(b, receipt: (bytes: photo)), [
      (categoryId: b.food, amount: 500),
      (categoryId: b.food, amount: 500),
    ]);

    expect(await db.receiptPhotosDao.getAll(), hasLength(1));
    final first = (await db.select(db.transactions).get()).first;
    expect(await repo.receiptOf(first.id), photo);
  });

  test('photos of deleted entries go when the app starts again', () async {
    final dir = Directory.systemTemp.createTempSync('hishab_receipt_test_');
    addTearDown(() => dir.deleteSync(recursive: true));
    final file = File('${dir.path}/test.sqlite');
    var onDisk = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    final basics = await seedBasics(onDisk);
    final r = TransactionsRepository(onDisk);
    final kept = await r.addTransaction(spend(basics, receipt: (bytes: photo)));
    final gone = await r.addTransaction(spend(basics, receipt: (bytes: other)));
    await r.deleteTransaction(gone);
    await onDisk.close();

    onDisk = AppDatabase.withExecutor(
      NativeDatabase(file),
      seedDefaults: false,
    );
    addTearDown(onDisk.close);

    final left = await onDisk.select(onDisk.receiptPhotos).get();
    expect([for (final p in left) p.transactionId], [kept]);
  });

  group('the backup', () {
    test('carries the photos', () async {
      final id = await repo.addTransaction(spend(b, receipt: (bytes: photo)));
      final gone = await repo.addTransaction(spend(b, receipt: (bytes: other)));
      await repo.deleteTransaction(gone);
      final text = (await BackupRepository(
        db,
      ).buildBackup(DateTime(2026, 10, 11))).encode();

      final target = createTestDatabase();
      addTearDown(target.close);
      await BackupRepository(target).restore(BackupData.decode(text));

      expect(await TransactionsRepository(target).receiptOf(id), photo);
      expect(await target.select(target.receiptPhotos).get(), hasLength(1));
    });

    test('a photo of an entry that is not in the file is refused', () async {
      final id = await repo.addTransaction(spend(b, receipt: (bytes: photo)));
      final json = jsonDecode(
        (await BackupRepository(db).buildBackup(DateTime(2026, 10, 11)))
            .encode(),
      ) as Map<String, Object?>;
      ((json['receiptPhotos']! as List).single as Map)['transactionId'] =
          id + 100;

      expect(
        () => BackupData.decode(jsonEncode(json)),
        throwsA(isA<ValidationException>()),
      );
    });
  });
}
