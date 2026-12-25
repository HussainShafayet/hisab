import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/skeleton.dart';
import 'package:hishab/core/widgets/state_views.dart';
import 'package:hishab/core/widgets/stream_river.dart';

import '../../helpers/pump_app.dart';

void main() {
  group('the river', () {
    test('an arm is as wide as its share', () {
      final widths = RiverPainter.widths([600, 300, 100], 100);
      expect(widths[0], closeTo(30, 0.01));
      expect(widths[1], closeTo(15, 0.01));
      expect(widths[2], closeTo(5, 0.01));
    });

    test('a tiny arm can still be seen, and nothing spent draws nothing', () {
      expect(RiverPainter.widths([1000000, 1], 100)[1], 2);
      expect(RiverPainter.widths([0, 0], 100), [0, 0]);
    });

    for (final (width, scale) in [(320.0, 2.0), (360.0, 1.0), (1024.0, 1.0)]) {
      testWidgets('fits $width dp with letters x$scale', (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 800),
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: Material(
                child: StreamRiver(
                  arms: [
                    for (final amount in [5000, 300, 20, 1])
                      RiverArm(
                        amount: amount,
                        color: Colors.orange,
                        label: 'A category with a very long name',
                        note: '<1%',
                        mark: const CircleAvatar(radius: 10),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('a page that loads shows its shape and stands still without '
      'animations', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(size: Size(320, 200), disableAnimations: true),
          child: Scaffold(body: SizedBox(height: 200, child: LoadingView())),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(PageSkeleton), findsOneWidget);
    expect(find.bySemanticsLabel('Loading'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a vibration for what can be undone and for a problem, none for '
      'a plain message', (tester) async {
    final felt = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final messenger = tester.state<ScaffoldMessengerState>(
      find.byType(ScaffoldMessenger),
    );
    messenger.showMessage('Copied.');
    expect(felt, isEmpty);
    messenger.showMessage(
      'Deleted.',
      action: SnackBarAction(label: 'Undo', onPressed: () {}),
    );
    messenger.showError('No.');
    expect(felt, [
      'HapticFeedbackType.mediumImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
    await tester.pumpAndSettle(const Duration(seconds: 8));
  });

  testWithDatabase('changing tab still works with the vibration', (
    tester,
    db,
  ) async {
    await pumpAppWithDatabase(tester, db);
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Budget'),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Budget')),
      findsOneWidget,
    );
  });
}
