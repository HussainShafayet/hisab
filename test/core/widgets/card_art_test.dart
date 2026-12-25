import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/theme/hero_gradient.dart';
import 'package:hishab/core/widgets/card_art.dart';
import 'package:hishab/core/widgets/hero_panel.dart';

Widget host(Widget child, {bool disableAnimations = false, double? width}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: disableAnimations),
        child: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: child),
          ),
        ),
      ),
    );

/// The coin layer (the card's Material draws a CustomPaint of its own too).
Finder get coinPaint => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is CardArtPainter,
);

void main() {
  group('ArtBackdrop', () {
    testWidgets('shows the card and lets taps through', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        host(HeroPanel(onTap: () => taps++, child: const Text('Balance'))),
      );
      expect(find.text('Balance'), findsOneWidget);
      await tester.tap(find.text('Balance'));
      expect(taps, 1);
      await tester.pumpAndSettle();
    });

    testWidgets('the coin grows in once, then stands still', (tester) async {
      await tester.pumpWidget(host(const HeroPanel(child: Text('Balance'))));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
      expect(coinPaint, findsOneWidget);
    });

    testWidgets('is simply there when animations are off', (tester) async {
      await tester.pumpWidget(
        host(const HeroPanel(child: Text('Balance')), disableAnimations: true),
      );
      expect(tester.hasRunningAnimations, isFalse);
      expect(coinPaint, findsOneWidget);
    });

    testWidgets('is not read out and takes no taps', (tester) async {
      await tester.pumpWidget(host(const HeroPanel(child: Text('Balance'))));
      await tester.pumpAndSettle();
      // The coin sits inside both, within the card.
      for (final wrapper in [ExcludeSemantics, IgnorePointer]) {
        final inCard = find.descendant(
          of: find.byType(ArtBackdrop),
          matching: find.byType(wrapper),
        );
        expect(
          find.descendant(of: inCard, matching: coinPaint),
          findsOneWidget,
          reason: '$wrapper',
        );
      }
    });

    testWidgets('fits a narrow card and big text', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: const Scaffold(
              body: HeroPanel(child: Text('Total balance 1,23,456.00')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  test('every drawing paints, at any size, from the start to the end', () {
    for (final art in CardArt.values) {
      for (final size in const [
        Size(0, 0),
        Size(300, 50),
        Size(100, 90),
        Size(1000, 300),
      ]) {
        for (final t in [0.0, 0.5, 1.0]) {
          final canvas = TestRecordingCanvas();
          CardArtPainter(art, t, sheen: true).paint(canvas, size);
          expect(
            canvas.invocations.isEmpty,
            t == 0 || size.height < 70,
            reason: '$art $size $t',
          );
        }
      }
    }
  });

  group('heroDecoration', () {
    test('lifts the card with a teal shadow in the light theme', () {
      final decoration = heroDecoration(AppTheme.light());
      expect(decoration.boxShadow, hasLength(1));
      expect(decoration.gradient, isNotNull);
    });

    test('has no shadow in the dark theme, where it would not show', () {
      expect(heroDecoration(AppTheme.dark()).boxShadow, isNull);
    });
  });
}
