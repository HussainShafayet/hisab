import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/core/widgets/time_picking.dart';
import 'package:intl/intl.dart';

/// Today, yesterday, another day, and the time, one tap each. Used by every
/// screen that writes a transaction.
class DayTimeChips extends StatelessWidget {
  const DayTimeChips({
    required this.day,
    required this.time,
    required this.today,
    required this.onDay,
    required this.onPickDay,
    required this.onPickTime,
    super.key,
  });

  final DateTime day;

  /// The clock time chosen by hand. Null means "now".
  final TimeOfDay? time;
  final DateTime today;
  final ValueChanged<DateTime> onDay;
  final VoidCallback onPickDay;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final isOther = !isSameDay(day, today) && !isSameDay(day, yesterday);
    final time = this.time;

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: [
        ChoiceChip(
          key: const ValueKey('date-today'),
          showCheckmark: false,
          label: Text(tr('Today')),
          selected: isSameDay(day, today),
          onSelected: (_) => onDay(today),
        ),
        ChoiceChip(
          key: const ValueKey('date-yesterday'),
          showCheckmark: false,
          label: Text(tr('Yesterday')),
          selected: isSameDay(day, yesterday),
          onSelected: (_) => onDay(yesterday),
        ),
        ChoiceChip(
          key: const ValueKey('date-other'),
          showCheckmark: false,
          avatar: const Icon(Icons.calendar_today, size: 16),
          label: Text(
            isOther
                ? localizeDigits(
                    DateFormat(day.year == today.year ? 'd MMM' : 'd MMM yyyy')
                        .format(day),
                  )
                : tr('Pick date'),
          ),
          selected: isOther,
          onSelected: (_) => onPickDay(),
        ),
        ChoiceChip(
          key: const ValueKey('date-time'),
          showCheckmark: false,
          avatar: const Icon(Icons.schedule, size: 16),
          tooltip: tr('Change the time'),
          label: Text(
            time == null
                ? tr('Now')
                : formatClockTime(DateTime(2000, 1, 1, time.hour, time.minute)),
          ),
          selected: time != null,
          onSelected: (_) => onPickTime(),
        ),
      ],
    );
  }
}
