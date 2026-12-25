import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Tells Android the theme of the app, for the moment before the app draws
/// itself: that screen follows the phone otherwise, and a light app on a dark
/// phone opens with a dark flash. Android 12 and newer remember it; older ones
/// go on following the phone.
class OpeningLook {
  const OpeningLook();

  static const _channel = MethodChannel('hishab/look');

  /// [theme] is `light`, `dark` or `system`.
  Future<void> set(String theme) async {
    try {
      await _channel.invokeMethod<void>('set', {'theme': theme});
    } on PlatformException {
      // Only a color for a moment; the app is the same without it.
    } on MissingPluginException {
      // Not on Android.
    }
  }
}

final openingLookProvider = Provider<OpeningLook>((ref) => const OpeningLook());
