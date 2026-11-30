import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The phone's own screen lock (see `MainActivity.kt`). Behind an interface so
/// tests can give the app a fake one.
abstract interface class LockGateway {
  /// Whether the phone has a screen lock to ask for.
  Future<bool> isAvailable();

  /// Asks for the phone's lock. True when it was passed.
  Future<bool> authenticate(String title);

  /// Hides the screen in the recent apps and blocks screenshots, or not.
  Future<void> setSecure(bool on);
}

class PlatformLockGateway implements LockGateway {
  const PlatformLockGateway();

  static const _channel = MethodChannel('hishab/app_lock');

  /// A phone that cannot be asked counts as one without a lock: shutting the
  /// person out of their own records would help nobody.
  @override
  Future<bool> isAvailable() async => await _call<bool>('isAvailable') ?? false;

  @override
  Future<bool> authenticate(String title) async =>
      await _call<bool>('authenticate', {'title': title}) ?? false;

  @override
  Future<void> setSecure(bool on) => _call<void>('setSecure', {'on': on});

  Future<T?> _call<T>(String method, [Map<String, Object?>? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

final lockGatewayProvider = Provider<LockGateway>(
  (ref) => const PlatformLockGateway(),
);
