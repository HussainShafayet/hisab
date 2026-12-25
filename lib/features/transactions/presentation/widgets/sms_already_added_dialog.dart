import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';

/// What to do with an SMS that is, or looks, already added.
enum SmsAddedChoice { open, addAnyway }

/// Says that an SMS is in the records as [entry] already, or for a look-alike
/// (not [exact]) that it may be. Null when it is cancelled.
Future<SmsAddedChoice?> showSmsAlreadyAdded(
  BuildContext context, {
  required String entry,
  required String note,
  required bool exact,
}) => showDialog<SmsAddedChoice>(
  context: context,
  builder: (context) => AlertDialog(
    key: const ValueKey('sms-already-added'),
    title: Text(exact ? tr('Already added') : tr('Maybe already added')),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          exact
              ? tr('This SMS is already in your records:')
              : tr('An entry like this is already there:'),
        ),
        const SizedBox(height: 8),
        Text(entry, style: Theme.of(context).textTheme.titleSmall),
        if (note.trim().isNotEmpty) Text(note),
      ],
    ),
    actions: [
      TextButton(
        key: const ValueKey('sms-cancel'),
        onPressed: () => Navigator.pop(context),
        child: Text(tr('Cancel')),
      ),
      if (!exact)
        TextButton(
          key: const ValueKey('sms-add-anyway'),
          onPressed: () => Navigator.pop(context, SmsAddedChoice.addAnyway),
          child: Text(tr('Add anyway')),
        ),
      FilledButton(
        key: const ValueKey('sms-open-entry'),
        onPressed: () => Navigator.pop(context, SmsAddedChoice.open),
        child: Text(tr('Open it')),
      ),
    ],
  ),
);
