import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../helpers/fixtures.dart';
import '../../../helpers/fonts.dart';
import '../../../helpers/form_actions.dart';
import '../../../helpers/pump_app.dart';

// Split a bill has a calculator button in the bill total and in each part.

String fieldText(WidgetTester tester, String key) => tester
    .widget<TextField>(
      find.descendant(
        of: find.byKey(ValueKey(key)),
        matching: find.byType(TextField),
      ),
    )
    .controller!
    .text;

String textOf(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(ValueKey(key))).data!;

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pumpAndSettle();
}

Future<void> enter(WidgetTester tester, String key, String text) async {
  await tester.enterText(find.byKey(ValueKey(key)), text);
  await tester.pump();
}

Future<void> addFriend(WidgetTester tester, String name) async {
  await enter(tester, 'split-friend-name', name);
  await tapKey(tester, 'split-add-friend');
}

/// Uses what is on the calculator keypad as the amount.
Future<void> useAmount(WidgetTester tester) => tapKey(tester, 'calc-use');

/// A phone [width] dp wide with letters [scale] times the usual size.
void usePhone(WidgetTester tester, {required double width, double scale = 1}) {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = scale;
  addTearDown(() {
    tester.view.reset();
    tester.platformDispatcher.clearAllTestValues();
  });
}

void main() {
  group('the calculator of the bill total', () {
    testWithDatabase('adds up a sum and splits the result', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');
      await addFriend(tester, 'Rahim');

      await tapKey(tester, 'split-total-calculator');
      await tapCalcKeys(tester, '1200+350');
      expect(find.text('= ৳1,550.00'), findsOneWidget);
      await useAmount(tester);

      expect(fieldText(tester, 'split-total'), '1550');
      expect(fieldText(tester, 'split-share-rahim'), '775');
      expect(textOf(tester, 'split-mine'), 'Your part: ৳775.00');
    });

    testWithDatabase('starts from what is in the total', (tester, db) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');
      await enter(tester, 'split-total', '1,350.50');

      await tapKey(tester, 'split-total-calculator');
      expect(textOf(tester, 'calc-display'), '1350.50');
      await tapCalcKeys(tester, '+49.5');
      await useAmount(tester);

      expect(fieldText(tester, 'split-total'), '1400');
    });

    testWithDatabase('leaves the total alone when it is closed', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');
      await enter(tester, 'split-total', '900');

      await tapKey(tester, 'split-total-calculator');
      await tapCalcKeys(tester, '+100');
      await tester.tapAt(const Offset(450, 60));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('calc-use')), findsNothing);
      expect(fieldText(tester, 'split-total'), '900');
    });

    testWithDatabase('does not take an empty sum or one below zero', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');

      bool canUse() =>
          tester
              .widget<FilledButton>(find.byKey(const ValueKey('calc-use')))
              .onPressed !=
          null;

      await tapKey(tester, 'split-total-calculator');
      expect(canUse(), isFalse);
      await tapCalcKeys(tester, '5-10');
      expect(canUse(), isFalse);
      await tapCalcKeys(tester, '⌫⌫');
      await tapCalcKeys(tester, '+10');
      expect(canUse(), isTrue);
    });
  });

  group('the calculator of a part', () {
    testWithDatabase('puts the result in the part and keeps it by hand', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');
      await enter(tester, 'split-total', '1200');
      await addFriend(tester, 'Rahim');
      await addFriend(tester, 'Karim');

      await tapKey(tester, 'split-share-calculator-rahim');
      await tapCalcKeys(tester, '⌫⌫⌫');
      await tapCalcKeys(tester, '450+120');
      await useAmount(tester);

      expect(fieldText(tester, 'split-share-rahim'), '570');
      expect(fieldText(tester, 'split-share-karim'), '400');
      expect(textOf(tester, 'split-mine'), 'Your part: ৳230.00');
      expect(find.byKey(const ValueKey('split-equal')), findsOneWidget);

      await tapKey(tester, 'split-equal');
      expect(fieldText(tester, 'split-share-rahim'), '400');
    });

    testWithDatabase('a part with no amount yet starts empty', (
      tester,
      db,
    ) async {
      useTallScreen(tester);
      await seedBasics(db);
      await pumpAppWithDatabase(tester, db);
      await openFromMore(tester, 'Split a bill');
      await addFriend(tester, 'Rahim');

      await tapKey(tester, 'split-share-calculator-rahim');

      expect(textOf(tester, 'calc-display'), '0');
    });
  });

  group('the fields on a small phone', () {
    for (final width in [320.0, 360.0]) {
      for (final scale in [1.0, 1.5]) {
        testWithDatabase('fit ${width.round()} dp wide, text x$scale', (
          tester,
          db,
        ) async {
          usePhone(tester, width: width, scale: scale);
          await tester.runAsync(loadRealFonts);
          await seedBasics(db);
          await pumpAppWithDatabase(tester, db);
          await openFromMore(tester, 'Split a bill');
          await enter(tester, 'split-total', '4500');
          await addFriend(tester, 'Mohammad Abdul Rahman');
          await addFriend(tester, 'Karim');

          // No overflow was reported while the rows were laid out.
          expect(tester.takeException(), isNull);
          expect(
            find.byKey(const ValueKey('split-total-calculator')),
            findsOneWidget,
          );
          // The part holds its number whole, with the icon beside it.
          for (final name in ['mohammad abdul rahman', 'karim']) {
            final field = tester.getRect(
              find.byKey(ValueKey('split-share-$name')),
            );
            expect(field.right, lessThanOrEqualTo(width));
            expect(field.width, greaterThanOrEqualTo(150));
            final button = tester.getRect(
              find.byKey(ValueKey('split-share-calculator-$name')),
            );
            expect(button.left, greaterThan(field.left));
            expect(button.right, lessThanOrEqualTo(field.right));
            // The number is whole in the field: it does not need to scroll.
            final editable = tester.state<EditableTextState>(
              find.descendant(
                of: find.byKey(ValueKey('split-share-$name')),
                matching: find.byType(EditableText),
              ),
            );
            expect(editable.renderEditable.maxScrollExtent, 0);
          }
        });
      }
    }
  });
}
