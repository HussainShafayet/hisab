import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/notifications/phone_sound.dart';

void main() {
  test('what keeps an alert from being heard, the strongest first', () {
    SoundTrouble? of(int volume, {bool silent = false, bool dnd = false}) =>
        PhoneSoundState(
          volume: volume,
          max: 7,
          silent: silent,
          doNotDisturb: dnd,
        ).trouble;

    expect(of(0, silent: true, dnd: true), SoundTrouble.doNotDisturb);
    expect(of(0, silent: true), SoundTrouble.silent);
    expect(of(0), SoundTrouble.zero);
    expect(of(1), SoundTrouble.low);
    expect(of(2), SoundTrouble.low);
    expect(of(3), isNull);
    expect(of(7), isNull);
  });

  testWidgets('reads the answer of the phone, and lives without one', (
    tester,
  ) async {
    const channel = MethodChannel('hishab/sound');
    final messenger = tester.binding.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    messenger.setMockMethodCallHandler(
      channel,
      (_) async => {
        'volume': 1,
        'max': 7,
        'silent': false,
        'doNotDisturb': false,
      },
    );
    final state = await const PhoneSound().read();
    expect(state?.volume, 1);
    expect(state?.trouble, SoundTrouble.low);

    messenger.setMockMethodCallHandler(
      channel,
      (_) => throw PlatformException(code: 'failed'),
    );
    expect(await const PhoneSound().read(), isNull);
    await const PhoneSound().openSettings();
  });
}
