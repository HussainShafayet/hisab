import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/growing_bar.dart';

const barKey = ValueKey('bar');

Widget host(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: child),
  ),
);

double shown(WidgetTester tester, [Key key = barKey]) =>
    tester.widget<LinearProgressIndicator>(find.byKey(key)).value!;

void main() {
  group('GrowingBar', () {
    testWidgets('fills up to its value when it first shows', (tester) async {
      await tester.pumpWidget(
        host(const GrowingBar(value: 0.6, barKey: barKey)),
      );
      expect(shown(tester), 0);
      await tester.pump(const Duration(milliseconds: 150));
      expect(shown(tester), inExclusiveRange(0, 0.6));
      await tester.pumpAndSettle();
      expect(shown(tester), 0.6);
    });

    testWidgets('moves from the old value to the new one', (tester) async {
      await tester.pumpWidget(
        host(const GrowingBar(value: 0.4, barKey: barKey)),
      );
      await tester.pumpAndSettle();
      await tester.pumpWidget(
        host(const GrowingBar(value: 0.8, barKey: barKey)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(shown(tester), inExclusiveRange(0.4, 0.8));
      await tester.pumpAndSettle();
      expect(shown(tester), 0.8);
    });

    testWidgets('is at its value at once when animations are off', (
      tester,
    ) async {
      await tester.pumpWidget(
        host(
          const GrowingBar(value: 0.6, barKey: barKey),
          disableAnimations: true,
        ),
      );
      expect(shown(tester), 0.6);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('scrolling down and back up plays no filling', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        host(
          ListView.builder(
            controller: controller,
            itemCount: 60,
            itemExtent: 100,
            itemBuilder: (context, i) =>
                GrowingBar(value: 0.5, barKey: ValueKey(i)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      controller.jumpTo(3000);
      await tester.pump();
      expect(shown(tester, const ValueKey(32)), 0.5);

      // The first rows were thrown away, and are built again on the way back.
      expect(find.byKey(const ValueKey(1), skipOffstage: false), findsNothing);
      controller.jumpTo(120);
      await tester.pump();
      expect(shown(tester, const ValueKey(2)), 0.5);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('keeps the look it is given', (tester) async {
      await tester.pumpWidget(
        host(
          const GrowingBar(
            value: 1,
            minHeight: 10,
            radius: 6,
            color: Colors.red,
            backgroundColor: Colors.blue,
            barKey: barKey,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.widget<LinearProgressIndicator>(find.byKey(barKey));
      expect(bar.minHeight, 10);
      expect(bar.color, Colors.red);
      expect(bar.backgroundColor, Colors.blue);
      final clip = tester.widget<ClipRRect>(
        find.ancestor(of: find.byKey(barKey), matching: find.byType(ClipRRect)),
      );
      expect(clip.borderRadius, BorderRadius.circular(6));
    });
  });
}
