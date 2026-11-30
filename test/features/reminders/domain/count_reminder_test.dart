import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/notifications/alert_kind.dart';
import 'package:hishab/features/reminders/domain/alerts.dart';

void main() {
  // Sunday 11 October 2026.
  final now = DateTime(2026, 10, 11, 14);

  test('comes on the coming Fridays in the evening', () {
    final found = countRemindersFor(now: now);

    expect(found, hasLength(countReminderWeeks));
    expect(found.first.when, DateTime(2026, 10, 16, 20));
    expect(found.first.kind, AlertKind.audit);
    expect({for (final r in found) r.id}, hasLength(countReminderWeeks));
  });

  test('leaves out a Friday soon after a check', () {
    final found = countRemindersFor(
      now: now,
      lastCheck: DateTime(2026, 10, 11, 9),
    );

    expect(found.first.when, DateTime(2026, 10, 23, 20));
  });

  test('a Friday already past this evening is not planned', () {
    final found = countRemindersFor(now: DateTime(2026, 10, 16, 21));

    expect(found.first.when, DateTime(2026, 10, 23, 20));
  });
}
