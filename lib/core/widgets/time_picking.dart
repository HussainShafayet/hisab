import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:intl/intl.dart';

/// The part of the day an hour is in, as it is said in Bangla. The hours are
/// those of the Unicode locale data for Bangla.
String _banglaDayPart(int hour) => switch (hour) {
  >= 4 && < 6 => 'ভোর',
  >= 6 && < 12 => 'সকাল',
  >= 12 && < 16 => 'দুপুর',
  >= 16 && < 18 => 'বিকাল',
  >= 18 && < 20 => 'সন্ধ্যা',
  _ => 'রাত',
};

/// A clock time like `3:45 PM`; in Bangla `দুপুর ৩:৪৫`, with the part of the
/// day in front as people say it. Every clock time in the app comes from here
/// or from [formatDayAndTime].
String formatClockTime(DateTime time) => isBangla
    ? '${_banglaDayPart(time.hour)} '
          '${localizeDigits(DateFormat('h:mm').format(time))}'
    : DateFormat('h:mm a').format(time);

/// A day and time like `5 Nov, 3:45 PM` (the year is added when it is not
/// [now]'s year).
String formatDayAndTime(DateTime when, DateTime now) {
  final day = DateFormat(when.year == now.year ? 'd MMM' : 'd MMM yyyy')
      .format(when);
  return '${localizeDigits(day)}, ${formatClockTime(when)}';
}

/// Asks for a day from 2000 up to [today]. A [selected] day after today opens
/// on today. Returns the day at midnight, or null when it is cancelled.
Future<DateTime?> pickPastDay(
  BuildContext context, {
  required DateTime selected,
  required DateTime today,
  String? helpText,
}) async {
  final last = dateOnly(today);
  final picked = await showDatePicker(
    context: context,
    initialDate: selected.isAfter(last) ? last : selected,
    firstDate: DateTime(2000),
    lastDate: last,
    currentDate: last,
    helpText: helpText,
  );
  return picked == null ? null : dateOnly(picked);
}

/// Asks for a day (never after today) and then a time of that day. Returns
/// null when either question is cancelled.
Future<DateTime?> pickDayAndTime(
  BuildContext context, {
  required DateTime initial,
  required DateTime now,
}) async {
  final today = dateOnly(now);
  final day = await pickPastDay(
    context,
    selected: dateOnly(initial),
    today: today,
  );
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(
    context: context,
    initialTime: TimeOfDay.fromDateTime(initial),
  );
  if (time == null) return null;
  return DateTime(day.year, day.month, day.day, time.hour, time.minute);
}
