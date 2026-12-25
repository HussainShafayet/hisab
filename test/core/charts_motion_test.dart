import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/app.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../helpers/fixtures.dart';
import '../helpers/pump_app.dart';

/// Spending on three days of October: 100, 400 (the most) and 200 taka.
Future<void> spend(AppDatabase db) async {
  final b = await seedBasics(db);
  for (final (day, taka) in [(2, 100), (5, 400), (9, 200)]) {
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: taka * 100,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, day),
    );
  }
}

/// Where the gold dot of Home's spending line is, for a line 300 wide.
double? dotX(WidgetTester tester) {
  final paint = find.descendant(
    of: find.byKey(const ValueKey('hero-line')),
    matching: find.byType(CustomPaint),
  );
  if (paint.evaluate().isEmpty) return null;
  final canvas = TestRecordingCanvas();
  tester.widget<CustomPaint>(paint).painter!.paint(canvas, const Size(300, 44));
  final dots = canvas.invocations.where(
    (call) => call.invocation.memberName == #drawCircle,
  );
  if (dots.isEmpty) return null;
  return (dots.single.invocation.positionalArguments.first as Offset).dx;
}

/// Pumps short frames until [ready], so an animation can be seen half way.
Future<void> pumpUntil(WidgetTester tester, bool Function() ready) async {
  for (var i = 0; i < 200 && !ready(); i++) {
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(ready(), isTrue);
}

Future<void> openTab(WidgetTester tester, String name) => tester.tap(
  find.descendant(of: find.byType(NavigationBar), matching: find.text(name)),
);

/// `testWithDatabase` switches animations off; this switches them on again.
/// Takka never stands still then, so such a test pumps a time and does not
/// wait for the screen to settle.
void motionOn(WidgetTester tester) =>
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures();

/// Long enough for every animation that ends.
Future<void> finish(WidgetTester tester) async {
  for (var i = 0; i < 40; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

double barHeight(WidgetTester tester, int day) =>
    tester.getSize(find.byKey(ValueKey('report-day-${day - 1}'))).height;

void main() {
  group('the spending line on Home', () {
    testWithDatabase('is drawn from the left, the dot stops at today', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      motionOn(tester);
      await spend(db);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            clockProvider.overrideWithValue(() => testNow),
          ],
          child: const HishabApp(),
        ),
      );
      await pumpUntil(tester, () => dotX(tester) != null);
      final early = dotX(tester)!;
      expect(early, lessThan(200));

      await tester.pump(const Duration(milliseconds: 100));
      expect(dotX(tester), greaterThan(early));

      await finish(tester);
      expect(dotX(tester), closeTo(296, 0.5)); // 300 less the edge
    });

    testWithDatabase('a month with no spending has no line', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      expect(find.byKey(const ValueKey('hero-line')), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('the charts of Reports', () {
    testWithDatabase('the bars of the days rise to their height', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await spend(db);
      await pumpAppWithDatabase(tester, db);
      motionOn(tester);
      await openTab(tester, 'Reports');
      final most = find.byKey(const ValueKey('report-day-4'));
      await pumpUntil(tester, () => most.evaluate().isNotEmpty);
      expect(barHeight(tester, 5), lessThan(40));

      await finish(tester);
      expect(barHeight(tester, 5), 52); // the most: full height
      expect(barHeight(tester, 9), closeTo(26, 0.01)); // half of it
      expect(barHeight(tester, 2), closeTo(13, 0.01)); // a quarter
      expect(barHeight(tester, 3), 2); // nothing spent: a thin line
    });

    testWithDatabase('stand still when animations are off', (tester, db) async {
      useTallScreen(tester);
      await spend(db);
      await pumpAppWithDatabase(tester, db);
      expect(dotX(tester), closeTo(296, 0.5));
      await openTab(tester, 'Reports');
      final most = find.byKey(const ValueKey('report-day-4'));
      await pumpUntil(tester, () => most.evaluate().isNotEmpty);
      expect(barHeight(tester, 5), 52);

      await tester.pumpAndSettle();
      final chart = find.byType(BarChart, skipOffstage: false);
      expect(tester.widget<BarChart>(chart).duration, Duration.zero);
    });

    testWithDatabase('the months ease to new figures', (tester, db) async {
      useTallScreen(tester);
      await spend(db);
      await pumpAppWithDatabase(tester, db);
      motionOn(tester);
      await openTab(tester, 'Reports');
      await finish(tester);
      final chart = find.byType(BarChart, skipOffstage: false);
      expect(tester.widget<BarChart>(chart).duration, Motion.normal);
    });
  });

  for (final (width, scale) in [(320.0, 2.0), (360.0, 1.0), (1024.0, 1.0)]) {
    testWithDatabase('every tab moves without a fault ($width dp, x$scale)', (
      tester,
      db,
    ) async {
      tester.view.physicalSize = Size(width, 800);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await spend(db);
      await pumpAppWithDatabase(tester, db);
      motionOn(tester);
      for (final tab in ['Transactions', 'Budget', 'Reports', 'More', 'Home']) {
        await openTab(tester, tab);
        // Seen on the way, not only at the end.
        for (var i = 0; i < 12; i++) {
          await tester.pump(const Duration(milliseconds: 40));
          expect(tester.takeException(), isNull, reason: '$tab, frame $i');
        }
      }
    });
  }
}
