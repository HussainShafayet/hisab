import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/widgets/art_card.dart';
import 'package:hishab/core/widgets/icon_badge.dart';

double _ratio(Color a, Color b) {
  final x = a.computeLuminance();
  final y = b.computeLuminance();
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final (name, theme) in [
    ('light', AppTheme.light()),
    ('dark', AppTheme.dark()),
  ]) {
    test('words read on every picture card in the $name theme', () {
      final scheme = theme.colorScheme;
      final finance = theme.extension<FinanceColors>()!;
      for (final tone in BadgeTone.values) {
        for (final ground in ArtCard.groundOf(theme, tone)) {
          for (final (word, color) in [
            ('onSurface', scheme.onSurface),
            ('onSurfaceVariant', scheme.onSurfaceVariant),
            ('income', finance.income),
            ('expense', finance.expense),
            ('primary', scheme.primary),
          ]) {
            expect(
              _ratio(color, ground),
              greaterThanOrEqualTo(4.5),
              reason: '$word on ${tone.name}',
            );
          }
        }
      }
    });
  }

  testWidgets('the picture takes no taps and is not read out', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ArtCard(
            icon: Icons.flag,
            child: InkWell(
              onTap: () => taps++,
              child: const SizedBox(
                height: 120,
                width: double.infinity,
                child: Text('words'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(
      tester.getBottomRight(find.byType(InkWell)) - const Offset(20, 20),
    );
    expect(taps, 1);
    expect(
      find.ancestor(
        of: find.byIcon(Icons.flag),
        matching: find.descendant(
          of: find.byType(ArtCard),
          matching: find.byType(ExcludeSemantics),
        ),
      ),
      findsOneWidget,
    );
  });
}
