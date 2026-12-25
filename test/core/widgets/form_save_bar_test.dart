import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/form_save_bar.dart';
import 'package:hishab/core/widgets/result_line.dart';

void main() {
  Future<void> pump(WidgetTester tester, Widget child) =>
      tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

  testWidgets('names the next step and goes there', (tester) async {
    var went = 0;
    var saved = 0;
    await pump(
      tester,
      FormSaveBar(
        next: FormStep('Write the name', () => went++),
        sentence: 'It will be saved.',
        saveLabel: 'Save',
        onSave: () => saved++,
      ),
    );

    expect(find.text('Save'), findsNothing);
    // The sentence waits until it is true.
    expect(find.text('It will be saved.'), findsNothing);
    await tester.tap(find.text('Write the name'));
    expect(went, 1);
    expect(saved, 0);
  });

  testWidgets('saves once nothing is missing', (tester) async {
    var saved = 0;
    await pump(
      tester,
      FormSaveBar(
        next: null,
        sentence: 'It will be saved.',
        saveLabel: 'Save',
        onSave: () => saved++,
      ),
    );

    expect(find.text('It will be saved.'), findsOneWidget);
    await tester.tap(find.text('Save'));
    expect(saved, 1);
  });

  testWidgets('an error takes the place of the sentence', (tester) async {
    await pump(
      tester,
      FormSaveBar(
        next: null,
        sentence: 'It will be saved.',
        error: 'That name is taken.',
        saveLabel: 'Save',
        onSave: () {},
      ),
    );

    expect(find.byKey(const ValueKey('form-error')), findsOneWidget);
    expect(find.text('It will be saved.'), findsNothing);
  });

  testWidgets('does nothing while it is saving', (tester) async {
    var saved = 0;
    await pump(
      tester,
      FormSaveBar(
        next: null,
        saveLabel: 'Save',
        saving: true,
        onSave: () => saved++,
      ),
    );

    await tester.tap(find.text('Save'));
    expect(saved, 0);
  });

  testWidgets('goes to a field that is scrolled out of the form', (
    tester,
  ) async {
    final node = FocusNode();
    final scroll = ScrollController();
    addTearDown(node.dispose);
    addTearDown(scroll.dispose);
    await pump(
      tester,
      ListView(
        controller: scroll,
        children: [
          TextField(focusNode: node),
          for (var i = 0; i < 40; i++) const SizedBox(height: 100),
        ],
      ),
    );
    scroll.jumpTo(3000);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);

    goToField(node, top: scroll);
    await tester.pumpAndSettle();

    expect(node.hasFocus, isTrue);
  });

  testWidgets('a result line shows only when there is something to say', (
    tester,
  ) async {
    await pump(tester, const ResultLine(null));
    expect(find.byKey(const ValueKey('result-line')), findsNothing);
    await pump(tester, const ResultLine('৳600.00 will be left after this.'));
    await tester.pumpAndSettle();
    expect(find.text('৳600.00 will be left after this.'), findsOneWidget);
  });

  testWidgets('a result line can come and go with animations off', (
    tester,
  ) async {
    Widget quiet(String? text) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: ResultLine(text),
    );
    await pump(tester, quiet(null));
    await pump(tester, quiet('This clears the loan.'));
    await pump(tester, quiet(null));
    expect(tester.takeException(), isNull);
  });
}
