import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/save_tick.dart';

Future<void> pump(WidgetTester tester, {bool still = false}) =>
    tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: still),
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => showSaveTick(context),
              child: const Text('Save'),
            ),
          ),
        ),
      ),
    );

void main() {
  testWidgets('shows a tick for a moment, then leaves', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SaveTick), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.byType(SaveTick), findsNothing);
  });

  testWidgets('shows nothing when animations are off', (tester) async {
    await pump(tester, still: true);

    await tester.tap(find.text('Save'));
    await tester.pump();

    expect(find.byType(SaveTick), findsNothing);
  });
}
