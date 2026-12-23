import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/scroll_aware_fab.dart';

Widget _screen({Object? resetKey, bool scope = true, bool sideways = false}) {
  final scaffold = Scaffold(
    body: Column(
      children: [
        if (sideways)
          SizedBox(
            height: 60,
            child: ListView(
              key: const ValueKey('strip'),
              scrollDirection: Axis.horizontal,
              children: [
                for (var i = 0; i < 20; i++)
                  SizedBox(width: 100, child: Text('$i')),
              ],
            ),
          ),
        Expanded(
          child: ListView(
            key: const ValueKey('list'),
            children: [
              for (var i = 0; i < 40; i++)
                SizedBox(height: 80, child: Text('row $i')),
            ],
          ),
        ),
      ],
    ),
    floatingActionButton: ScrollAwareFab(
      child: FloatingActionButton(
        key: const ValueKey('fab'),
        onPressed: () {},
        child: const Icon(Icons.add),
      ),
    ),
  );
  return MaterialApp(
    home: scope
        ? ScrollAwareFabScope(resetKey: resetKey, child: scaffold)
        : scaffold,
  );
}

double _scale(WidgetTester tester) =>
    tester.widget<AnimatedScale>(find.byType(AnimatedScale)).scale;

bool _clickable(WidgetTester tester) => !tester
    .widget<IgnorePointer>(
      find.descendant(
        of: find.byType(ScrollAwareFab),
        matching: find.byType(IgnorePointer),
      ),
    )
    .ignoring;

void main() {
  group('ScrollAwareFab', () {
    testWidgets('is shown when the list has not been scrolled', (tester) async {
      await tester.pumpWidget(_screen());
      expect(_scale(tester), 1);
      expect(_clickable(tester), isTrue);
    });

    testWidgets('steps aside when the list is scrolled down', (tester) async {
      await tester.pumpWidget(_screen());
      await tester.drag(
        find.byKey(const ValueKey('list')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(_scale(tester), 0);
      expect(_clickable(tester), isFalse);
    });

    testWidgets('comes back when the list is scrolled up', (tester) async {
      await tester.pumpWidget(_screen());
      final list = find.byKey(const ValueKey('list'));
      await tester.drag(list, const Offset(0, -600));
      await tester.pumpAndSettle();
      expect(_scale(tester), 0);
      await tester.drag(list, const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
      expect(_clickable(tester), isTrue);
    });

    testWidgets('is there at the end of the list', (tester) async {
      await tester.pumpWidget(_screen());
      final list = find.byKey(const ValueKey('list'));
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(_scale(tester), 0);
      await tester.fling(list, const Offset(0, -5000), 5000);
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
    });

    testWidgets('a sideways strip does not hide it', (tester) async {
      await tester.pumpWidget(_screen(sideways: true));
      await tester.drag(
        find.byKey(const ValueKey('strip')),
        const Offset(-200, 0),
      );
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
    });

    testWidgets('comes back when the reset key changes', (tester) async {
      await tester.pumpWidget(_screen(resetKey: 0));
      await tester.drag(
        find.byKey(const ValueKey('list')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(_scale(tester), 0);
      await tester.pumpWidget(_screen(resetKey: 1));
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
    });

    testWidgets('is a plain button without a scope', (tester) async {
      await tester.pumpWidget(_screen(scope: false));
      await tester.drag(
        find.byKey(const ValueKey('list')),
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AnimatedScale), findsNothing);
      expect(find.byKey(const ValueKey('fab')), findsOneWidget);
    });
  });

  // A small phone, a big one, a phone on its side and a tablet.
  for (final size in [
    const Size(320, 568),
    const Size(412, 915),
    const Size(915, 412),
    const Size(1024, 768),
  ]) {
    testWidgets('steps aside and comes back on a ${size.width.toInt()} x '
        '${size.height.toInt()} screen', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_screen());
      final list = find.byKey(const ValueKey('list'));
      await tester.drag(list, const Offset(0, -300));
      await tester.pumpAndSettle();
      expect(_scale(tester), 0);
      await tester.drag(list, const Offset(0, 100));
      await tester.pumpAndSettle();
      expect(_scale(tester), 1);
      expect(tester.takeException(), isNull);
    });
  }
}
