import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Why an alert may not be heard although its sound plays.
enum SoundTrouble { doNotDisturb, silent, zero, low }

/// How loud the phone plays notifications right now.
class PhoneSoundState {
  const PhoneSoundState({
    required this.volume,
    required this.max,
    this.silent = false,
    this.doNotDisturb = false,
  });

  /// The notification volume, from 0 to [max].
  final int volume;
  final int max;

  /// The phone is on silent or on vibrate.
  final bool silent;
  final bool doNotDisturb;

  /// What stands in the way of hearing an alert, the strongest first. A third
  /// of the volume or less counts as low.
  SoundTrouble? get trouble {
    if (doNotDisturb) return SoundTrouble.doNotDisturb;
    if (silent) return SoundTrouble.silent;
    if (volume <= 0) return SoundTrouble.zero;
    if (volume * 3 <= max) return SoundTrouble.low;
    return null;
  }
}

/// Asks Android about the notification volume, and opens its sound settings.
class PhoneSound {
  const PhoneSound();

  static const _channel = MethodChannel('hishab/sound');

  /// Null when the phone does not say.
  Future<PhoneSoundState?> read() async {
    try {
      final state = await _channel.invokeMapMethod<String, Object?>('state');
      if (state == null) return null;
      return PhoneSoundState(
        volume: state['volume']! as int,
        max: state['max']! as int,
        silent: state['silent']! as bool,
        doNotDisturb: state['doNotDisturb']! as bool,
      );
    } on PlatformException {
      return null;
    } on MissingPluginException {
      // Not on Android.
      return null;
    }
  }

  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<void>('openSettings');
    } on PlatformException {
      // The phone has no such page; the hint on the screen still says where.
    } on MissingPluginException {
      // Not on Android.
    }
  }
}

final phoneSoundProvider = Provider<PhoneSound>((ref) => const PhoneSound());
