import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/card_flight.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';
import 'package:hishab/features/categories/presentation/widgets/category_mark.dart';

Widget _app({required bool still}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: still),
    child: child!,
  ),
  home: Builder(
    builder: (context) => Scaffold(
      body: Align(
        alignment: Alignment.bottomLeft,
        child: CardFlight(
          tag: 'account-1',
          child: SizedBox(
            width: 90,
            height: 40,
            child: InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const Scaffold(
                    body: CardFlight(
                      tag: 'account-1',
                      // Too tall for the small card's place.
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [SizedBox(height: 200), Text('The page')],
                      ),
                    ),
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('a card flies to the page and back without overflowing', (
    tester,
  ) async {
    await tester.pumpWidget(_app(still: false));
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // On its way: in a box between the two sizes.
    expect(find.byType(FittedBox), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.byType(FittedBox), findsNothing);
    expect(find.text('The page'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('nothing flies with animations off', (tester) async {
    await tester.pumpWidget(_app(still: true));
    await tester.tap(find.text('Open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(FittedBox), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('The page'), findsOneWidget);
  });

  testWidgets('every drawing stands for an icon and can be painted', (
    tester,
  ) async {
    expect(categoryIcons.keys, containsAll(categoryDrawings.keys));
    await tester.pumpWidget(
      MaterialApp(
        home: Wrap(
          children: [
            for (final key in categoryDrawings.keys) CategoryMark(key),
          ],
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('an icon without a drawing is the Material one', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: CategoryMark('wifi')));
    expect(find.byIcon(Icons.wifi), findsOneWidget);
  });
}
