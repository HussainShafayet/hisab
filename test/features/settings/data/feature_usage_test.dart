import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/challenges/domain/challenge.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/metals/domain/metals.dart';
import 'package:hishab/features/recurring/domain/recurring.dart';
import 'package:hishab/features/settings/data/feature_usage.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/transactions/domain/feeling.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late FeatureUsage usage;

  setUp(() {
    db = createTestDatabase();
    usage = FeatureUsage(db);
  });

  tearDown(() => db.close());

  test('nothing is in use in a new database', () async {
    expect(await usage.inUse(), isEmpty);
  });

  test('basics alone (accounts, categories, entries) use no feature', () async {
    final b = await seedBasics(db);
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: 1000,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, 3),
    );
    expect(await usage.inUse(), isEmpty);
  });

  group('data of its own', () {
    test('a loan', () async {
      await db
          .into(db.debts)
          .insert(
            DebtsCompanion.insert(
              person: 'Rahim',
              direction: DebtDirection.lent,
              amount: 5000,
              openedOn: DateTime(2026, 10, 1),
            ),
          );
      expect(await usage.inUse(), {AppFeature.loans});
    });

    test('a recurring rule', () async {
      final b = await seedBasics(db);
      await db
          .into(db.recurringRules)
          .insert(
            RecurringRulesCompanion.insert(
              title: 'Rent',
              type: TransactionType.expense,
              amount: 800000,
              accountId: b.cash,
              categoryId: b.food,
              frequency: RecurrenceFrequency.monthly,
              startDate: DateTime(2026, 10, 1),
              nextDue: DateTime(2026, 11, 1),
            ),
          );
      expect(await usage.inUse(), {AppFeature.recurring});
    });

    test('a savings goal', () async {
      await db
          .into(db.savingsGoals)
          .insert(
            SavingsGoalsCompanion.insert(name: 'Laptop', target: 9000000),
          );
      expect(await usage.inUse(), {AppFeature.goals});
    });

    test('an investment', () async {
      await db
          .into(db.investments)
          .insert(
            InvestmentsCompanion.insert(
              name: 'Shop',
              startedOn: DateTime(2026, 1, 1),
            ),
          );
      expect(await usage.inUse(), {AppFeature.investments});
    });

    test('a trip, a bazar item, gold and a challenge', () async {
      await db.into(db.tags).insert(TagsCompanion.insert(name: 'Cox'));
      await db
          .into(db.shoppingItems)
          .insert(ShoppingItemsCompanion.insert(name: 'Rice'));
      await db
          .into(db.metalHoldings)
          .insert(
            MetalHoldingsCompanion.insert(
              metal: Metal.gold,
              name: 'Ring',
              milligrams: 10000,
              purity: 22,
            ),
          );
      await db
          .into(db.challenges)
          .insert(
            ChallengesCompanion.insert(
              title: 'No tea',
              kind: ChallengeKind.noSpend,
              limitAmount: 0,
              startDate: DateTime(2026, 10, 1),
              endDate: DateTime(2026, 10, 8),
            ),
          );
      expect(await usage.inUse(), {
        AppFeature.trips,
        AppFeature.bazar,
        AppFeature.metals,
        AppFeature.challenges,
      });
    });

    test('a CSV import', () async {
      await db
          .into(db.importBatches)
          .insert(
            ImportBatchesCompanion.insert(
              fileName: 'a.csv',
              transactionCount: 3,
            ),
          );
      expect(await usage.inUse(), {AppFeature.csvImport});
    });
  });

  group('credit cards and dollars', () {
    test('a credit card', () async {
      await insertTestAccount(db, name: 'EBL', type: AccountType.creditCard);
      expect(await usage.inUse(), {AppFeature.creditCards});
    });

    test('an archived credit card is not in use', () async {
      final id = await insertTestAccount(
        db,
        name: 'EBL',
        type: AccountType.creditCard,
      );
      await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
        const AccountsCompanion(isArchived: Value(true)),
      );
      expect(await usage.inUse(), isEmpty);
    });

    test('a dollar part of a card limit', () async {
      final id = await insertTestAccount(
        db,
        name: 'EBL',
        type: AccountType.creditCard,
      );
      await (db.update(db.accounts)..where((a) => a.id.equals(id))).write(
        const AccountsCompanion(usdLimit: Value(50000)),
      );
      expect(await usage.inUse(), {AppFeature.creditCards, AppFeature.dollars});
    });

    test('dollars spent', () async {
      final b = await seedBasics(db);
      await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              type: TransactionType.expense,
              amount: 120000,
              accountId: b.cash,
              categoryId: Value(b.food),
              date: DateTime(2026, 10, 3),
              usdAmount: const Value(1000),
            ),
          );
      expect(await usage.inUse(), {AppFeature.dollars});
    });
  });

  test('a feeling written on an entry', () async {
    final b = await seedBasics(db);
    await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            type: TransactionType.expense,
            amount: 1000,
            accountId: b.cash,
            categoryId: Value(b.food),
            date: DateTime(2026, 10, 3),
            feeling: Value(Feeling.values.first),
          ),
        );
    expect(await usage.inUse(), {AppFeature.feelings});
  });

  group('kept as settings', () {
    test('a zakat choice', () async {
      await db.settingsDao.put('zakat.basis', 'gold');
      expect(await usage.inUse(), {AppFeature.zakat});
    });

    test('the Google Form of the bazar list', () async {
      await db.settingsDao.put(formLinkKey, 'https://forms.gle/x');
      expect(await usage.inUse(), {AppFeature.bazarForm});
      await db.settingsDao.put(formLinkKey, '');
      expect(await usage.inUse(), isEmpty);
    });

    test('a budget that carries over, and the daily reminder', () async {
      await db.settingsDao.put(PreferenceKeys.budgetRollover, 'true');
      await db.settingsDao.put(PreferenceKeys.dailyReminder, 'true');
      expect(await usage.inUse(), {
        AppFeature.budgetExtras,
        AppFeature.reminders,
      });
      await db.settingsDao.put(PreferenceKeys.budgetRollover, 'false');
      await db.settingsDao.put(PreferenceKeys.dailyReminder, 'false');
      expect(await usage.inUse(), isEmpty);
    });
  });

  test('says when something it reads changed', () async {
    final changes = <void>[];
    final sub = usage.changes().listen(changes.add);
    await db.into(db.tags).insert(TagsCompanion.insert(name: 'Cox'));
    await Future<void>.delayed(Duration.zero);
    await sub.cancel();
    expect(changes, isNotEmpty);
  });
}
