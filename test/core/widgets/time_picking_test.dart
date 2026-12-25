import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/time_picking.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting('bn'));
  tearDown(() => setAppLanguage(AppLanguage.english));

  DateTime at(int hour, [int minute = 0]) =>
      DateTime(2026, 11, 5, hour, minute);

  test('English has AM and PM', () {
    expect(formatClockTime(at(0, 5)), '12:05 AM');
    expect(formatClockTime(at(15, 45)), '3:45 PM');
    expect(formatDayAndTime(at(15, 45), at(20)), '5 Nov, 3:45 PM');
    expect(formatDayAndTime(at(15, 45), DateTime(2027)), '5 Nov 2026, 3:45 PM');
  });

  test('Bangla says the part of the day', () {
    setAppLanguage(AppLanguage.bangla);
    for (final (hour, text) in [
      (0, 'রাত ১২:০০'),
      (3, 'রাত ৩:০০'),
      (4, 'ভোর ৪:০০'),
      (6, 'সকাল ৬:০০'),
      (11, 'সকাল ১১:০০'),
      (12, 'দুপুর ১২:০০'),
      (15, 'দুপুর ৩:০০'),
      (16, 'বিকাল ৪:০০'),
      (18, 'সন্ধ্যা ৬:০০'),
      (20, 'রাত ৮:০০'),
    ]) {
      expect(formatClockTime(at(hour)), text);
    }
    expect(formatDayAndTime(at(20, 15), at(21)), endsWith(', রাত ৮:১৫'));
  });
}
