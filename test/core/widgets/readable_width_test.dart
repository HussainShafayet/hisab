import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/widgets/readable_width.dart';

Future<double> widthAt(WidgetTester tester, double screen) async {
  tester.view.physicalSize = Size(screen, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    const MaterialApp(
      home: ReadableWidth(
        child: ColoredBox(color: Colors.white, key: _box),
      ),
    ),
  );
  return tester.getSize(find.byKey(_box)).width;
}

const _box = ValueKey('box');

void main() {
  testWidgets('a phone uses its whole width', (tester) async {
    expect(await widthAt(tester, 411), 411);
  });

  testWidgets('a wide screen keeps to a column', (tester) async {
    expect(await widthAt(tester, 1280), readableWidth);
  });
}
