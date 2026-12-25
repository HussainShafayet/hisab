import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/features/debts/presentation/widgets/person_avatar.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('a person is a letter, with an arrow for the way', (
    tester,
  ) async {
    await pump(tester, const PersonAvatar('Rahim', lent: true));
    expect(find.text('R'), findsOneWidget);
    expect(find.byIcon(Icons.call_made), findsOneWidget);

    await pump(tester, const PersonAvatar('Rahim', lent: false));
    expect(find.byIcon(Icons.call_received), findsOneWidget);

    await pump(tester, const PersonAvatar('Rahim'));
    expect(find.byType(Icon), findsNothing);
  });

  testWidgets('a bank is an icon', (tester) async {
    await pump(tester, const PersonAvatar('City Bank'));
    expect(find.byIcon(Icons.account_balance), findsOneWidget);
    expect(find.text('C'), findsNothing);
  });

  test('white is clear on every color', () {
    for (final color in Palette.people) {
      final contrast = 1.05 / (color.computeLuminance() + 0.05);
      expect(contrast, greaterThan(4.5), reason: '$color');
    }
  });
}
