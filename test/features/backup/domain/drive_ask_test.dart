import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/backup/domain/drive_ask.dart';

bool due({int entries = 1, bool driveOn = false, bool asked = false}) =>
    driveAskDue(entryCount: entries, driveOn: driveOn, asked: asked);

void main() {
  group('driveAskDue', () {
    test('asks after the first entry', () {
      expect(due(), isTrue);
      expect(due(entries: 500), isTrue);
    });

    test('does not ask before there is an entry', () {
      expect(due(entries: 0), isFalse);
    });

    test('does not ask when the Drive backup is already on', () {
      expect(due(driveOn: true), isFalse);
    });

    test('does not ask twice', () {
      expect(due(asked: true), isFalse);
    });
  });
}
