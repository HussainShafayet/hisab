import 'dart:async';

import 'package:flutter/services.dart';

/// The small vibrations of the app, one for each meaning. Android leaves them
/// out when touch feedback is off in the phone's settings. Never waited for:
/// nothing may hang on the phone's vibration.
abstract final class Haptics {
  /// Something was chosen: a tab, a kind of entry.
  static void pick() => unawaited(HapticFeedback.selectionClick());

  /// Something was saved.
  static void saved() => unawaited(HapticFeedback.lightImpact());

  /// Something was removed or changed that can still be undone.
  static void undoable() => unawaited(HapticFeedback.mediumImpact());

  /// Something went wrong.
  static void problem() => unawaited(HapticFeedback.heavyImpact());
}
