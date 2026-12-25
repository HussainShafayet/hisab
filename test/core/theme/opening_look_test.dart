import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/theme/opening_look.dart';

import '../../helpers/pump_app.dart';

class _Look extends OpeningLook {
  final told = <String>[];

  @override
  Future<void> set(String theme) async => told.add(theme);
}

void main() {
  testWithDatabase('Android is told the theme at the start and on a change', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    final look = _Look();
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [openingLookProvider.overrideWithValue(look)],
    );
    expect(look.told, ['system']);

    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'appearance');
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(look.told, ['system', 'light']);
  });

  testWidgets('a phone that cannot do it is no trouble', (tester) async {
    const channel = MethodChannel('hishab/look');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'failed'),
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    await const OpeningLook().set('dark');
  });
}
