import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/money_form_field.dart';

void main() {
  Future<void> press(WidgetTester tester, String keys) async {
    for (final key in keys.split('')) {
      await tester.tap(find.byKey(ValueKey('key-$key')));
    }
    await tester.pump();
  }

  testWidgets('the calculator adds up and fills the field', (tester) async {
    final controller = TextEditingController(text: '1,200');
    addTearDown(controller.dispose);
    final changes = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoneyFormField(
            controller: controller,
            label: 'Amount',
            onChanged: changes.add,
          ),
        ),
      ),
    );
    await tester.tap(find.byTooltip('Calculator'));
    await tester.pumpAndSettle();
    await press(tester, '+350');
    expect(find.text('= ৳1,550.00'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('calc-use')));
    await tester.pumpAndSettle();
    expect(controller.text, '1550');
    expect(changes, ['1550']);
  });

  testWidgets('a field with a button of its own keeps it', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MoneyFormField(
            controller: controller,
            label: 'Dollars',
            suffixIcon: const Icon(Icons.close),
          ),
        ),
      ),
    );
    expect(find.byTooltip('Calculator'), findsNothing);
    expect(find.byIcon(Icons.close), findsOneWidget);
  });
}
