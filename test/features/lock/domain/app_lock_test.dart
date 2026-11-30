import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/lock/domain/app_lock.dart';

void main() {
  final now = DateTime(2026, 11, 29, 12);

  group('lockAgain', () {
    test('not for a short while away, or when it was never left', () {
      expect(lockAgain(null, now), isFalse);
      expect(
        lockAgain(now.subtract(const Duration(seconds: 59)), now),
        isFalse,
      );
    });

    test('after a minute away', () {
      expect(lockAgain(now.subtract(lockGrace), now), isTrue);
      expect(lockAgain(now.subtract(const Duration(days: 2)), now), isTrue);
    });

    test('when the clock was put back', () {
      expect(lockAgain(now.add(const Duration(hours: 1)), now), isTrue);
    });
  });
}
