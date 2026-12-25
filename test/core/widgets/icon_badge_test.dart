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
  test('the white icon is clear to see on every tone', () {
    for (final tone in BadgeTone.values) {
      // The shine and the lighter corner fall on the ground too.
      final lightest = Color.alphaBlend(
        Colors.white.withValues(alpha: 0.13),
        tone.color,
      );
      expect(
        _ratio(Colors.white, lightest),
        greaterThanOrEqualTo(3), // WCAG AA for icons
        reason: tone.name,
      );
    }
  });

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
      IconTheme.of(tester.element(find.byIcon(Icons.repeat))).color,
      Colors.white,
    );
  });
}
