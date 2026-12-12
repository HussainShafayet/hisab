import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/utils/validation_exception.dart';
import 'package:hishab/features/accounts/data/accounts_repository.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/domain/dollar_allowance.dart';
import 'package:hishab/features/backup/data/backup_repository.dart';
import 'package:hishab/features/backup/domain/backup_data.dart';
import 'package:hishab/features/categories/domain/category_type.dart';
import 'package:hishab/features/transactions/data/transactions_repository.dart';
import 'package:hishab/features/transactions/domain/transaction_input.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/test_database.dart';

final now = DateTime(2026, 10, 11, 14, 30);

void main() {
  late AppDatabase db;
  late AccountsRepository accounts;
  late TransactionsRepository transactions;
  late int food;

  setUp(() async {
    db = createTestDatabase();
    accounts = AccountsRepository(db);
    transactions = TransactionsRepository(db);
    food = await insertTestCategory(db, name: 'Food');
  });
  tearDown(() => db.close());

  Future<int> debit({
    int? usdLimit = 30000,
    DollarReset? reset,
    DateTime? start,
    int? usedBefore,
    AccountType type = AccountType.card,
  }) => accounts.createAccount(
    name: 'Card ${DateTime.now().microsecondsSinceEpoch}',
    type: type,
    usdLimit: usdLimit,
    usdReset: reset,
    usdCycleStart: start,
    usdUsedBefore: usedBefore,
  );

  group('saving an allowance', () {
    test(
      'a debit card keeps what the bank endorsed and how it starts',
      () async {
        final id = await debit(
          reset: DollarReset.yearly,
          start: DateTime(2026, 3, 1),
          usedBefore: 5000,
        );

        final account = (await accounts.getAccount(id))!;
        expect(account.usdLimit, 30000);
        expect(account.dollarReset, DollarReset.yearly);
        expect(account.usdCycleStart, DateTime(2026, 3, 1));
        expect(account.usdUsedBefore, 5000);
        expect(account.hasDollarAllowance, isTrue);
      },
    );

    test(
      'a debit card with a limit and no choice never starts again',
      () async {
        final id = await debit();

        final account = (await accounts.getAccount(id))!;
        expect(account.usdReset, DollarReset.never);
        expect(account.usdCycleStart, isNull);
        expect(account.hasDollarAllowance, isTrue);
      },
    );

    test('a credit card with a limit and no choice is a credit line', () async {
      final id = await debit(type: AccountType.creditCard);

      final account = (await accounts.getAccount(id))!;
      expect(account.dollarReset, DollarReset.bill);
      expect(account.hasDollarAllowance, isFalse);
    });

    test('a credit card can have an allowance too', () async {
      final id = await accounts.createAccount(
        name: 'EBL',
        type: AccountType.creditCard,
        creditLimit: 12000000,
        usdLimit: 30000,
        usdReset: DollarReset.monthly,
        usdCycleStart: DateTime(2026, 1, 31),
        billDueDay: 15,
      );

      final account = (await accounts.getAccount(id))!;
      expect(account.hasDollarAllowance, isTrue);
      expect(account.creditLimit, 12000000);
      expect(account.billDueDay, 15);
    });

    test('a credit line keeps no date and no dollars used before', () async {
      final id = await debit(
        type: AccountType.creditCard,
        reset: DollarReset.bill,
        start: DateTime(2026, 3, 1),
        usedBefore: 5000,
      );

      final account = (await accounts.getAccount(id))!;
      expect(account.usdCycleStart, isNull);
      expect(account.usdUsedBefore, isNull);
    });

    test(
      'a monthly or yearly allowance needs the day it was endorsed',
      () async {
        for (final reset in [DollarReset.monthly, DollarReset.yearly]) {
          await expectLater(
            debit(reset: reset),
            throwsA(isA<ValidationException>()),
          );
        }
      },
    );

    test('a debit card cannot start again when a bill is paid', () async {
      await expectLater(
        debit(reset: DollarReset.bill),
        throwsA(isA<ValidationException>()),
      );
    });

    test(
      'the allowance is above zero, and what was used is not negative',
      () async {
        await expectLater(
          debit(usdLimit: 0),
          throwsA(isA<ValidationException>()),
        );
        await expectLater(
          debit(usedBefore: -1),
          throwsA(isA<ValidationException>()),
        );
      },
    );

    test('no limit means no choice is kept', () async {
      final id = await debit(
        usdLimit: null,
        reset: DollarReset.yearly,
        start: DateTime(2026, 3, 1),
        usedBefore: 100,
      );

      final account = (await accounts.getAccount(id))!;
      expect(account.usdLimit, isNull);
      expect(account.usdReset, isNull);
      expect(account.usdCycleStart, isNull);
      expect(account.usdUsedBefore, isNull);
      expect(account.hasDollarAllowance, isFalse);
    });

    test('only a card keeps an allowance', () async {
      for (final type in [
        AccountType.cash,
        AccountType.bank,
        AccountType.mobileBanking,
      ]) {
        final id = await debit(
          type: type,
          reset: DollarReset.yearly,
          start: DateTime(2026, 3, 1),
        );
        final account = (await accounts.getAccount(id))!;
        expect(account.usdLimit, isNull, reason: type.name);
      }
    });

    test('an allowance can be changed and taken away', () async {
      final id = await debit(
        reset: DollarReset.yearly,
        start: DateTime(2026, 3, 1),
      );

      await accounts.updateAccount(
        id,
        name: 'Card',
        type: AccountType.card,
        openingBalance: 0,
        includeInTotal: true,
        usdLimit: 50000,
        usdReset: DollarReset.monthly,
        usdCycleStart: DateTime(2026, 5, 15),
      );
      final changed = (await accounts.getAccount(id))!;
      expect(changed.usdLimit, 50000);
      expect(changed.usdReset, DollarReset.monthly);
      expect(changed.usdCycleStart, DateTime(2026, 5, 15));

      await accounts.updateAccount(
        id,
        name: 'Card',
        type: AccountType.card,
        openingBalance: 0,
        includeInTotal: true,
      );
      final gone = (await accounts.getAccount(id))!;
      expect(gone.usdLimit, isNull);
      expect(gone.usdReset, isNull);
    });

    test(
      'a credit card saved before allowances is read as a credit line',
      () async {
        final id = await db.accountsDao.insertAccount(
          AccountsCompanion.insert(
            name: 'Old EBL',
            type: AccountType.creditCard,
            usdLimit: const Value(7400),
          ),
        );

        final account = (await accounts.getAccount(id))!;
        expect(account.usdReset, isNull);
        expect(account.dollarReset, DollarReset.bill);
        expect(account.hasDollarAllowance, isFalse);
      },
    );
  });

  group('dollars in a transaction', () {
    Future<int> add(
      int accountId, {
      TransactionType type = TransactionType.expense,
      int? toAccountId,
      int? usd = 2500,
    }) => transactions.addTransaction(
      TransactionInput(
        type: type,
        amount: 305000,
        accountId: accountId,
        toAccountId: toAccountId,
        categoryId: type == TransactionType.transfer ? null : food,
        date: DateTime(2026, 10, 5),
        usdAmount: usd,
      ),
    );

    test('an expense on any kind of account can have dollars', () async {
      for (final type in AccountType.values) {
        final id = await debit(usdLimit: null, type: type);
        final entry = await add(id);
        expect(
          (await transactions.getTransaction(entry))!.usdAmount,
          2500,
          reason: type.name,
        );
      }
    });

    test('a refund can have dollars', () async {
      final bank = await debit(usdLimit: null, type: AccountType.bank);
      final income = await insertTestCategory(
        db,
        name: 'Refund',
        type: CategoryType.income,
      );
      final id = await transactions.addTransaction(
        TransactionInput(
          type: TransactionType.income,
          amount: 100000,
          accountId: bank,
          categoryId: income,
          date: DateTime(2026, 10, 5),
          usdAmount: 1000,
        ),
      );
      expect((await transactions.getTransaction(id))!.usdAmount, 1000);
    });

    test('dollars must be above zero', () async {
      final bank = await debit(usdLimit: null, type: AccountType.bank);
      await expectLater(add(bank, usd: 0), throwsA(isA<ValidationException>()));
    });

    test('a payment clears dollars only on a credit line', () async {
      final bank = await debit(usdLimit: null, type: AccountType.bank);
      final line = await debit(type: AccountType.creditCard);
      final plainCard = await debit(
        usdLimit: null,
        type: AccountType.creditCard,
      );
      final allowance = await debit(
        type: AccountType.creditCard,
        reset: DollarReset.yearly,
        start: DateTime(2026, 3, 1),
      );
      final debitCard = await debit(
        reset: DollarReset.yearly,
        start: DateTime(2026, 3, 1),
      );

      await add(bank, type: TransactionType.transfer, toAccountId: line);
      await add(bank, type: TransactionType.transfer, toAccountId: plainCard);
      for (final target in [allowance, debitCard, bank]) {
        await expectLater(
          add(bank, type: TransactionType.transfer, toAccountId: target),
          throwsA(isA<ValidationException>()),
          reason: 'account $target',
        );
      }
    });

    test('a dollar entry can move to another kind of account', () async {
      final card = await debit(type: AccountType.creditCard);
      final cash = await debit(usdLimit: null, type: AccountType.cash);
      final id = await add(card);

      await transactions.changeAccounts([id], cash);

      expect((await transactions.getTransaction(id))!.accountId, cash);
    });
  });

  group('the dollar entries', () {
    test('are the expenses and refunds with dollars, by account', () async {
      final card = await debit();
      final other = await debit(usdLimit: null, type: AccountType.bank);
      final income = await insertTestCategory(
        db,
        name: 'Refund',
        type: CategoryType.income,
      );
      Future<void> write(
        int account,
        TransactionType type,
        int usd, {
        int? to,
      }) => transactions.addTransaction(
        TransactionInput(
          type: type,
          amount: 100000,
          accountId: account,
          toAccountId: to,
          categoryId: type == TransactionType.expense
              ? food
              : type == TransactionType.income
              ? income
              : null,
          date: DateTime(2026, 10, 5),
          usdAmount: usd,
        ),
      );
      await write(card, TransactionType.expense, 2500);
      await write(card, TransactionType.income, 500);
      await write(other, TransactionType.expense, 100);
      // A transfer with dollars belongs to a credit line.
      final line = await debit(type: AccountType.creditCard);
      await write(other, TransactionType.transfer, 700, to: line);
      await transactions.addTransaction(
        TransactionInput(
          type: TransactionType.expense,
          amount: 100,
          accountId: card,
          categoryId: food,
          date: DateTime(2026, 10, 6),
        ),
      );

      final entries = await accounts.watchDollarEntries().first;

      expect(entries[card]!.length, 2);
      expect(entries[card]!.where((e) => e.isRefund).single.cents, 500);
      expect(entries[other]!.single.cents, 100);
      expect(entries.containsKey(line), isFalse);
    });
  });

  group('a backup', () {
    test('keeps the allowance', () async {
      final id = await debit(
        reset: DollarReset.monthly,
        start: DateTime(2026, 1, 31),
        usedBefore: 700,
      );
      final backup = await BackupRepository(db).buildBackup(now);

      final other = createTestDatabase();
      addTearDown(other.close);
      await BackupRepository(other).restore(BackupData.decode(backup.encode()));

      final restored = (await AccountsRepository(other).getAccount(id))!;
      expect(restored.usdLimit, 30000);
      expect(restored.dollarReset, DollarReset.monthly);
      expect(restored.usdCycleStart, DateTime(2026, 1, 31));
      expect(restored.usdUsedBefore, 700);
    });

    test(
      'an older file has no allowance, and a credit line stays one',
      () async {
        await debit(type: AccountType.creditCard);
        final backup = await BackupRepository(db).buildBackup(now);
        final json = jsonDecode(backup.encode()) as Map<String, Object?>;
        json['formatVersion'] = 17;
        for (final account in (json['accounts']! as List).cast<Map>()) {
          account
            ..remove('usdReset')
            ..remove('usdCycleStart')
            ..remove('usdUsedBefore');
        }

        final read = BackupData.fromJson(json);

        expect(read.accounts.single.usdLimit, 30000);
        expect(read.accounts.single.usdReset, isNull);
        expect(read.accounts.single.usdCycleStart, isNull);
        expect(read.accounts.single.usdUsedBefore, isNull);
      },
    );
  });
}
