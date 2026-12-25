import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/dashboard/presentation/widgets/safe_to_spend_card.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

Future<void> oneEntry(AppDatabase db) async {
  final b = await seedBasics(db);
  await addTransaction(
    db,
    type: TransactionType.expense,
    amount: 1000,
    accountId: b.cash,
    categoryId: b.food,
    date: DateTime(2026, 10, 5),
  );
}

void main() {
  group('a light Home', () {
    final waiting = [
      find.text('Recent'),
      find.text('Top spending'),
      find.byKey(const ValueKey('spent-today')),
      find.byType(SafeToSpendCard),
    ];

    testWithDatabase('before the first entry only what to do first shows', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      expect(find.byKey(const ValueKey('total-balance')), findsOneWidget);
      expect(find.byKey(const ValueKey('wallet-strip')), findsOneWidget);
      expect(find.byKey(const ValueKey('welcome-card')), findsOneWidget);
      expect(find.byKey(const ValueKey('setup-checklist')), findsOneWidget);
      for (final card in waiting) {
        expect(card, findsNothing);
      }

      // The rest comes by itself with the first entry.
      final food = (await db.select(db.categories).get()).first;
      final cash = (await db.select(db.accounts).get()).first;
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 1000,
        accountId: cash.id,
        categoryId: food.id,
        date: DateTime(2026, 10, 5),
      );
      await tester.pumpAndSettle();
      for (final card in waiting) {
        expect(card, findsOneWidget);
      }
    });

    testWithDatabase('a budget set before the first entry shows its card', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await db
          .into(db.budgets)
          .insert(BudgetsCompanion.insert(month: '2026-10', amount: 100000));
      await pumpAppWithDatabase(tester, db);
      expect(find.byType(SafeToSpendCard), findsOneWidget);
    });

    testWithDatabase('Simple has no top spending until it is turned on', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await oneEntry(db);
      await db.settingsDao.put('feature_mode', 'simple');
      await pumpAppWithDatabase(tester, db);
      expect(find.text('Top spending'), findsNothing);
      expect(find.text('Recent'), findsOneWidget);

      await db.settingsDao.put('feature_overrides', '+homeTopSpending');
      await tester.pumpAndSettle();
      expect(find.text('Top spending'), findsOneWidget);
    });
  });

  group('Get started on Home', () {
    testWithDatabase('counts what is done and goes when put away', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      final b = await seedBasics(db);
      await addTransaction(
        db,
        type: TransactionType.expense,
        amount: 1000,
        accountId: b.cash,
        categoryId: b.food,
        date: DateTime(2026, 10, 5),
      );
      await pumpAppWithDatabase(tester, db);

      expect(
        tester.widget<Text>(find.byKey(const ValueKey('setup-count'))).data,
        'Get started: 1 of 5',
      );

      await tester.tap(find.byKey(const ValueKey('setup-dismiss')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('setup-checklist')), findsNothing);
    });
  });

  group('choosing what Home shows', () {
    testWithDatabase('a part can be put away and brought back', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await oneEntry(db);
      await pumpAppWithDatabase(tester, db);
      expect(find.text('Top spending'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('home-customize')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('home-section-topSpending')));
      await tester.pumpAndSettle();
      expect((await db.settingsDao.getAll())['home_hidden'], 'topSpending');

      await tester.tap(find.byKey(const ValueKey('home-section-topSpending')));
      await tester.pumpAndSettle();
      expect((await db.settingsDao.getAll())['home_hidden'], '');
    });
  });
}
