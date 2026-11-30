import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/readable_width.dart';
import 'package:hishab/core/widgets/wide_columns.dart';

import 'package:hishab/features/transactions/presentation/screens/transaction_form_screen.dart';

import '../../helpers/fixtures.dart';
import '../../helpers/pump_app.dart';

const _left = ValueKey('wide-left');
const _right = ValueKey('wide-right');

Future<void> pumpAt(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      home: Scaffold(
        body: WideColumns(
          lead: [Text('lead')],
          body: [Text('body')],
          tail: [Text('tail')],
        ),
      ),
    ),
  );
}

double dy(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

void main() {
  testWidgets('a phone shows one list in order', (tester) async {
    await pumpAt(tester, 411);

    expect(find.byKey(_left), findsNothing);
    expect(dy(tester, 'lead'), lessThan(dy(tester, 'body')));
    expect(dy(tester, 'body'), lessThan(dy(tester, 'tail')));
  });

  testWidgets('a wide screen shows two columns', (tester) async {
    await pumpAt(tester, 1280);

    Finder within(ValueKey<String> column, String text) =>
        find.descendant(of: find.byKey(column), matching: find.text(text));
    expect(within(_left, 'lead'), findsOneWidget);
    expect(within(_left, 'tail'), findsOneWidget);
    expect(within(_right, 'body'), findsOneWidget);
  });

  testWithDatabase('Home has two columns and the add form stays narrow', (
    tester,
    db,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await seedBasics(db);
    await pumpAppWithDatabase(tester, db);

    expect(find.byKey(_left), findsOneWidget);
    expect(find.byKey(_right), findsOneWidget);

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(
      tester.getSize(find.byType(TransactionFormScreen)).width,
      readableWidth,
    );
  });
}
