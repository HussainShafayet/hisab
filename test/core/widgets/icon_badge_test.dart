import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';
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
    test('every badge is clear to see in the $name theme', () {
      final scheme = theme.colorScheme;
      for (final tone in BadgeTone.values) {
        // On a card, on the page itself and on the Help tile's tint.
        for (final under in [
          scheme.surfaceContainerLow,
          scheme.surface,
          Color.alphaBlend(
            scheme.primaryContainer.withValues(alpha: 0.5),
            scheme.surface,
          ),
        ]) {
          final ground = Color.alphaBlend(tone.groundOf(theme), under);
          expect(
            _ratio(tone.of(theme), ground),
            greaterThanOrEqualTo(3), // WCAG AA for icons
            reason: '${tone.name} on $under',
          );
        }
      }
    });
  }

  testWidgets('the badge has one size and the color of its tone', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const Center(
          child: IconBadge(Icons.repeat, tone: BadgeTone.blue),
        ),
      ),
    );
    expect(tester.getSize(find.byType(IconBadge)), const Size(40, 40));
    expect(
      tester.widget<Icon>(find.byIcon(Icons.repeat)).color,
      BadgeTone.blue.onLight,
    );
  });
}
