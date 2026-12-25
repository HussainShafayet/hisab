import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/progress_ring.dart';

void main() {
  testWidgets('fills to its value and moves on when it changes', (
    tester,
  ) async {
    Future<void> pump(double value) => tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: ProgressRing(
            value: value,
            color: Colors.green,
            child: const SizedBox.square(dimension: 40),
          ),
        ),
      ),
    );
    double shown() => tester
        .widget<CircularProgressIndicator>(
          find.byType(CircularProgressIndicator),
        )
        .value!;

    await pump(0.25);
    await tester.pumpAndSettle();
    expect(shown(), 0.25);
    // The child, the gap and the line on both sides.
    expect(tester.getSize(find.byType(ProgressRing)), const Size(54, 54));

    await pump(0.75);
    await tester.pump(const Duration(milliseconds: 100));
    expect(shown(), inExclusiveRange(0.25, 0.75));
    await tester.pumpAndSettle();
    expect(shown(), 0.75);

    // Paid too much is only full.
    await pump(1.4);
    await tester.pumpAndSettle();
    expect(shown(), 1);
  });
}
