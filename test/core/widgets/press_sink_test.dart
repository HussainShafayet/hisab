import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/press_sink.dart';

void main() {
  var taps = 0;
  setUp(() => taps = 0);

  Widget host({bool disableAnimations = false, bool enabled = true}) =>
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(
            body: ListView(
              children: [
                PressSink(
                  enabled: enabled,
                  child: InkWell(
                    onTap: () => taps++,
                    child: const SizedBox(height: 100, child: Text('card')),
                  ),
                ),
                const SizedBox(height: 2000),
              ],
            ),
          ),
        ),
      );
  double scale(WidgetTester tester) =>
      tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

  testWidgets('sinks under the finger, comes back, and the tap counts', (
    tester,
  ) async {
    await tester.pumpWidget(host());
    expect(scale(tester), 1);
    final finger = await tester.startGesture(
      tester.getCenter(find.text('card')),
    );
    await tester.pump();
    expect(scale(tester), lessThan(1));
    await finger.up();
    await tester.pumpAndSettle();
    expect(scale(tester), 1);
    expect(taps, 1);
  });

  testWidgets('lets go when the finger starts to scroll', (tester) async {
    await tester.pumpWidget(host());
    final finger = await tester.startGesture(
      tester.getCenter(find.text('card')),
    );
    await tester.pump();
    expect(scale(tester), lessThan(1));
    await finger.moveBy(const Offset(0, -40));
    await tester.pump();
    expect(scale(tester), 1);
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 0);
  });

  testWidgets('does not move when animations are off, the tap still counts', (
    tester,
  ) async {
    await tester.pumpWidget(host(disableAnimations: true));
    final finger = await tester.startGesture(
      tester.getCenter(find.text('card')),
    );
    await tester.pump();
    expect(scale(tester), 1);
    await finger.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('a card that does nothing does not sink', (tester) async {
    await tester.pumpWidget(host(enabled: false));
    final finger = await tester.startGesture(
      tester.getCenter(find.text('card')),
    );
    await tester.pump();
    expect(scale(tester), 1);
    await finger.up();
    await tester.pumpAndSettle();
  });
}
