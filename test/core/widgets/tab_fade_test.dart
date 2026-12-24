import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/tab_fade.dart';

/// A tab with a counter, to see that its state is kept while it is away.
class _Counter extends StatefulWidget {
  const _Counter(this.name);
  final String name;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int taps = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => taps++),
    child: Text('${widget.name} $taps'),
  );
}

Widget host(int index, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(
      body: TabFade(
        index: index,
        children: const [_Counter('one'), _Counter('two'), _Counter('three')],
      ),
    ),
  ),
);

/// The fade of the tabs themselves, not of the page around them.
double opacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find
          .descendant(
            of: find.byType(TabFade),
            matching: find.byType(FadeTransition),
          )
          .first,
    )
    .opacity
    .value;

void main() {
  group('TabFade', () {
    testWidgets('shows only the chosen tab', (tester) async {
      await tester.pumpWidget(host(1));
      expect(find.text('two 0'), findsOneWidget);
      expect(find.text('one 0'), findsNothing);
      expect(find.text('three 0'), findsNothing);
    });

    testWidgets('does not animate the first time it shows', (tester) async {
      await tester.pumpWidget(host(0));
      expect(opacity(tester), 1);
    });

    testWidgets('fades the new tab in', (tester) async {
      await tester.pumpWidget(host(0));
      await tester.pumpWidget(host(2));
      await tester.pump();
      expect(opacity(tester), lessThan(0.2));

      await tester.pump(const Duration(milliseconds: 80));
      final middle = opacity(tester);
      expect(middle, greaterThan(0.2));
      expect(middle, lessThan(1));

      await tester.pumpAndSettle();
      expect(opacity(tester), 1);
      expect(find.text('three 0'), findsOneWidget);
    });

    testWidgets('keeps a tab as you left it', (tester) async {
      await tester.pumpWidget(host(0));
      await tester.tap(find.text('one 0'));
      await tester.pump();
      expect(find.text('one 1'), findsOneWidget);

      await tester.pumpWidget(host(1));
      await tester.pumpAndSettle();
      expect(find.text('one 1'), findsNothing); // out of sight
      await tester.pumpWidget(host(0));
      await tester.pumpAndSettle();
      expect(find.text('one 1'), findsOneWidget); // state kept
    });

    testWidgets('a tab out of sight cannot be tapped', (tester) async {
      await tester.pumpWidget(host(0));
      await tester.pumpWidget(host(1));
      await tester.pumpAndSettle();
      expect(find.text('one 0', skipOffstage: false), findsOneWidget);
      expect(find.text('one 0'), findsNothing);
    });

    testWidgets('a tab out of sight does not tick', (tester) async {
      await tester.pumpWidget(host(0));
      await tester.pumpAndSettle();
      final hidden = find.text('two 0', skipOffstage: false);
      expect(TickerMode.valuesOf(tester.element(hidden)).enabled, isFalse);
      final shown = find.text('one 0');
      expect(TickerMode.valuesOf(tester.element(shown)).enabled, isTrue);
    });

    testWidgets('appears at once when animations are off', (tester) async {
      await tester.pumpWidget(host(0, disableAnimations: true));
      await tester.pumpWidget(host(2, disableAnimations: true));
      await tester.pump();
      expect(opacity(tester), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
