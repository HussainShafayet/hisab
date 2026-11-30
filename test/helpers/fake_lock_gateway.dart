import 'package:hishab/features/lock/data/lock_gateway.dart';

/// A phone's screen lock for tests: [available] says whether there is one,
/// [passes] what the next ask answers.
class FakeLockGateway implements LockGateway {
  FakeLockGateway({this.available = true, this.passes = true});

  bool available;
  bool passes;
  int asked = 0;
  bool secure = false;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<bool> authenticate(String title) async {
    asked++;
    return passes;
  }

  @override
  Future<void> setSecure(bool on) async => secure = on;
}
