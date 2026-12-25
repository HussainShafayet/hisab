import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/net/open_link.dart';
import 'package:hishab/core/widgets/rate_credit.dart';

void main() {
  Future<List<MethodCall>> pump(
    WidgetTester tester, {
    required bool opens,
  }) async {
    final calls = <MethodCall>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(linksChannel, (call) async {
      calls.add(call);
      return opens;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(linksChannel, null));
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: RateCredit())),
    );
    return calls;
  }

  testWidgets('a tap opens the site of the rate service', (tester) async {
    final calls = await pump(tester, opens: true);

    await tester.tap(find.text('Rates By Exchange Rate API'));
    await tester.pumpAndSettle();

    expect(calls.single.method, 'open');
    expect(calls.single.arguments, {'url': RateCredit.url});
    expect(find.text('Link copied.'), findsNothing);
  });

  testWidgets('copies the address when it cannot be opened', (tester) async {
    String? copied;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await pump(tester, opens: false);

    await tester.tap(find.byKey(const ValueKey('rate-credit')));
    await tester.pumpAndSettle();

    expect(copied, RateCredit.url);
    expect(find.text('Link copied.'), findsOneWidget);
  });
}
